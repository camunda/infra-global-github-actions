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
# The original PR's title goes into the comment: "@org/team" there would notify the team.
at_title=$(DRY_RUN=true bash "$scripts/notify-stale-backports.sh" <<< "$(jq '.[0].original_pr_title = "Fix @camunda/hub"' <<< "$hub")" 2>&1)
contains "an @ in the original PR's title does not mention anyone" "$at_title" "Fix @&#8203;camunda/hub"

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

# --- Slack markup in titles and names ------------------------------------------------
# PR titles and names are written by contributors. `<!channel>` would ping the channel, `<url|text>` is a link.
evil_title='Fix <!channel> & <https://evil.example|click>'
evil=$(groups 1 | jq --arg t "$evil_title" '.[0].original_pr_title = $t | .[0].original_pr_author_name = "Eve <!here>"')
evil_report=$(bash "$scripts/format-slack-report.sh" <<< "$evil")
check "a title cannot ping the channel" "$(grep -c '<!channel>' <<< "$evil_report" || true)" "0"
check "a name cannot ping the channel" "$(grep -c '<!here>' <<< "$evil_report" || true)" "0"
check "a title cannot make a link" "$(grep -c '<https://evil' <<< "$evil_report" || true)" "0"
contains "the title is escaped, & first" "$evil_report" 'Fix &lt;!channel&gt; &amp; &lt;https://evil.example|click&gt;'
contains "the name is escaped" "$evil_report" 'Eve &lt;!here&gt;'
# A title cut at 60 characters is escaped after the cut, so no escape sequence is cut in half.
cut_title="$(printf 'a%.0s' $(seq 1 56))<<<<<"
cut_report=$(bash "$scripts/format-slack-report.sh" <<< "$(groups 1 | jq --arg t "$cut_title" '.[0].original_pr_title = $t')")
contains "a long title is cut, then escaped" "$cut_report" 'aaaa&lt;...'

