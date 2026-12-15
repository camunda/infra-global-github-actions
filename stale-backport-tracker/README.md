# stale-backport-tracker

Finds backport PRs that stayed open longer than a threshold and nags about them:

- a **pinned Slack report**, created with the first run of the day and updated in place by every later run;
- a **comment** on each stale backport PR, mentioning its assignee (or the original PR's author or approvers), plus the `stale-backport` label.

One implementation serves every repository that backports with the same mechanics. A caller is a thin workflow with a schedule and its own values.

| Path | What it is |
|---|---|
| [`.github/workflows/stale-backport-tracker.yml`](../.github/workflows/stale-backport-tracker.yml) | The reusable workflow callers use |
| `collect`, `notify-github`, `format-slack`, `notify-slack`, `github-app-token` | Composite actions the workflow is built from |
| `scripts/` | The Bash behind the actions, shipped here so callers need no copy |

## Adding a repository

Create `.github/workflows/stale-backport-tracker.yml` in the repository:

```yaml
---
name: Stale Backport Tracker

on:
  schedule:
  - cron: '0 6-18 * * 1-5'   # hourly on weekdays; the first run of the day posts, the others update
  workflow_dispatch:
    inputs:
      dry_run:
        type: boolean
        default: true

permissions: {}

jobs:
  stale-backports:
    permissions:
      id-token: write  # Vault JWT login in the called workflow
    uses: camunda/infra-global-github-actions/.github/workflows/stale-backport-tracker.yml@<sha>  # stale-backport-tracker-X.Y.Z
    secrets:   # explicit, see below
      VAULT_ADDR: ${{ secrets.VAULT_ADDR }}
      VAULT_JWT_ROLE: ${{ secrets.VAULT_JWT_ROLE }}
      VAULT_JWT_PATH: ${{ secrets.VAULT_JWT_PATH }}
      VAULT_JWT_AUDIENCE: ${{ secrets.VAULT_JWT_AUDIENCE }}
    with:
      repositories: camunda/camunda-hub
      target_branch_prefix: self-managed/
      backport_authors: camunda-hub-helper   # camunda-hub's backport bot; the default authors are camunda/camunda's
      slack_channel_id: C0XXXXXXXXX   # the channel ID is the only value that is always new
      notify_slack: true
      notify_github: true
      dry_run: ${{ github.event_name == 'workflow_dispatch' && inputs.dry_run }}
```

The caller needs the `VAULT_ADDR`, `VAULT_JWT_ROLE`, `VAULT_JWT_PATH` and `VAULT_JWT_AUDIENCE` secrets, and `id-token: write`. Pass the secrets explicitly (`secrets:` with the four names) instead of `secrets: inherit`, which zizmor flags:

```yaml
    secrets:
      VAULT_ADDR: ${{ secrets.VAULT_ADDR }}
      VAULT_JWT_ROLE: ${{ secrets.VAULT_JWT_ROLE }}
      VAULT_JWT_PATH: ${{ secrets.VAULT_JWT_PATH }}
      VAULT_JWT_AUDIENCE: ${{ secrets.VAULT_JWT_AUDIENCE }}
```

### Before a repository's first run

A caller file is not enough on its own. These are set up outside this repository:

| Prerequisite | Provided by |
|---|---|
| The GitHub App (`MONOREPO_RELEASE_APP` by default) is installed on every repository in `repositories`, with pull request and issue write access | Organization admins |
| The caller repository's Vault role can read the GitHub App and Slack secrets under the configured paths | Engineering Operations |
| The Slack bot is a member of the channel and can read history, post, update and pin there | The channel owner |
| `backport_authors` lists the login that opens the repository's backport PRs, if it is not a default (`camunda-hub-helper` for camunda-hub) | The caller |
| The `stale-backport` label: created by the notifier when missing, so only the app's permission to create labels is needed | Automatic |

camunda/camunda keeps today's behavior, including the safeguards for manual runs: a manual run is a dry run that posts nothing and touches no PR unless the person turns that on and types a Slack channel ID. Only the schedule posts to `#top-monorepo-ci`. Its dispatch inputs and the values it passes:

```yaml
on:
  schedule:
  - cron: '0 6-18 * * 1-5'
  workflow_dispatch:
    inputs:
      target_branch:
        description: 'Filter to a specific stable branch (e.g. "stable/8.8"). Leave empty for all.'
        type: string
        default: ''
      dry_run:
        description: 'Run in dry-run mode (no GitHub comments or labels will be created)'
        type: boolean
        default: true
      notify_slack:
        description: 'Post results to Slack'
        type: boolean
        default: false
      notify_github:
        description: 'Add comments to stale backport PRs'
        type: boolean
        default: false
      stale_hours_threshold:
        description: 'Hours after which a backport PR is considered stale'
        type: string
        default: '24'
      slack_channel_id:
        description: 'Slack channel ID to post the report to. Required for manual runs.'
        type: string
        default: ''
      target_backport_pr:
        description: 'TEST ONLY: restrict GitHub notifications to a single backport PR number'
        type: string
        default: ''

jobs:
  stale-backports:
    # ...permissions, uses and secrets as above...
    with:
      repositories: camunda/camunda,camunda/zeebe-process-test
      slack_channel_id: ${{ inputs.slack_channel_id }}   # empty on a schedule
      slack_channel_id_vault_key: ${{ github.event_name == 'schedule' && 'SLACK_TOPMONOREPOCI_CHANNEL_ID' || '' }}
      notify_slack: ${{ github.event_name == 'schedule' || inputs.notify_slack }}
      notify_github: ${{ github.event_name == 'schedule' || inputs.notify_github }}
      dry_run: ${{ github.event_name == 'workflow_dispatch' && inputs.dry_run }}
      target_branch: ${{ inputs.target_branch }}
      stale_hours_threshold: ${{ inputs.stale_hours_threshold || '24' }}
      target_backport_pr: ${{ inputs.target_backport_pr }}
```

Use the same pattern in any other repository that has manual runs: the schedule turns the notifications on, a manual run turns them on only when asked.

## Inputs

| Input | Default | Description |
|---|---|---|
| `repositories` | required | Comma-separated `owner/repo` to scan. Same organization as the caller. |
| `slack_channel_id` | | Channel the report is posted to. Required with `notify_slack`, unless `slack_channel_id_vault_key` is set. |
| `slack_channel_id_vault_key` | | Key under `slack_vault_path` holding the channel ID, used when `slack_channel_id` is empty. |
| `stale_hours_threshold` | `24` | Hours after which an open backport PR is stale. |
| `report_title` | `Stale Backport PRs` | Title of the report. It is also how the existing message is found and updated, so keep it stable. |
| `notify_slack` | `true` | Post the report to Slack. |
| `notify_github` | `false` | Comment on and label the stale backport PRs. |
| `pin_report` | `true` | Pin the Slack report, and unpin the earlier reports with the same title. Set to `false` to only post and update it, for example for a test message in a channel that has its own pinned report. |
| `dry_run` | `false` | Collect and format only. No Slack message, comment, label or reviewer request. The Slack blocks go to the job summary. A dry run still reads the Slack channel (history and pins, read-only) and the job summary says whether a real run would update or post. If the Vault role cannot read the Slack secrets yet, the dry run still shows the report and says that Slack could not be read. |
| `target_branch_prefix` | `stable/` | Prefix of the branches backport PRs target, e.g. `self-managed/`. |
| `target_branch` | | Restrict the report to one exact branch. |
| `target_backport_pr` | | TEST ONLY: restrict GitHub notifications to one backport PR number. |
| `backport_authors` | `backport-action,monorepo-devops-automation[bot]` | Logins that open backport PRs. |
| `slack_cc` | engineering-operations subteam | Mention added to the "user map not available" warning. Empty for none. |
| `github_app_vault_path`, `github_app_id_vault_key`, `github_app_private_key_vault_key` | camunda monorepo app (`MONOREPO_RELEASE_APP_*`) | The GitHub App that reads and notifies the PRs. It must be installed on every repository in `repositories`. |
| `user_map_repository`, `user_map_vault_path`, `user_map_app_id_vault_key`, `user_map_app_private_key_vault_key` | `camunda/monorepo-ci-data`, `secret/data/products/camunda/ci/monorepo-devops-automation`, `MONOREPO_DEVOPS_AUTOMATION_APP_*` | Where the weekly `github-slack-user-map` artifact is downloaded from, and the GitHub App that can read it. Separate from `github_app_*`, so a repository can use its own app for the PRs. If this app cannot log in, the report still posts, with plain names instead of Slack mentions and a warning. |
| `slack_vault_path`, `slack_bot_token_vault_key` | `secret/data/products/camunda/ci/github-actions`, `SLACK_C8_MONOREPO_NOTIFICATIONS_BOT_TOKEN` | The Slack bot. It must be a member of the channel and able to pin there. |

## Notes

- The workflow calls this repository's actions with GitHub's self-repository syntax (`uses: $/stale-backport-tracker/collect`), which resolves to this repository at the commit the caller pinned, with no ref to maintain. So a caller always runs the workflow and its actions from the same commit. Needs runner 2.336.0 or later (GitHub-hosted runners have it). Pin the workflow itself by commit SHA: `@<sha>  # stale-backport-tracker-X.Y.Z`.
- A PR counts as a backport only if it is opened by one of `backport_authors`, targets a branch starting with `target_branch_prefix`, and has a `Backport of #N` line in its body. A backport author's other PRs, such as automated dependency bumps, are ignored.
- A comment is renewed after two days (deleted and recreated, so the mention notifies again). Between two renewals the PR is skipped, except that a missing `stale-backport` label is added again.
- **Releasing workflow changes.** release-please releases this package only for changes under `stale-backport-tracker/`. A change to `.github/workflows/stale-backport-tracker.yml` alone is not released, so callers do not get it. Include a change in this folder in the same commit (for an input change, the inputs table above). The `Workflow change is releasable` check on pull requests enforces it. The workflow has no pinned `uses:` of its own: the third-party actions (`hashicorp/vault-action`, `slackapi/slack-github-action`) are in the `notify-slack` action, so their Renovate bumps change this folder and are released.
- **Helper releases reach the callers.** The token comes from `generate-github-app-token-from-vault-secrets`, a separate package in this repository. The workflow does not call it with `$/`, which would tie it to the tracker's commit and leave a helper-only fix unreleased for tracker callers. It calls the `github-app-token` action in this folder instead, which pins a helper release as `@<sha> # generate-github-app-token-from-vault-secrets-X.Y.Z`. When the helper is released, Renovate bumps that pin, the change is in this folder, and release-please releases the tracker.
- **How the Slack report is found.** Every run looks for today's report (since 00:00 UTC) of the bot, reading up to 2000 messages of the channel, and updates it in place; if there is none it posts one. A message is the report when its first block is the one `format-slack` writes, with the same `report_title` and posted by the same bot (`auth.test`). So two trackers can share a channel with different titles, and a title that continues another one (`Stale Backport PRs` and `Stale Backport PRs Hub`) is not mixed up. Keep `report_title` stable: changing it posts a new report and leaves the old one pinned.
- **A real run fails when Slack cannot be read or does not accept the report** (missing scope, bot not in the channel, rate limit, channel archived), so `notify_slack_result` is `failure` and CI Health sees it. Without it the run would be green with no report, or would post a second report. A dry run only warns in the job summary.
- `observe-build-status`, which camunda/camunda ran inside its own copy, is not part of the shared workflow. A caller that wants it adds a job with `needs:` on the tracker job. The workflow exposes what that job needs, per job (`collect`, `notify_github`, `notify_slack`, `summary`): `<job>_job_id` (the check run ID, for `job_id`) and `<job>_result` (for `build_status`, `skipped` when the job did not run). Without `job_id`, `observe-build-status` records the result against the observer's own job.
