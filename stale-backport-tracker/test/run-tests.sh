#!/bin/bash
# Offline tests of the stale-backport-tracker scripts, against a stubbed GitHub CLI.
# Run from anywhere: bash stale-backport-tracker/test/run-tests.sh
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
scripts="$here/../scripts"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

export FIXTURE_DIR="$work/fixtures"
export PATH="$here/bin:$PATH"
export GH_TOKEN=unused
export REPOSITORIES="camunda/test"
bash "$here/make-fixtures.sh" "$FIXTURE_DIR"

failures=0
check() { # check <description> <actual> <expected>
  if [[ "$2" == "$3" ]]; then
    echo "ok   - $1"
  else
    echo "FAIL - $1: expected '$3', got '$2'"
    failures=$((failures + 1))
  fi
}
contains() { # contains <description> <haystack> <needle>
  if [[ "$2" == *"$3"* ]]; then
    echo "ok   - $1"
  else
    echo "FAIL - $1: '$3' not found in: $2"
    failures=$((failures + 1))
  fi
}
branches() { jq -r '[.[].backport_prs[].target_branch] | sort | join(",")'; }

# --- collect ---------------------------------------------------------------
default=$(bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "default prefix keeps stable/* only" "$(branches <<< "$default")" "stable/8.8"

hub=$(TARGET_BRANCH_PREFIX="self-managed/" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "self-managed/ prefix drops stable/* and recent PRs" "$(branches <<< "$hub")" "self-managed/1.0"

short=$(TARGET_BRANCH_PREFIX="self-managed/" STALE_HOURS_THRESHOLD=1 bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "threshold of 1h includes the 1h old PR" "$(branches <<< "$short")" "self-managed/1.0,self-managed/1.1"

exact=$(TARGET_BRANCH="self-managed/1.0" TARGET_BRANCH_PREFIX="stable/" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "TARGET_BRANCH overrides the prefix" "$(branches <<< "$exact")" "self-managed/1.0"

none=$(BACKPORT_AUTHORS="someone-else" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "unknown author finds nothing" "$none" "[]"

check "a PR by the backport author without 'Backport of #N' is not collected" \
  "$(jq -r '[.[].backport_prs[].backport_pr_number] | map(select(. == 106)) | length' <<< "$short")" "0"

hub_author=$(TARGET_BRANCH_PREFIX="self-managed/" BACKPORT_AUTHORS="camunda-hub-helper" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "camunda-hub's backport author is found with backport_authors" "$(branches <<< "$hub_author")" "self-managed/1.2"
hub_default=$(TARGET_BRANCH_PREFIX="self-managed/" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "camunda-hub's backport author is not a default" "$(branches <<< "$hub_default")" "self-managed/1.0"

check "repository is set on each group" "$(jq -r '.[0].repository' <<< "$hub")" "camunda/test"
check "original PR is resolved" "$(jq -r '.[0].original_pr_title' <<< "$hub")" "Original fix"

# --- format ----------------------------------------------------------------
report=$(bash "$scripts/format-slack-report.sh" <<< "$hub")
check "report is a blocks array" "$(jq -r '.blocks | type' <<< "$report")" "array"
contains "default title" "$report" "*Stale Backport PRs*"

custom=$(REPORT_TITLE="Stale Hub Backports" bash "$scripts/format-slack-report.sh" <<< "$hub")
contains "custom title" "$custom" "*Stale Hub Backports*"

fallback=$(SLACK_USER_MAP_FALLBACK=true SLACK_CC="<!subteam^S1|@team>" bash "$scripts/format-slack-report.sh" <<< "$hub")
contains "fallback warning mentions the cc" "$fallback" "cc <!subteam^S1|@team>_"
nocc=$(SLACK_USER_MAP_FALLBACK=true bash "$scripts/format-slack-report.sh" <<< "$hub")
contains "fallback warning without cc" "$nocc" "instead of Slack mentions._"

clean=$(bash "$scripts/format-slack-report.sh" <<< '[]')
contains "clean report, default title" "$clean" "No stale backport PRs"
clean_custom=$(REPORT_TITLE="Stale Hub Backports" bash "$scripts/format-slack-report.sh" <<< '[]')
contains "clean report keeps a custom title findable" "$clean_custom" "Stale Hub Backports"

# Slack rejects a message with more than 50 blocks. A cut report is the content (at most 46 blocks), the
# truncation notice and the 3 footer blocks, so it must never exceed 50. A limit of 47 would give 51.
# groups <n>: n original PRs of camunda/test, each with one stale backport PR.
groups() {
  jq -n --argjson n "$1" '[range(0; $n) | {
    original_pr_number: (1000 + .), repository: "camunda/test", original_pr_title: "Original \(.)",
    original_pr_url: "https://github.com/camunda/test/pull/\(1000 + .)", original_pr_author: "bob",
    original_pr_assignees: [], original_pr_approvers: [], original_pr_author_name: null, original_pr_approver_names: [],
    backport_prs: [{backport_pr_number: (2000 + .), backport_pr_url: "https://github.com/camunda/test/pull/\(2000 + .)",
      backport_pr_title: "Backport \(.)", target_branch: "stable/8.8", is_draft: false, has_conflict: false,
      age_hours: 72, age_days: 3, assignees: ["alice"], assignee_names: [{username: "alice", name: null}],
      repository: "camunda/test"}]}]'
}
footer_text() { jq -r '.blocks[-1].elements[0].text'; }

# 20 groups fit: nothing is cut.
fits=$(bash "$scripts/format-slack-report.sh" <<< "$(groups 20)")
check "a report that fits has no truncation notice" "$(grep -c 'Report truncated' <<< "$fits")" "0"
check "a report that fits is below 50 blocks" "$([[ "$(jq '.blocks | length' <<< "$fits")" -le 50 ]] && echo yes)" "yes"

# 21 groups: with group dividers the content is 47 blocks, one above the limit. 60 groups: no dividers.
for n in 21 60; do
  cut=$(bash "$scripts/format-slack-report.sh" <<< "$(groups "$n")")
  check "$n groups: exactly 50 blocks, the Slack maximum" "$(jq '.blocks | length' <<< "$cut")" "50"
  check "$n groups: the truncation notice is present once" "$(grep -c 'Report truncated' <<< "$cut")" "1"
  contains "$n groups: the footer is kept" "$(footer_text <<< "$cut")" "Stale backport tracker"
  check "$n groups: the notice follows the 46 kept content blocks" "$(jq -r '.blocks[46].text.text | contains("Report truncated")' <<< "$cut")" "true"
done

# --- notify (dry run: no GitHub writes, and the stub cannot write anyway) ---
notify=$(DRY_RUN=true bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
contains "dry run would comment on the backport PR" "$notify" "Would comment on PR #102"
contains "dry run mentions the assignee" "$notify" "@alice"

# --- notify (real writes against the stub) -----------------------------------
set +e
ok_out=$(bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
ok_rc=$?
comment_out=$(STUB_FAIL=comment bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
comment_rc=$?
label_out=$(STUB_FAIL=edit bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
label_rc=$?
set -e
check "successful writes exit 0" "$ok_rc" "0"
contains "successful writes are counted" "$ok_out" "1 new, 0 re-notified, 0 skipped (recently notified), 0 failed"
check "a failed comment fails the run" "$comment_rc" "1"
contains "a failed comment is counted as failed" "$comment_out" "0 new, 0 re-notified, 0 skipped (recently notified), 1 failed"
check "a failed label fails the run" "$label_rc" "1"
contains "a failed label is reported" "$label_out" "Failed to add the stale-backport label"

# --- notify (earlier comments cannot be read) ----------------------------------
# Without the duplicate check nothing may be written, and the run must fail.
set +e
orig_ok_out=$(NOTIFY_ORIGINAL=true bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
orig_ok_rc=$?
list_out=$(STUB_FAIL=list NOTIFY_ORIGINAL=true bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
list_rc=$?
set -e
check "with NOTIFY_ORIGINAL the original PR is commented on" "$orig_ok_rc" "0"
contains "the original PR comment is posted when the check works" "$orig_ok_out" "Commenting on original PR"
check "unreadable comments fail the run" "$list_rc" "1"
contains "unreadable comments on the backport PR are reported" "$list_out" "PR #102: could not read its comments"
contains "unreadable comments on the original PR are reported" "$list_out" "Original PR #1102: could not read its comments"
contains "both unreadable comment lists are counted as failed" "$list_out" "0 new, 0 re-notified, 0 skipped (recently notified), 2 failed"
if [[ "$list_out" == *"Commenting on"* || "$list_out" == *"Comment added"* || "$list_out" == *"Deleting"* ]]; then
  echo "FAIL - nothing is written when comments cannot be read"
  failures=$((failures + 1))
else
  echo "ok   - nothing is written when comments cannot be read"
fi

# --- notify (reminder posted recently: the cooldown must not block the label) --
# A comment followed by a failed label write leaves the PR unlabelled; the next run repairs the label
# without posting another comment.
bp=$(jq -r '.[0].backport_prs[0].backport_pr_number' <<< "$hub")
hub_labelled=$(jq '.[0].backport_prs[0].labels = ["stale-backport"]' <<< "$hub")
log="$work/gh-calls.log"
calls() { grep -c "$1" "$log" || true; }

: > "$log"
set +e
repair_out=$(STUB_COMMENT=recent STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
repair_rc=$?
set -e
check "recent reminder, no label: the run succeeds" "$repair_rc" "0"
contains "recent reminder, no label: the label is added" "$repair_out" "Added the missing stale-backport label"
check "recent reminder, no label: the label write is made" "$(calls "^pr edit $bp --add-label stale-backport")" "1"
check "recent reminder, no label: no new comment" "$(calls '^pr comment')" "0"
contains "recent reminder, no label: still counted as skipped" "$repair_out" "0 new, 0 re-notified, 1 skipped (recently notified), 0 failed"

: > "$log"
STUB_COMMENT=recent STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$hub_labelled" > /dev/null 2>&1
check "recent reminder, labelled: no label write" "$(calls '^pr edit')" "0"
check "recent reminder, labelled: no new comment" "$(calls '^pr comment')" "0"

: > "$log"
dry_repair_out=$(DRY_RUN=true STUB_COMMENT=recent STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
contains "recent reminder, dry run: the label would be added" "$dry_repair_out" "Would add the missing stale-backport label"
check "recent reminder, dry run: no label write" "$(calls '^pr edit')" "0"

set +e
repair_fail_out=$(STUB_COMMENT=recent STUB_FAIL=edit bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
repair_fail_rc=$?
set -e
check "recent reminder, label write fails: the run fails" "$repair_fail_rc" "1"
contains "recent reminder, label write fails: counted as failed" "$repair_fail_out" "0 new, 0 re-notified, 1 skipped (recently notified), 1 failed"

# --- notify (old reminder: it is deleted and recreated, and a failed delete must not duplicate it) ---
: > "$log"
set +e
renew_out=$(STUB_COMMENT=old STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
renew_rc=$?
set -e
check "old reminder: the run succeeds" "$renew_rc" "0"
check "old reminder: the old comment is deleted" "$(calls '^api -X DELETE repos/.*/issues/comments/9')" "1"
check "old reminder: a new comment is posted" "$(calls '^pr comment')" "1"
contains "old reminder: counted as re-notified" "$renew_out" "1 new, 1 re-notified, 0 skipped (recently notified), 0 failed"

: > "$log"
set +e
delete_fail_out=$(STUB_COMMENT=old STUB_FAIL=delete STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$hub" 2>&1)
delete_fail_rc=$?
set -e
check "old reminder, delete fails: the run fails" "$delete_fail_rc" "1"
contains "old reminder, delete fails: the failure is reported" "$delete_fail_out" "Failed to delete the previous reminder on PR #${bp}"
check "old reminder, delete fails: the delete was attempted" "$(calls '^api -X DELETE')" "1"
check "old reminder, delete fails: no duplicate comment is posted" "$(calls '^pr comment')" "0"
contains "old reminder, delete fails: counted as failed" "$delete_fail_out" "0 new, 0 re-notified, 0 skipped (recently notified), 1 failed"

if [[ "$failures" -gt 0 ]]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
