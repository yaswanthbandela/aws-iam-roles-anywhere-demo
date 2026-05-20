#!/usr/bin/env bash
set -euo pipefail

# Directories
CERT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CA_DIR="${CERT_DIR}/ca"
WORKLOAD_DIR="${CERT_DIR}/workload"

echo "=== Initializing Certificate Directories ==="
mkdir -p "${CA_DIR}" "${WORKLOAD_DIR}"

echo "=== 1. Generating Certificate Authority (CA) ==="
# Generate CA Private Key
openssl genrsa -out "${CA_DIR}/ca.key" 4096
chmod 600 "${CA_DIR}/ca.key"

# Generate CA Certificate
openssl req -new -x509 -days 3650 \
  -config "${CERT_DIR}/openssl.cnf" \
  -key "${CA_DIR}/ca.key" \
  -out "${CA_DIR}/ca.crt"

echo "=== 2. Generating Client Workload Credentials ==="
# Generate Workload Private Key
openssl genrsa -out "${WORKLOAD_DIR}/client.key" 2048
chmod 600 "${WORKLOAD_DIR}/client.key"

# Generate CSR (Certificate Signing Request)
openssl req -new \
  -config "${CERT_DIR}/client-openssl.cnf" \
  -key "${WORKLOAD_DIR}/client.key" \
  -out "${WORKLOAD_DIR}/client.csr"

# Sign Certificate using CA
openssl x509 -req -days 365 \
  -in "${WORKLOAD_DIR}/client.csr" \
  -CA "${CA_DIR}/ca.crt" \
  -CAkey "${CA_DIR}/ca.key" \
  -CAcreateserial \
  -extfile "${CERT_DIR}/client-openssl.cnf" \
  -extensions v3_req \
  -out "${WORKLOAD_DIR}/client.crt"

echo "=== 3. Restricting File Permissions ==="
chmod 600 "${WORKLOAD_DIR}/client.key"
chmod 644 "${WORKLOAD_DIR}/client.crt"
chmod 644 "${CA_DIR}/ca.crt"

echo "=== Certificate Generation Complete ==="
echo "CA Root Cert Location:     ${CA_DIR}/ca.crt"
echo "Client Workload Cert:      ${WORKLOAD_DIR}/client.crt"
echo "Client Workload Key:       ${WORKLOAD_DIR}/client.key"
