#!/usr/bin/env bash
set -euo pipefail

echo "=== System Architecture Validation ==="
ARCH=$(uname -m)
OS=$(uname -s | tr '[:upper:]' '[:lower:]')

echo "Detected OS:           ${OS}"
echo "Detected Architecture: ${ARCH}"

if [[ "${ARCH}" != "aarch64" && "${ARCH}" != "arm64" ]]; then
  echo "[WARNING] This script is optimized for ARM64 (aarch64) systems."
  echo "Proceeding with architecture: ${ARCH}"
fi

echo -e "\n=== 1. Installing ARM64 AWS CLI v2 ==="
if command -v aws &>/dev/null; then
  echo "[+] AWS CLI is already installed. Skipping."
else
  if [[ "${OS}" == "linux" ]]; then
    echo "Downloading AWS CLI v2 for Linux ARM64..."
    curl -L "https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip" -o "awscliv2.zip"
    
    echo "Extracting AWS CLI package..."
    apt-get update && apt-get install -y unzip || yum install -y unzip || true
    unzip -q awscliv2.zip
    
    echo "Running installer..."
    sudo ./aws/install
    rm -rf awscliv2.zip ./aws
    echo "[+] AWS CLI successfully installed!"
  elif [[ "${OS}" == "darwin" ]]; then
    echo "Downloading AWS CLI v2 for macOS GUI/CLI installer..."
    curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
    sudo installer -pkg AWSCLIV2.pkg -target /
    rm AWSCLIV2.pkg
    echo "[+] AWS CLI successfully installed on macOS!"
  else
    echo "[-] Unsupported OS for automated AWS CLI install. Please install manually."
  fi
fi

echo -e "\n=== 2. Installing aws_signing_helper (ARM64) ==="
# Define the latest official Roles Anywhere signing helper URL for Linux/macOS ARM64
if [[ "${OS}" == "linux" ]]; then
  HELPER_URL="https://rolesanywhere.amazonaws.com/releases/1.4.0/linux/arm64/aws_signing_helper"
elif [[ "${OS}" == "darwin" ]]; then
  HELPER_URL="https://rolesanywhere.amazonaws.com/releases/1.4.0/darwin/arm64/aws_signing_helper"
else
  echo "[-] Unsupported OS for automated aws_signing_helper install. Please download manually."
  exit 1
fi

echo "Downloading aws_signing_helper from ${HELPER_URL}..."
curl -L -o aws_signing_helper "${HELPER_URL}"

echo "Moving binary to /usr/local/bin..."
sudo mv aws_signing_helper /usr/local/bin/aws_signing_helper
sudo chmod +x /usr/local/bin/aws_signing_helper

echo "[+] aws_signing_helper successfully installed at /usr/local/bin/aws_signing_helper"
/usr/local/bin/aws_signing_helper --version
