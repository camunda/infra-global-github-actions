#!/usr/bin/env bash
# Tests check-keys.sh on keyrings built here: it accepts a P-256 public key named by its keyId, and rejects each way a key or a
# file can be wrong. Needs openssl only.
# Usage: test.sh
set -euo pipefail

cd "$(dirname "$0")"
check="$(pwd)/check-keys.sh"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

failed=0
# The keyId, computed another way than check-keys.sh does: the sha256 of the DER bytes inside the PEM.
key_id_of() { sed '/^-----/d' "$1" | tr -d '\n' | openssl base64 -d -A | openssl dgst -sha256 | awk '{ print $NF }'; }
p256() { openssl ecparam -name prime256v1 -genkey -noout 2>/dev/null; }

# expect <pass|fail> <name> <keyring folder>
expect() {
  local want="$1" name="$2" dir="$3" status=0
  "${check}" "${dir}" >"${work}/log" 2>&1 || status=$?
  if [[ "${want}" == pass && "${status}" -ne 0 ]] || [[ "${want}" == fail && "${status}" -eq 0 ]]; then
    echo "FAIL: ${name}: expected to ${want}, exit status ${status}" >&2
    cat "${work}/log" >&2
    failed=1
  else
    echo "ok: ${name} (${want})"
  fi
}

# A keyring with one good key, to change.
fresh() {
  local dir="${work}/$1"
  mkdir -p "${dir}"
  echo "# keys" >"${dir}/README.md"
  p256 | openssl pkey -pubout >"${work}/good.pem"
  cp "${work}/good.pem" "${dir}/$(key_id_of "${work}/good.pem").pem"
  echo "${dir}"
}

dir="$(fresh good)"
expect pass "a P-256 public key named by its keyId" "${dir}"

mkdir -p "${work}/readme-only" && echo "# keys" >"${work}/readme-only/README.md"
expect pass "a folder with a README and no key" "${work}/readme-only"

dir="$(fresh other-name)"
mv "${dir}"/[0-9a-f]*.pem "${dir}/$(printf '0%.0s' $(seq 64)).pem"
expect fail "a key not named by its keyId" "${dir}"

dir="$(fresh short-name)"
mv "${dir}"/[0-9a-f]*.pem "${dir}/key.pem"
expect fail "a key not named <keyId>.pem" "${dir}"

dir="$(fresh upper-case)"
mv "${dir}"/[0-9a-f]*.pem "${dir}/$(basename "${dir}"/[0-9a-f]*.pem .pem | tr a-f A-F).pem"
expect fail "a keyId in upper case" "${dir}"

dir="$(fresh p384)"
rm "${dir}"/[0-9a-f]*.pem
openssl ecparam -name secp384r1 -genkey -noout 2>/dev/null | openssl pkey -pubout >"${work}/p384.pem"
cp "${work}/p384.pem" "${dir}/$(key_id_of "${work}/p384.pem").pem"
expect fail "a P-384 key" "${dir}"

dir="$(fresh rsa)"
rm "${dir}"/[0-9a-f]*.pem
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 2>/dev/null | openssl pkey -pubout >"${work}/rsa.pem"
cp "${work}/rsa.pem" "${dir}/$(key_id_of "${work}/rsa.pem").pem"
expect fail "an RSA key" "${dir}"

dir="$(fresh private)"
rm "${dir}"/[0-9a-f]*.pem
p256 | openssl pkey >"${work}/private.pem"
cp "${work}/private.pem" "${dir}/$(key_id_of "${work}/private.pem").pem"
expect fail "a private key" "${dir}"

dir="$(fresh garbage)"
rm "${dir}"/[0-9a-f]*.pem
printf 'not a key\n' >"${dir}/$(printf 'a%.0s' $(seq 64)).pem"
expect fail "a file that is not a PEM" "${dir}"

dir="$(fresh two-keys)"
p256 | openssl pkey -pubout >>"${dir}"/[0-9a-f]*.pem
expect fail "two keys in one file" "${dir}"

dir="$(fresh extra-file)"
key_id_of "${work}/good.pem" >"${dir}/test-keys.txt"
expect fail "a file that is neither the README nor a key" "${dir}"

dir="$(fresh hidden-file)"
touch "${dir}/.gitkeep"
expect fail "a hidden file" "${dir}"

dir="$(fresh sub-folder)"
mkdir "${dir}/old"
expect fail "a sub-folder" "${dir}"

dir="$(fresh symlink)"
ln -s "${work}/good.pem" "${dir}/$(printf 'b%.0s' $(seq 64)).pem"
expect fail "a symbolic link" "${dir}"

# The keyring as checked in.
expect pass "infra-tools/keys of this repository" "$(cd ../.. && pwd)/infra-tools/keys"

if [[ "${failed}" -eq 0 ]]; then
  echo "PASS"
fi
exit "${failed}"
