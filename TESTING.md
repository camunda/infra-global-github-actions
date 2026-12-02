# Testing

## What

Which actions have a CI test, which usage paths it covers, and which risks are accepted.

## Why

Other repositories consume these actions directly from `main`. A broken action breaks their CI, and Renovate bumps tools inside the actions without anyone running them.

## How

### Renovate preset (`renovate-action-versions.json5`)

Test: [`.github/workflows/test-renovate-preset.yml`](.github/workflows/test-renovate-preset.yml), running [`tests/renovate-preset/test.sh`](tests/renovate-preset/test.sh) in the Renovate image. It runs `renovate --platform=local --dry-run=extract` with only the preset on the fixtures in `tests/renovate-preset/` and asserts the `pull-request-1.1.0` pin is extracted from a `.github/workflows/` workflow, a workflow outside `.github/` and an `action.yml`, and that `README.md` is not scanned.

| Usage path | Consumers | Covered by |
|---|---|---|
| Custom manager file patterns and regex: family, version and digest extraction | every repository extending the preset | `test.sh` extraction assertions |

Not covered: the `github-tags` lookup and the update Renovate proposes (needs a token and the network).

### Renovate preset for tool versions (`renovate-infra-tools.json5`)

Test: [`.github/workflows/test-renovate-infra-tools.yml`](.github/workflows/test-renovate-infra-tools.yml), running [`tests/renovate-infra-tools/test.sh`](tests/renovate-infra-tools/test.sh) in the Renovate image. It runs `renovate --platform=local --dry-run=lookup` with only the preset on the fixtures in `tests/renovate-infra-tools/`, with its datasource URL pointing to a local server that serves the versions of `jq` and `node`, and asserts the selectors it tracks, the versioning of each tool and the updates it proposes.

| Usage path | Consumers | Covered by |
|---|---|---|
| Recursive regex manager: exact `<tool>@<version>` lines in the `tools` and `tool-cache` inputs of the `infra-tools` step, as a block or on one line, in workflows and `action.yml`; no match for version prefixes, other actions' inputs and text outside the inputs | repositories using the `infra-tools` action | `test.sh` dependency assertions |
| `custom.infra-tools` datasource and versioning per tool (`node` semver, `jq` loose) | same | `test.sh` update assertions |

Not covered: the real `https://camunda.github.io/infra-tools/<tool>.json` files (deployed by the release of `camunda/infra-tools`, not by this repository) and the pull requests Renovate opens (the local platform opens none).

### infra-tools action (`infra-tools`)

Test: [`.github/workflows/test-infra-tools.yml`](.github/workflows/test-infra-tools.yml). The files of `infra-tools/` are synced from `camunda/infra-tools` (see [`infra-tools/SYNC.md`](infra-tools/SYNC.md)), where the action is tested against a fake registry.

| Usage path | Consumers | Covered by |
|---|---|---|
| `infra-tools/setup.sh` is free of shellcheck findings | every repository using the action | `shellcheck` job |
| The keyring `infra-tools/keys/` holds only `README.md` and `<keyId>.pem` files, each an ECDSA P-256 public key named by the sha256 of its DER encoding | same | `keyring` job: `tests/infra-tools/check-keys.sh`, itself tested on good and bad keyrings by `tests/infra-tools/test.sh` |

Not covered here: running the action (install from an index, and rejection of a bad signature, an unknown key, a wrong digest and a release below `min-release`), which the tests of `camunda/infra-tools` cover until they move here.

### Argo CD CLI (`quay.io/argoproj/argocd`)

Test: [`.github/workflows/test-preview-env.yml`](.github/workflows/test-preview-env.yml), against the real Argo CD at `argocd.int.camunda.com`. It deploys a small chart (`preview-env/test/chart`: a Namespace and a ConfigMap, so destroying the app removes its namespace) into the `infra-actions-previews` project, asserts `Synced/Healthy`, syncs it, destroys it and asserts it is gone. It prints `argocd version` (client and server), so a client/server skew shows up in the run.

