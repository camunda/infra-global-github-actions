# Index signing keys

The action trusts an index only when its signature verifies with one of the public keys in this folder. It reads keys from this folder only, never from an input, an environment variable or the network.

- One PEM file per key, an ECDSA P-256 public key (Cloud KMS `EC_SIGN_P256_SHA256`), named `<keyId>.pem`.
- `keyId` is the sha256, in hex, of the key's DER public key (SubjectPublicKeyInfo), as `keyIdOf` in `scripts/lib/contract.mjs` of `camunda/infra-tools` computes it; the signature envelope names each signature's key by that `keyId`.
- Keys are added and removed by reviewed pull request only (`.github/CODEOWNERS`). A rotation adds the new key while the release signs with both keys, then removes the old one in a later action release.
- This folder holds `README.md` and the `*.pem` files, nothing else. CI checks that every key is a P-256 public key named by its keyId (`.github/workflows/test-infra-tools.yml`).