# --- Slack user map ----------------------------------------------------------------
# The author of groups is bob, "Bob Builder" is his real name.
bob=$(groups 1 | jq '.[0].original_pr_author_name = "Bob Builder"')
simple=$(SLACK_USER_MAP='{"bob":"U111"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "simple map: the author is mentioned" "$simple" '<@U111>'
rich=$(SLACK_USER_MAP='{"bob":{"slack_id":"U222","avatar_url":"https://example.com/a.png"}}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "rich map: the author is mentioned" "$rich" '<@U222>'
by_name=$(SLACK_USER_MAP='{"Bob Builder":"U333"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "a map keyed by real name still works" "$by_name" '<@U333>'
login_first=$(SLACK_USER_MAP='{"bob":"U111","Bob Builder":"U333"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "the login wins over the real name" "$login_first" '<@U111>'
printf '%s' '{"bob":"U555"}' > "$work/map-file.json"
file_wins=$(SLACK_USER_MAP_FILE="$work/map-file.json" SLACK_USER_MAP='{"bob":"U666"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "the map file takes precedence over the map" "$file_wins" '<@U555>'
unresolved=$(SLACK_USER_MAP='{"someone":"U9"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
contains "an author without a Slack ID is named, not mentioned" "$unresolved" '@Bob Builder'
contains "the users that could not be resolved are listed" "$unresolved" "Could not resolve GitHub → Slack for:  \`bob\`"
resolved=$(SLACK_USER_MAP='{"bob":"U111"}' bash "$scripts/format-slack-report.sh" <<< "$bob")
check "no warning when everyone is resolved" "$(grep -c 'Could not resolve' <<< "$resolved" || true)" "0"
fallback_only=$(SLACK_USER_MAP_FALLBACK=true bash "$scripts/format-slack-report.sh" <<< "$bob")
check "no list of unresolved users when the map is not available" "$(grep -c 'Could not resolve' <<< "$fallback_only" || true)" "0"
bot_origin=$(groups 1 | jq '.[0].original_pr_author = "app/dependabot" | .[0].original_pr_approver_names = [{username: "carol", name: "Carol"}]')
bot_report=$(SLACK_USER_MAP='{"carol":"U444"}' bash "$scripts/format-slack-report.sh" <<< "$bot_origin")
contains "a bot's PR shows the bot and its approver mentioned" "$bot_report" '🤖 app/dependabot, reviewed by <@U444>'

# --- which Slack message is the report ----------------------------------------------
# The workflow updates today's report in place and unpins the earlier ones, so it must find exactly its own.
# The messages are the real output of format-slack-report.sh.
msg() { jq -c --arg bot "$2" --arg ts "$3" '{bot_id: (if $bot == "" then null else $bot end), ts: $ts, blocks: .blocks}' <<< "$1"; }
pick() { REPORT_TITLE="$1" BOT_ID="${2:-}" bash "$scripts/select-slack-report.sh" | tr -d '\r' | paste -sd, -; }
prefix_title=$(REPORT_TITLE="Stale Backport PRs Hub" bash "$scripts/format-slack-report.sh" <<< "$hub")
other_text=$(jq -n '{blocks: [{type: "section", text: {type: "mrkdwn", text: "Why is the Stale Backport PRs report empty?"}}]}')
msgs=$({
  msg "$report" B1 9; msg "$report" B2 8; msg "$prefix_title" B1 7; msg "$report" "" 6
  msg "$clean" B1 5; msg "$custom" B1 4; msg "$clean_custom" B1 3; msg "$other_text" B1 2
} | jq -sc '.')
check "default title: its report and its clean report, from any bot" "$(pick 'Stale Backport PRs' <<< "$msgs")" "9,8,5"
check "default title, own bot only: another bot's report is ignored" "$(pick 'Stale Backport PRs' B1 <<< "$msgs")" "9,5"
check "a title that continues the default one is not the default report" "$(pick 'Stale Backport PRs Hub' <<< "$msgs")" "7"
check "custom title: its report and its clean report" "$(pick 'Stale Hub Backports' <<< "$msgs")" "4,3"
check "a message that only mentions the title is not the report" "$(pick 'Stale Backport PRs' <<< "$msgs" | grep -c '2' || true)" "0"
check "a user's message is never the report" "$(pick 'Stale Backport PRs' <<< "$msgs" | grep -c '6' || true)" "0"
check "no messages: nothing is found" "$(pick 'Stale Backport PRs' <<< '[]')" ""

# --- several repositories --------------------------------------------------------
# camunda/alpha has two backports (#301, #302) of its original PR #500. camunda/beta has one backport (#301)
# of ITS original PR #500. The numbers repeat across the repositories, so only the repository tells them apart.
multi=$(REPOSITORIES="camunda/alpha,camunda/beta" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
group_of() { jq -c --arg r "$1" '[.[] | select(.repository == $r)]' <<< "$multi"; }
check "several repositories: one group each, not merged by the equal original number" "$(jq 'length' <<< "$multi")" "2"
check "alpha: one group with both backports of #500" "$(group_of camunda/alpha | jq -r '[.[].backport_prs[].backport_pr_number] | sort | join(",")')" "301,302"
check "alpha: the group is its own original PR" "$(group_of camunda/alpha | jq -r '.[0].original_pr_title')" "Alpha original"
check "beta: one group with its single backport" "$(group_of camunda/beta | jq -r '[.[].backport_prs[].backport_pr_number] | join(",")')" "301"
check "beta: the group is its own original PR" "$(group_of camunda/beta | jq -r '.[0].original_pr_title')" "Beta original"
check "beta: its original PR author is not alpha's" "$(group_of camunda/beta | jq -r '.[0].original_pr_author')" "dave"
check "every backport carries its own repository" \
  "$(jq -r '[.[] | .repository as $r | .backport_prs[] | select(.repository != $r)] | length' <<< "$multi")" "0"
check "the backport with the repeated number #301 keeps its own url per repository" \
  "$(jq -r '[.[].backport_prs[] | select(.backport_pr_number == 301) | .backport_pr_url] | sort | join(",")' <<< "$multi")" \
  "https://github.com/camunda/alpha/pull/301,https://github.com/camunda/beta/pull/301"

# A repository without stale PRs is still listed in the report, so it is clear it was scanned.
only_alpha=$(REPOSITORIES="camunda/alpha,camunda/gamma" bash "$scripts/collect-stale-backports.sh" 2>/dev/null)
check "a repository without backports adds no group" "$(jq -r '[.[].repository] | unique | join(",")' <<< "$only_alpha")" "camunda/alpha"

# Notifications are written to the repository of each group.
: > "$log"
multi_out=$(STUB_LOG="$log" bash "$scripts/notify-stale-backports.sh" <<< "$multi" 2>&1)
contains "notify: both repositories are visited" "$multi_out" "Repository: camunda/alpha"
contains "notify: both repositories are visited (beta)" "$multi_out" "Repository: camunda/beta"
contains "notify: all three backports are notified" "$multi_out" "3 new, 0 re-notified, 0 skipped (recently notified), 0 failed"
check "notify: #301 is commented on in alpha and in beta" "$(calls '^pr comment 301 ')" "2"
check "notify: #302 is commented on once" "$(calls '^pr comment 302 ')" "1"
check "notify: the label is created once per repository" "$(calls '^label create stale-backport --repo camunda/alpha')$(calls '^label create stale-backport --repo camunda/beta')" "11"
check "notify: alpha #301 is labelled in alpha" "$(calls '^pr edit 301 --add-label stale-backport --repo camunda/alpha$')" "1"
check "notify: beta #301 is labelled in beta" "$(calls '^pr edit 301 --add-label stale-backport --repo camunda/beta$')" "1"
check "notify: alpha #302 is labelled in alpha" "$(calls '^pr edit 302 --add-label stale-backport --repo camunda/alpha$')" "1"
check "notify: #302 is never touched in beta" "$(calls '^pr edit 302 .*camunda/beta')" "0"
check "notify: earlier comments are read in the repository of the PR" \
  "$(calls 'repos/camunda/alpha/issues/301/comments')$(calls 'repos/camunda/beta/issues/301/comments')$(calls 'repos/camunda/beta/issues/302/comments')" "110"

# The report has a section per repository, each with its own groups.
multi_report=$(REPOSITORIES="camunda/alpha,camunda/beta" bash "$scripts/format-slack-report.sh" <<< "$multi")
contains "report: the summary counts 3 PRs, 2 original PRs and 2 repositories" "$multi_report" "Found *3* stale backport PR(s) across *2* original PR(s) in *2* repo(s)"
block_at() { jq -r --arg t "$1" '[.blocks | to_entries[] | select((.value.text.text // "") | contains($t)) | .key] | first // -1' <<< "$multi_report"; }
alpha_head=$(block_at "📦 *camunda/alpha*")
alpha_group=$(block_at "Alpha original")
beta_head=$(block_at "📦 *camunda/beta*")
beta_group=$(block_at "Beta original")
check "report: both repository sections and both groups exist" "$([[ $alpha_head -ge 0 && $alpha_group -ge 0 && $beta_head -ge 0 && $beta_group -ge 0 ]] && echo yes)" "yes"
check "report: each group sits under its own repository header" \
  "$([[ $alpha_head -lt $alpha_group && $alpha_group -lt $beta_head && $beta_head -lt $beta_group ]] && echo yes)" "yes"
contains "report: alpha's group links to alpha's backports" "$(jq -r --argjson i "$alpha_group" '.blocks[$i].text.text' <<< "$multi_report")" "camunda/alpha/pull/302"
if [[ "$(jq -r --argjson i "$alpha_group" '.blocks[$i].text.text' <<< "$multi_report")" == *"camunda/beta"* ]]; then
  echo "FAIL - report: alpha's group mentions beta"
  failures=$((failures + 1))
else
  echo "ok   - report: alpha's group does not mention beta"
fi

# A repository that was scanned but has no stale PRs keeps its (clean) section.
clean_repo=$(REPOSITORIES="camunda/alpha,camunda/gamma" bash "$scripts/format-slack-report.sh" <<< "$only_alpha")
contains "report: a clean repository is still listed" "$clean_repo" "📦 *camunda/gamma*"

if [[ "$failures" -gt 0 ]]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
