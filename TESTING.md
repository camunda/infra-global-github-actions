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

### Docker image tags (`build-docker-image`)

Test: [`.github/workflows/test-build-docker-image.yml`](.github/workflows/test-build-docker-image.yml). On a pull request it runs the action four times against `build-docker-image/test/Dockerfile` (`FROM scratch`, loaded locally, never pushed) and compares the tags in the `image_metadata` output with [`assert-tags.sh`](build-docker-image/test/assert-tags.sh).

| Usage path | Covered by |
|---|---|
| Default tags (`pr-<number>` on a pull request) | step "Build with the default tags" |
| `extra_tags` added to the default tags | step "Build with extra_tags" |
| `tags` replaces the default tags | step "Build with tags" |
| `extra_tags` added to `tags` | step "Build with tags and extra_tags" |

Not covered: pushing to a registry and every authentication path, the branch, tag and `latest` rules (only pull request events run), and multi-platform builds.

### Argo CD CLI (`quay.io/argoproj/argocd`)

Test: [`.github/workflows/test-preview-env.yml`](.github/workflows/test-preview-env.yml), against the real Argo CD at `argocd.int.camunda.com`. It deploys a small chart (`preview-env/test/chart`: a Namespace and a ConfigMap, so destroying the app removes its namespace) into the `infra-actions-previews` project, asserts `Synced/Healthy`, syncs it, destroys it and asserts it is gone. It prints `argocd version` (client and server), so a client/server skew shows up in the run.

| Usage path | Consumers | Covered by |
|---|---|---|
| `preview-env/create`: CLI download and cache, `app create --upsert`, `app get`, `app sync --async --force`, health polling | camunda, connectors, cawemo, identity, camunda-hub | `test-preview-env.yml`, step "Deploy the test app" |
| `preview-env/destroy`: `app delete --yes` | same | `test-preview-env.yml`, steps "Destroy the test app" and "Assert the app is gone" |
| `argocd-sync-applications`: `app sync`, `app wait --sync`, `app wait --health` | none found | `test-preview-env.yml`, step "Sync the app through argocd-sync-applications" |

Not covered: Teleport and Kubernetes events on failure, the GitHub environment deletion (needs `administration:write`), and `argocd-delete-applications` (not in the Renovate bump).

The `infra-actions-previews` Argo CD project and its token are defined in `camunda/infra-core`. The token lives in Vault at `secret/products/infra/ci/infra-actions-previews` (key `ARGOCD_TOKEN`).

### Stale backport tracker (`stale-backport-tracker`)

Test: [`.github/workflows/test-stale-backport-tracker.yml`](.github/workflows/test-stale-backport-tracker.yml), offline, against a stub `gh` (`stale-backport-tracker/test/bin/gh`) that serves generated fixtures. The `scripts` job runs `stale-backport-tracker/test/run-tests.sh` over the collect, format and notify scripts. The `actions` job runs the composite actions through the stub and asserts their outputs; `notify-slack` runs only in dry run, against an unreachable Vault and an empty Slack token.

