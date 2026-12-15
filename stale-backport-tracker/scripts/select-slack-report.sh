#!/bin/bash
# Picks the tracker's own report out of a list of Slack messages.
# Reads a JSON array of Slack messages on stdin (`.messages` of conversations.history, or the `.message` of each
# pinned item of pins.list) and prints the `ts` of every report message, in the order given, one per line.
#
# Required env vars:
#   REPORT_TITLE - title of the report
# Optional env vars:
#   BOT_ID       - `bot_id` of the bot that posts the reports (from auth.test). Messages of other bots are ignored.
#                  When empty, any bot message that looks like a report counts.
#
# A message is a report when its FIRST block is the one format-slack-report.sh writes:
#   - "⏰ *<title>*..."                                        a report
#   - "✅ *No stale backport PRs*" (+ " · _<title>_" when the title is not the default)   a clean report
# Matching the first block only (and not any text of the message) keeps a PR title that happens to contain the
# report title from being taken for the report, and "<title>" from matching a longer title such as "<title> Hub".
# Keep this in step with format-slack-report.sh.

set -euo pipefail

jq -r --arg title "${REPORT_TITLE:-Stale Backport PRs}" --arg bot "${BOT_ID:-}" '
  def is_report($t):
    (.blocks[0].text.text // "") as $head |
    ($head | startswith("⏰ *" + $t + "*")) or
    (
      ($head | startswith("✅ *No stale backport PRs*")) and
      (if $t == "Stale Backport PRs"
       then ($head | contains(" · _") | not)
       else ($head | contains(" · _" + $t + "_"))
       end)
    );
  [ .[]
    | select(.bot_id != null and ($bot == "" or .bot_id == $bot))
    | select(is_report($title))
    | .ts ] | .[]
'
