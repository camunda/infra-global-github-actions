#!/usr/bin/env bash
# Checks the keyring of the infra-tools action: the folder holds README.md and one <keyId>.pem per key, nothing else, and each
# key is an ECDSA P-256 public key whose keyId (the sha256, in hex, of its DER public key) is the name of its file. The action
# only trusts a key of this folder, so a wrong file here is either a key it ignores or a key nobody meant to trust.
# Needs openssl only. Prints every error, exits 1 on any.
# Usage: check-keys.sh [keyring folder] (default: infra-tools/keys of this repository)
set -euo pipefail

keyring="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/infra-tools/keys}"
[[ -d "${keyring}" ]] || { echo "::error::${keyring} is not a folder"; exit 1; }

errors=0
keys=0
error() {
  echo "::error::${1}"
  errors=$((errors + 1))
}

# dotglob: a hidden file is a file too.
shopt -s nullglob dotglob
for path in "${keyring}"/*; do
  name="${path##*/}"
  if [[ ! -f "${path}" || -L "${path}" ]]; then
    error "${name}: not a regular file"
  elif [[ "${name}" == README.md ]]; then
    continue
  elif [[ ! "${name}" =~ ^[0-9a-f]{64}\.pem$ ]]; then
    error "${name}: neither README.md nor <keyId>.pem"
  elif [[ "$(grep -c '^-----BEGIN' "${path}")" != 1 || "$(grep -c '^-----BEGIN PUBLIC KEY-----$' "${path}")" != 1 ]]; then
    error "${name}: not exactly one PEM block, a PUBLIC KEY"
  elif ! text="$(openssl pkey -pubin -in "${path}" -noout -text 2>&1)"; then
    error "${name}: not a public key (${text//$'\n'/ })"
  elif ! grep -q '^ASN1 OID: prime256v1$' <<<"${text}"; then
    error "${name}: not an ECDSA P-256 key"
  else
    key_id="$(openssl pkey -pubin -in "${path}" -pubout -outform DER | openssl dgst -sha256 | awk '{ print $NF }')"
    if [[ "${key_id}.pem" != "${name}" ]]; then
      error "${name}: its keyId is ${key_id}"
    else
      keys=$((keys + 1))
    fi
  fi
done

if [[ "${errors}" -gt 0 ]]; then
  exit 1
fi
echo "${keyring}: ${keys} P-256 key(s) named by their keyId"
