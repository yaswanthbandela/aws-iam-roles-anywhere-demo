# Architecture Overview

This document provides a detailed breakdown of the cryptographic and identity exchange architecture used in the **AWS IAM Roles Anywhere** demonstration.

## Workflow Diagram

```
+-----------------------------------------------------------------------------------+
|                              EXTERNAL WORKLOAD                                    |
|                                                                                   |
|  [boto3 / AWS CLI]                                                                |
|         │                                                                         |
|         ▼ (calls credential_process)                                              |
|  [aws_signing_helper]                                                             |
|         │                                                                         |
|         ├─────── Signs string-to-sign using Client Private Key                    |
|         └─────── Sends X.509 Client Cert + Signature in request                  |
+─────────────────────────────────┬─────────────────────────────────────────────────+
                                  │
                                  ▼ (HTTP POST / CreateSession)
+───────────────────────────────────────────────────────────────────────────────────+
|                                  AWS CLOUD                                        |
|                                                                                   |
|  [IAM Roles Anywhere Service]                                                     |
|         │                                                                         |
|         ├─────── 1. Validates Client Cert against trust anchor (CA.crt)          |
|         ├─────── 2. Matches signature to prove private key possession             |
|         └─────── 3. Authorizes request via Profile configuration                 |
|                                 │
|                                 ▼ (Assumes IAM Role via STS)
|  [AWS STS (Security Token Service)]                                               |
|         │                                                                         |
|         ▼ (returns AccessKeyId, SecretAccessKey, SessionToken)                    |
+─────────────────────────────────┬─────────────────────────────────────────────────+
                                  │
                                  ▼ (Temporary Credentials returned to Workload)
+─────────────────────────────────┴─────────────────────────────────────────────────+
|  [boto3 / AWS CLI] (Performs isolated S3 operations using temporary token)       |
|                                 │
|                                 ▼ (List / Get / Put)
|  [AWS S3 Bucket] <─── isolated access to dev/ or prod/ prefixes                   |
+-----------------------------------------------------------------------------------+
```

## Architectural Components

### 1. Cryptographic Trust Anchor
The foundation of the identity trust is the X.509 Certificate Authority (CA) root certificate. The public CA cert is registered in AWS IAM Roles Anywhere as a **Trust Anchor**. This establishes that AWS will trust any client certificate signed by this CA.

### 2. Client Certificates
Each external workload (bare-metal server, VM, or container outside AWS) is provisioned with a unique client certificate and private key. During the credential exchange, the client does not send the private key to AWS. Instead, the `aws_signing_helper` signs the API request locally, proving ownership of the private key, and attaches the client certificate for identification.

### 3. Roles Anywhere Profile
The **Profile** acts as a control plane binding the Trust Anchor to target IAM Roles. It defines:
- Which IAM roles can be assumed by workloads authenticating through the Trust Anchor.
- The session duration (e.g., 1 hour).
- Optional session policies to restrict permission boundaries.

### 4. Target IAM Role
The role that the external workload assumes. Its Trust Policy allows `rolesanywhere.amazonaws.com` as a trusted principal, conditionally limited to the Trust Anchor ARN. When the session is assumed, STS issues temporary access credentials with the permissions assigned to this role.

### 5. Isolated S3 Operations
Once temporary credentials are returned to the client, they are loaded into the standard SDK credential chain. The client can write and read only within its authorized environment prefix (`dev/` or `prod/`), enforced by the role's IAM policy.