| Usage path | Consumers | Covered by |
|---|---|---|
| `collect`: `stable/` and `self-managed/` prefixes, exact `target-branch`, threshold, backport authors, grouping and enrichment | camunda, camunda-hub | `run-tests.sh` "collect" checks, job `actions` |
| `format-slack`: default and custom title, cc footer, clean report | same | `run-tests.sh` "format" checks, job `actions` |
| `notify-github`: dry run (comment body, mentions), real writes, a failed comment or label fails the run | same | `run-tests.sh` "notify" checks, job `actions` |
| `format-slack`: PR titles and names are escaped for Slack (`<!channel>` cannot ping, a title is cut at 60 characters before it is escaped); `notify-github`: an `@` in the original PR's title does not mention anyone | same | `run-tests.sh` "Slack markup" and "dry run" checks |
| `format-slack`: the Slack user map (simple and rich format, a real-name key, the login first, `SLACK_USER_MAP_FILE` first, the list of users that could not be resolved, a bot's PR with its approvers) | same | `run-tests.sh` "Slack user map" checks |
| `select-slack-report.sh`: the report is found by its first block, with the default or a custom title, as a report or a clean report; a longer title, another bot, a user and a message that only mentions the title are not the report; the output is the real output of `format-slack` | same | `run-tests.sh` "which Slack message is the report" checks |
| `format-slack`: the 50-block Slack limit (at most 46 content blocks, the truncation notice, the 3 footer blocks) with and without group dividers | same | `run-tests.sh` "50 blocks" checks |
| `collect`, `format-slack`, `notify-github`: several repositories, with the same original and backport PR numbers in each. One group per repository, repository-scoped comments, labels and report sections, a clean repository still listed | camunda | `run-tests.sh` "several repositories" checks |
| `notify-github`: an old reminder is deleted and recreated (a failed delete fails the run and posts no duplicate), unreadable earlier comments fail the run without writes, a recent reminder only repairs a missing label | same | `run-tests.sh` "notify" checks |
| `collect`: a PR by the backport author without a `Backport of #N` line is ignored | camunda-hub | `run-tests.sh` "collect" checks |
| `collect`: camunda-hub's backport author (`camunda-hub-helper`) is found only through `backport_authors` | camunda-hub | `run-tests.sh` "collect" checks |
| `notify-slack`: dry run tolerates a Vault failure and posts nothing (the text of the summary is not asserted) | same | job `actions` |
| A change to the reusable workflow is released: it must come with a change under `stale-backport-tracker/` | camunda, camunda-hub | job `release-guard` |

Not covered, and an accepted risk pending sign-off by the maintainers:

- The reusable workflow `.github/workflows/stale-backport-tracker.yml`: Vault and GitHub App token steps, the Slack find, update, pin and unpin calls, and the real `gh` and Slack API behaviour (the `base:` search qualifier was checked against camunda/camunda and camunda-hub and matches both `stable/` and `self-managed/`; the post-filter stays as a safeguard). The Renovate bumps of `hashicorp/vault-action` and `slackapi/slack-github-action` are not automerged, because nothing here runs them against real Vault and Slack. Its `$/` references resolve only when a caller calls the workflow, not on this repository's pull requests (checked once from camunda/camunda, run 48300984775). It is verified by a `dry_run: true` run from each caller, which prints the Slack blocks to the job summary and writes nothing.
- The `find-message`, update, post, pin and unpin steps of `notify-slack` against the real Slack API: the paging of `conversations.history` and the failure of a real run when Slack cannot be read or does not accept the report. Which message is the report is tested (`select-slack-report.sh`), the calls around it are not.
- The real Slack API.

### Self-pinned actions (`camunda/infra-global-github-actions/*`)

This repository's own workflows pin its actions as `@<sha> # <family>-X.Y.Z`; Renovate bumps them via `renovate-action-versions.json5`.

| Pinned family | Used in | Runs on the bump PR | Automerge |
|---|---|---|---|
| `configure-maintenance-pull-request` | `maintenance.yml` | yes (`pull_request: opened, labeled, synchronize`); label, project and reviewer are applied on `opened` only | major, minor, patch |
| `generate-github-app-token-from-vault-secrets` | `maintenance.yml`, `add-to-monorepo-os.yml`, `stale-backport-tracker/github-app-token` | yes, on every push via `maintenance.yml` (Vault JWT login and token mint, access to this repository only) | manual |
| `pull-request` (`validate-title`, `release`, `automerge`) | `validate-title.yml`, `release.yml`, `automerge.yml` | only `validate-title`; `release` runs on push to `main`, `automerge` on a weekly cron | manual |
| `add-to-monorepo-os` | `add-to-monorepo-os.yml` | no (pilot users only; unit tests cover HEAD, not the pin) | manual |

`maintenance.yml` asserts the outcome: on every run the generated token reads this repository, and on `opened` and `synchronize` runs of Renovate PRs the `dependency-upgrade` label is set (and the `infra-maintenance-dri` team requested on `opened`).

Automerge for `generate-github-app-token-from-vault-secrets` needs a PR-time test of the usages `maintenance.yml` does not cover first: a list of several `repositories` and an `owner` other than this repository (both used by the stale backport tracker, through `stale-backport-tracker/github-app-token`).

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
