# AWS IAM Roles Anywhere Demo

A production-quality open-source repository demonstrating how external/on-premises workloads securely access **AWS S3** without relying on static AWS access keys, leveraging **AWS IAM Roles Anywhere** and X.509 certificate authentication.

---

## Architecture Flow

```
External Workload (Bare Metal / VM / Container)
  │
  ├── 1. Generates cryptographic signature of payload via Client Private Key
  └── 2. Invokes aws_signing_helper via credential_process
        │
        ▼ (POST / CreateSession with Client Cert & Signature)
AWS IAM Roles Anywhere Service
  │
  ├── 3. Validates certificate chain against Trust Anchor (CA.crt)
  ├── 4. Authenticates signature, proving workload possesses Private Key
  └── 5. Grants temporary STS credentials as authorized by Profile
        │
        ▼ (Temporary AccessKeyId, SecretAccessKey, SessionToken returned)
External Workload (boto3 / AWS CLI)
  │
  └── 6. Executes secure list/read/write requests restricted by prefix
        │
        ▼ (isolated S3 prefixes)
AWS S3 Bucket (dev/ or prod/ folders)
```

---

## Why AWS IAM Roles Anywhere?

Historically, external, hybrid, or multicloud workloads required long-lived, static credentials (`AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`) stored in configuration files or env variables. This represents a massive security risk: if a key leaks, it remains active indefinitely until explicitly revoked, and anyone in possession of the strings can use them from anywhere.

**AWS IAM Roles Anywhere** completely eliminates static credentials:
1. **Dynamic STS Sessions**: Workloads exchange cryptographic X.509 identity certificates for short-lived (1-hour) temporary STS sessions.
2. **Proof of Possession**: AWS validates signatures generated using private keys that never leave your workload's security perimeter.
3. **Seamless Revocation**: Compromised certificates can be immediately blacklisted via Certificate Revocation Lists (CRLs) registered in AWS without modifying workload configurations.

---

## Quick Start Setup

For complete, detailed instructions, check the [Setup Guide](docs/setup-guide.md).

### 1. Generate Certificates
```bash
cd certs/
chmod +x create-certs.sh
./create-certs.sh
```

### 2. Provision AWS Infrastructure
```bash
cd ../terraform/
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform apply
```

### 3. Update AWS Configuration
Configure your `~/.aws/config` to use the dynamic signing process (substituting output ARNs and absolute certificate paths):
```ini
[profile dev]
region = us-east-1
credential_process = /usr/local/bin/aws_signing_helper credential-process \
  --certificate /absolute/path/to/certs/workload/client.crt \
  --private-key /absolute/path/to/certs/workload/client.key \
  --trust-anchor-arn arn:aws:rolesanywhere:us-east-1:123456789012:trust-anchor/YOUR_ID \
  --profile-arn arn:aws:rolesanywhere:us-east-1:123456789012:profile/YOUR_ID \
  --role-arn arn:aws:rolesanywhere:us-east-1:123456789012:role/YOUR_ROLE
```

### 4. Verify Access
Run the automated verification scripts:
```bash
cd ../scripts/
chmod +x install-tools-arm64.sh test-sts.sh test-s3.sh
./test-sts.sh dev
./test-s3.sh YOUR_BUCKET_NAME dev
```

---

## SDK & Docker Integration

### Boto3 Native Credential Chain
Since Boto3 automatically reads the active `~/.aws/config` settings, you can authenticate keylessly by creating sessions with the correct profile:
```python
import boto3

# Initializes and triggers credential_process under the hood
session = boto3.Session(profile_name="dev")
s3 = session.client("s3")

# Put object inside the permitted dev environment prefix
s3.put_object(
    Bucket="YOUR_BUCKET_NAME",
    Key="dev/activity-inline/data.txt",
    Body=b"Keyless writing from Boto3!"
)
```
See the complete python example at [examples/boto3-test.py](examples/boto3-test.py).

### Docker Container volume Mount
Map the workload private key/certificate and AWS configuration as read-only volume mounts:
```yaml
services:
  workload:
    image: python:3.11-slim
    volumes:
      - ./certs:/certs:ro
      - ./examples/aws-config-example:/root/.aws/config:ro
    environment:
      - AWS_PROFILE=dev-docker
```
See the complete compose blueprint at [examples/docker-compose-example.yml](examples/docker-compose-example.yml).

---

## Architectural Diagram Suggestions
When preparing visual assets for a blog post or GitHub repository representation, consider creating:
1. **Sequence Diagram**: Visualizing the handshake between `aws_signing_helper`, the IAM Roles Anywhere endpoint, and AWS STS.
2. **Access Control Diagram**: Showing how the single bucket contains prefixes for `dev/` and `prod/` and how policy statements restrict role assume profiles to their matching prefix namespaces.

---

## LinkedIn Announcement Post
Below is a technical, engineering-focused LinkedIn post for introducing the project:

```
🔒 Eliminating static AWS Access Keys for external workloads is one of the most impactful security improvements a team can make.

I have just open-sourced a complete, production-ready blueprint demonstrating how to implement AWS IAM Roles Anywhere for hybrid, external, and multicloud workloads. No static keys. No long-lived credentials. Just pure cryptographic X.509 authentication.

What this demo demonstrates:
✅ IAM Roles Anywhere + Trust Anchor & Profile architecture
✅ Automated X.509 Certificate Generation (OpenSSL)
✅ Complete Terraform Infrastructure-as-Code (modular S3 & IAM)
✅ Real-time environment prefix isolation (dev/ vs prod/)
✅ Seamless credential_process mapping with aws_signing_helper
✅ Native boto3 (Python SDK) & Docker volume integration
✅ Multi-architecture ARM64 scripts

If you are looking to secure your hybrid cloud infrastructure or migrate legacy servers away from static AWS_ACCESS_KEYs, check out the repository!

🔗 [Link to GitHub Repository]

#AWS #CloudSecurity #IAM #DevOps #Terraform #OpenSource #InfoSec #HybridCloud
```

---

## GitHub Topics / Tags
Add these tags to your repository:
`aws-security` `iam-roles-anywhere` `keyless-authentication` `terraform-infrastructure` `boto3` `zero-trust` `on-premises` `hybrid-cloud` `x509-certificates` `aws-sts`
