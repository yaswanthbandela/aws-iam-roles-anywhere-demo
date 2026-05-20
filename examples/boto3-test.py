#!/usr/bin/env python3
import sys
import boto3
from botocore.exceptions import ClientError

def test_s3_isolation(bucket_name, environment="dev"):
    print(f"Initializing boto3 session using profile: '{environment}'")
    try:
        session = boto3.Session(profile_name=environment)
        s3_client = session.client("s3")
    except Exception as e:
        print(f"[-] Failed to load session with profile '{environment}': {e}")
        sys.exit(1)

    print("\n--- Testing STS Identity Verification ---")
    try:
        sts = session.client("sts")
        caller_identity = sts.get_caller_identity()
        print(f"[+] Successfully assumed IAM Role Anywhere:")
        print(f"    ARN: {caller_identity['Arn']}")
        print(f"    Assumed Role ID: {caller_identity['UserId']}")
    except Exception as e:
        print(f"[-] STS Verification failed: {e}")
        sys.exit(1)

    allowed_prefix = f"{environment}/activity-inline/test.txt"
    denied_prefix = "prod/activity-inline/test.txt" if environment == "dev" else "dev/activity-inline/test.txt"

    print(f"\n--- 1. Testing Authorized S3 PutObject ({allowed_prefix}) ---")
    try:
        s3_client.put_object(
            Bucket=bucket_name,
            Key=allowed_prefix,
            Body=b"Keyless AWS access via IAM Roles Anywhere is working!"
        )
        print(f"[+] Success: Written object to s3://{bucket_name}/{allowed_prefix}")
    except ClientError as e:
        print(f"[-] Unauthorized upload failed (unexpected): {e}")

    print(f"\n--- 2. Testing Authorized S3 GetObject ({allowed_prefix}) ---")
    try:
        response = s3_client.get_object(Bucket=bucket_name, Key=allowed_prefix)
        content = response["Body"].read().decode("utf-8")
        print(f"[+] Success: Retrieved content: '{content}'")
    except ClientError as e:
        print(f"[-] Object retrieval failed: {e}")

    print(f"\n--- 3. Testing Unauthorized S3 PutObject ({denied_prefix}) ---")
    try:
        s3_client.put_object(
            Bucket=bucket_name,
            Key=denied_prefix,
            Body=b"This write should be blocked!"
        )
        print("[-] Failure: Wrote to unauthorized prefix (policy failed!)")
    except ClientError as e:
        if e.response["Error"]["Code"] == "AccessDenied":
            print(f"[+] Success: Access Denied as expected! {e.response['Error']['Message']}")
        else:
            print(f"[-] Unexpected error code: {e}")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python boto3-test.py <bucket-name> [environment]")
        sys.exit(1)

    target_bucket = sys.argv[1]
    target_env = sys.argv[2] if len(sys.argv) > 2 else "dev"
    test_s3_isolation(target_bucket, target_env)
