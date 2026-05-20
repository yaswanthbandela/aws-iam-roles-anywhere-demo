# Troubleshooting Guide

This guide covers common issues and resolutions when working with AWS IAM Roles Anywhere.

---

## 1. Untrusted Certificate Error
**Symptoms:**
- The `aws_signing_helper` returns an error such as:
  `Signature validation failed` or `Untrusted certificate`.

**Root Cause:**
- The certificate presented by the workload is not signed by the CA certificate uploaded to the Trust Anchor.
- Or, the CA certificate was modified after uploading to AWS.

**Resolution:**
1. Check that the client certificate is properly signed by the CA root:
   ```bash
   openssl verify -CAfile certs/ca/ca.crt certs/workload/client.crt
   ```
   *Expected Output: `certs/workload/client.crt: OK`*
2. If it returns an error, regenerate certificates using `certs/create-certs.sh`.
3. Verify that the PEM contents of the CA uploaded to the AWS Trust Anchor matches exactly the content of `certs/ca/ca.crt`.

---

## 2. Missing X509v3 Extensions
**Symptoms:**
- The signature is accepted, but Roles Anywhere rejects authentication during session creation, or `aws_signing_helper` complains about key usage constraints.

**Root Cause:**
- Client certificates must have specific cryptographic extensions for authentication. Specifically, they must specify Digital Signature as an allowed key usage.

**Resolution:**
1. Verify the extensions of your generated workload certificate:
   ```bash
   openssl x509 -in certs/workload/client.crt -noout -text
   ```
2. Under `X509v3 extensions`, verify that you see:
   ```
   X509v3 Key Usage: critical
       Digital Signature, Key Encipherment
   X509v3 Extended Key Usage:
       TLS Web Client Authentication
   ```
3. If they are missing, verify that you are using `client-openssl.cnf` with `openssl x509 -req -extfile` when signing the CSR.

---

## 3. credential_process Issues
**Symptoms:**
- AWS CLI calls return: `An error occurred (SignatureValidationException) when calling the AssumeRoleWithCertificate operation`.
- Or, AWS CLI returns: `Failed to parse signature helper output` or `Command 'aws_signing_helper' not found`.

**Root Causes:**
- The path to `aws_signing_helper` in `~/.aws/config` is incorrect.
- The user executing AWS CLI does not have permissions to read the private key or certificate.
- The `credential_process` binary prints output to stdout that isn't valid JSON.

**Resolutions:**
1. Test the signing helper manually outside the AWS config file:
   ```bash
   /usr/local/bin/aws_signing_helper credential-process \
     --certificate /path/to/client.crt \
     --private-key /path/to/client.key \
     --trust-anchor-arn <TRUST_ANCHOR_ARN> \
     --profile-arn <PROFILE_ARN> \
     --role-arn <ROLE_ARN>
   ```
   Verify that this outputs a valid JSON payload containing `"AccessKeyId"`, `"SecretAccessKey"`, `"SessionToken"`, and `"Expiration"`.
2. Check that the paths configured inside the credential_process string in `~/.aws/config` are fully absolute. Relative paths like `~/` or `./` will fail to resolve because AWS CLI executes the helper shell without standard shell expansion.
3. Ensure file permissions allow the executing user to read key files:
   ```bash
   chmod 600 certs/workload/client.key
   ```

---

## 4. Docker Credential Issues
**Symptoms:**
- The workload running inside Docker fails to obtain AWS credentials, or prints errors about missing private keys.

**Root Causes:**
- Docker cannot access files outside its mounted volumes.
- Path mappings inside `~/.aws/config` do not match the target container directory structure.

**Resolutions:**
1. Ensure the AWS config mapped inside the container contains path locations *as seen inside the container*, not the host.
   - For example, if certificates are mounted to `/certs` inside the container, the AWS profile must reference:
     `--certificate /certs/workload/client.crt --private-key /certs/workload/client.key`
   - Setting a host-based path like `--certificate /Users/PC/certs/...` will fail inside Docker.
2. Check that your `docker-compose-example.yml` maps directories correctly:
   ```yaml
   volumes:
     - ../certs:/certs:ro
     - ./aws-config-example:/root/.aws/config:ro
   ```