| Usage path | Consumers | Covered by |
|---|---|---|
| `preview-env/create`: CLI download and cache, `app create --upsert`, `app get`, `app sync --async --force`, health polling | camunda, connectors, cawemo, identity, camunda-hub | `test-preview-env.yml`, step "Deploy the test app" |
| `preview-env/destroy`: `app delete --yes` | same | `test-preview-env.yml`, steps "Destroy the test app" and "Assert the app is gone" |
| `argocd-sync-applications`: `app sync`, `app wait --sync`, `app wait --health` | none found | `test-preview-env.yml`, step "Sync the app through argocd-sync-applications" |

Not covered: Teleport and Kubernetes events on failure, the GitHub environment deletion (needs `administration:write`), and `argocd-delete-applications` (not in the Renovate bump).

The `infra-actions-previews` Argo CD project and its token are defined in `camunda/infra-core`. The token lives in Vault at `secret/products/infra/ci/infra-actions-previews` (key `ARGOCD_TOKEN`).

### Self-pinned actions (`camunda/infra-global-github-actions/*`)

This repository's own workflows pin its actions as `@<sha> # <family>-X.Y.Z`; Renovate bumps them via `renovate-action-versions.json5`.

| Pinned family | Used in | Runs on the bump PR | Automerge |
|---|---|---|---|
| `configure-maintenance-pull-request` | `maintenance.yml` | yes (`pull_request: opened, labeled, synchronize`); label, project and reviewer are applied on `opened` only | major, minor, patch |
| `generate-github-app-token-from-vault-secrets` | `maintenance.yml`, `add-to-monorepo-os.yml` | yes, on every push via `maintenance.yml` (Vault JWT login and token mint) | major, minor, patch |
| `pull-request` (`validate-title`, `release`, `automerge`) | `validate-title.yml`, `release.yml`, `automerge.yml` | only `validate-title`; `release` runs on push to `main`, `automerge` on a weekly cron | manual |
| `add-to-monorepo-os` | `add-to-monorepo-os.yml` | no (pilot users only; unit tests cover HEAD, not the pin) | manual |

`maintenance.yml` asserts the outcome: on every run the generated token reads this repository, and on `opened` and `synchronize` runs of Renovate PRs the `dependency-upgrade` label is set (and the `infra-maintenance-dri` team requested on `opened`).

Automerge for `pull-request` and `add-to-monorepo-os` needs a PR-time test of the pinned action first:

- `pull-request/release` runs release-please, which reads its config from the default branch and writes release PRs, so it cannot run safely on a pull request.
- `add-to-monorepo-os` mints its token through a Vault role bound to `add-to-monorepo-os.yml`, so no other workflow here can run it.

### Rerun failed run (`rerun-failed-run`)

Test: [`.github/workflows/test-rerun-failed-run.yml`](.github/workflows/test-rerun-failed-run.yml). Attempt 1 of each run is red by design: the `flaky` job fails with a marker, and the check turns green once the rerun's attempt 2 passes.

| Usage path | Consumers | Covered by |
|---|---|---|
| Vault input validation: default method without JWT inputs, `vault-auth-method: approle` | every caller | `validate` job, against a local stub Vault that must receive no request |
| Default (`jwt`) Vault login, RETRIGGER app token, dispatch of `retry-worfklow-run.yml` | camunda, camunda-docs, camunda-optimize, infra-core, c8-multi-region and others | `retry` job |
| `retry-worfklow-run.yml`: wait for the run, find the error message in the annotations, rerun the failed jobs | same | the second attempt of the run |

Not covered: `notify-back-on-error` and `rerun-whole-workflow`. The retry workflow and `check-annotations-and-logs` run from `main`, so a change to them is tested only after merge.

### Generate GitHub App token from Vault secrets (`generate-github-app-token-from-vault-secrets`)

Test: [`.github/workflows/test-generate-github-app-token-from-vault-secrets.yml`](.github/workflows/test-generate-github-app-token-from-vault-secrets.yml).

| Usage path | Consumers | Covered by |
|---|---|---|
| Vault input validation: default method without JWT inputs, `vault-auth-method: approle` | every caller | `validate` job, against a local stub Vault that must receive no request |
| Default (`jwt`) Vault login, App ID and key import, token mint | camunda, infra-core, camunda-hub, this repository and others | `mint` job: the token must read this repository |

Not covered: `skip-token-revoke`, `owner` and `repositories` scoping.
