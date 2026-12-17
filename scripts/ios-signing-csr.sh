#!/usr/bin/env bash
# Run manually in a trusted owner-controlled terminal, never in CI.
set -euo pipefail
umask 077
repo=autointel-AI/Autointel-AI
dir="$HOME/.autointel-ios-signing"
mkdir -p "$dir"
chmod 700 "$dir"
key="$dir/distribution.key"
csr="$dir/AutoIntel.certSigningRequest"
command -v openssl >/dev/null
command -v gh >/dev/null
gh auth status >/dev/null 2>&1 || { echo "Authenticate GitHub CLI as repository administrator first."; exit 1; }
if [[ ! -f "$key" ]]; then
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$key"
fi
openssl req -new -sha256 -key "$key" -subj "/CN=AutoIntel AI Distribution" -out "$csr"
openssl req -in "$csr" -noout -verify
echo "CSR ready at $csr. Only this public CSR may be downloaded."
echo "Private key remains outside the repository. Do not print, commit or download it to chat."
echo "Before storing the key, configure a restricted signing environment named ios-signing with trusted branch restrictions."
echo "After reviewing the environment, run the following command manually:"
echo 'gh secret set IOS_DISTRIBUTION_PRIVATE_KEY --repo autointel-AI/Autointel-AI --env ios-signing < "$HOME/.autointel-ios-signing/distribution.key"'
echo "Keep the key until secure storage and recovery are verified. Do not delete this workspace prematurely."
