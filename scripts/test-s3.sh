#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <s3-bucket-name> [profile-name]"
  exit 1
fi

BUCKET=$1
PROFILE=${2:-dev}

echo "======================================================================"
echo "S3 Environmental Isolation Tests"
echo "Bucket:  s3://${BUCKET}"
echo "Profile: ${PROFILE}"
echo "======================================================================"

ALLOWED_PREFIX="${PROFILE}/activity-inline"
if [[ "${PROFILE}" == "dev" ]]; then
  DENIED_PREFIX="prod/activity-inline"
else
  DENIED_PREFIX="dev/activity-inline"
fi

TEST_FILE="s3-verification.txt"
echo "Temporary local authentication test file generated." > "${TEST_FILE}"

echo -e "\n--- 1. Listing S3 Bucket Prefix (${ALLOWED_PREFIX}/) ---"
if aws s3 ls "s3://${BUCKET}/${ALLOWED_PREFIX}/" --profile "${PROFILE}"; then
  echo "[+] Success: Listing prefix allowed."
else
  echo "[-] Failure: Could not list permitted prefix directory."
fi

echo -e "\n--- 2. Writing Object to Permitted Prefix (s3://${BUCKET}/${ALLOWED_PREFIX}/${TEST_FILE}) ---"
if aws s3 cp "${TEST_FILE}" "s3://${BUCKET}/${ALLOWED_PREFIX}/${TEST_FILE}" --profile "${PROFILE}"; then
  echo "[+] Success: Object uploaded successfully."
else
  echo "[-] Failure: Could not write object to permitted path."
fi

echo -e "\n--- 3. Reading Object from Permitted Prefix ---"
if aws s3 cp "s3://${BUCKET}/${ALLOWED_PREFIX}/${TEST_FILE}" "downloaded-test.txt" --profile "${PROFILE}"; then
  echo "[+] Success: Object downloaded successfully. Content:"
  cat downloaded-test.txt
  rm downloaded-test.txt
else
  echo "[-] Failure: Could not read object from permitted path."
fi

echo -e "\n--- 4. Attempting Write to Forbidden Prefix (s3://${BUCKET}/${DENIED_PREFIX}/${TEST_FILE}) ---"
if aws s3 cp "${TEST_FILE}" "s3://${BUCKET}/${DENIED_PREFIX}/${TEST_FILE}" --profile "${PROFILE}" 2>&1; then
  echo "[-] Failure: Successfully wrote to unauthorized path! (Policy Error)"
else
  echo "[+] Success: Write blocked by IAM Policy (Access Denied as expected)."
fi

# Cleanup
rm -f "${TEST_FILE}"
echo -e "\n=== Tests Completed ==="
