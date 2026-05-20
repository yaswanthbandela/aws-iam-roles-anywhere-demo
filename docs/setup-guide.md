# Setup Guide

This guide walks you through setting up, configuring, and executing the AWS IAM Roles Anywhere demo from scratch.

## Prerequisites

- **AWS Account** with administrative permissions to deploy IAM and S3 resources.
- **Terraform** (>= 1.3.0) installed locally.
- **OpenSSL** installed (standard on macOS/Linux).
- **Python 3** and `pip` (for Boto3 verification).

---

## Step 1: Generate X.509 Certificates

First, we must establish our Certificate Authority (CA) and issue a workload certificate.

1. Navigate to the `certs/` directory:
   ```bash
   cd certs/
   ```
2. Make the script executable and run it:
   ```bash
   chmod +x create-certs.sh
   ./create-certs.sh
   ```
This will create two folders:
- `certs/ca/`: Contains the root CA key and certificate (`ca.crt`).
- `certs/workload/`: Contains the client private key (`client.key`) and CA-signed certificate (`client.crt`).

---

## Step 2: Deploy AWS Infrastructure with Terraform

Now, we will deploy the Trust Anchor, Profile, IAM Role, and prefix-isolated S3 Bucket.

1. Navigate to the `terraform/` directory:
   ```bash
   cd ../terraform/
   ```
2. Copy the example variables file:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```
3. Initialize Terraform:
   ```bash
   terraform init
   ```
4. Review the planned resources:
   ```bash
   terraform plan
   ```
5. Apply the configuration:
   ```bash
   terraform apply
   ```
Once complete, Terraform will output values similar to this:
```
aws_region       = "us-east-1"
profile_arn      = "arn:aws:rolesanywhere:us-east-1:123456789012:profile/xxxx-xxxx"
role_arn         = "arn:aws:rolesanywhere:us-east-1:123456789012:role/xxxx-xxxx"
s3_bucket_name   = "roles-anywhere-demo-xxxxxx"
trust_anchor_arn = "arn:aws:rolesanywhere:us-east-1:123456789012:trust-anchor/xxxx-xxxx"
```
Keep these outputs handy.

---

## Step 3: Configure AWS Config

Configure your local AWS configuration to invoke `aws_signing_helper` dynamically.

1. Open your local AWS configuration file (`~/.aws/config`).
2. Add a new profile, filling in the ARNs and paths from the Terraform outputs:
   ```ini
   [profile dev]
   region = us-east-1
   credential_process = /usr/local/bin/aws_signing_helper credential-process \
     --certificate /absolute/path/to/certs/workload/client.crt \
     --private-key /absolute/path/to/certs/workload/client.key \
     --trust-anchor-arn YOUR_TRUST_ANCHOR_ARN_FROM_TERRAFORM_OUTPUT \
     --profile-arn YOUR_PROFILE_ARN_FROM_TERRAFORM_OUTPUT \
     --role-arn YOUR_ROLE_ARN_FROM_TERRAFORM_OUTPUT
   ```

---

## Step 4: Verify Authentication & Isolation

Now, let's verify that the integration is working and that environment isolation is actively enforced.

### Test 1: Verify STS Identity
Run the STS verification script to check if credentials are successfully returned:
```bash
cd ../scripts/
chmod +x install-tools-arm64.sh test-sts.sh test-s3.sh
./test-sts.sh dev
```
You should see output demonstrating successful authentication as the assumed role.

### Test 2: S3 Prefix Isolation CLI Test
Run the S3 verification script with your generated bucket name:
```bash
./test-s3.sh YOUR_BUCKET_NAME dev
```
The script will perform:
1. Authorized listing under `dev/activity-inline/` -> Success.
2. Authorized upload under `dev/activity-inline/` -> Success.
3. Authorized download under `dev/activity-inline/` -> Success.
4. Unauthorized upload under `prod/activity-inline/` -> **Access Denied (Success)**.

### Test 3: Programmatic Python Test
Install Boto3 and run the Python programmatic test script:
```bash
pip install boto3
cd ../examples/
python boto3-test.py YOUR_BUCKET_NAME dev
```
This confirms that the standard Python SDK (`boto3`) natively supports Roles Anywhere without modifications by relying on the standard AWS credential chain.
