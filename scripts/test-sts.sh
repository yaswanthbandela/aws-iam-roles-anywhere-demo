#!/usr/bin/env bash
set -euo pipefail

# Check for Profile parameter
PROFILE=${1:-dev}

echo "======================================================================"
echo "Verifying AWS IAM Roles Anywhere Credentials via AWS CLI (Profile: ${PROFILE})"
echo "======================================================================"

# Verify AWS CLI is installed
if ! command -v aws &>/dev/null; then
  echo "[-] Error: AWS CLI is not installed or not in PATH."
  exit 1
fi

# Run sts get-caller-identity
echo "Running: aws sts get-caller-identity --profile ${PROFILE}"
echo "----------------------------------------------------------------------"

if CALLER_IDENTITY=$(aws sts get-caller-identity --profile "${PROFILE}" 2>&1); then
  echo "[+] Authentication Successful!"
  echo "${CALLER_IDENTITY}"
  echo "----------------------------------------------------------------------"
  echo "[+] Success: Keyless credentials fetched via credential_process."
else
  echo "[-] Authentication Failed!"
  echo "Details:"
  echo "${CALLER_IDENTITY}"
  echo "----------------------------------------------------------------------"
  echo "Tip: Run with bash -x or check your config file permissions/paths."
  exit 1
fi
