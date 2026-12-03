#!/usr/bin/env bash
# Runs Renovate's lookup with only the infra-tools preset (default: the published one) on the fixtures next to this script, with
# the versions of each tool served by a local server instead of https://camunda.github.io/infra-tools/, and asserts which
# selectors it tracks and which updates it proposes.
# Usage: test.sh [preset.json5]
set -euo pipefail

cd "$(dirname "$0")"
preset="$(realpath "${1:-../../renovate-infra-tools.json5}")"
work="$(mktemp -d)"
server_pid=""
trap '[[ -z "${server_pid}" ]] || kill "${server_pid}" 2>/dev/null || true; rm -rf "${work}"' EXIT

# The versions of each tool, in the shape of the Pages files: {"releases":[{"version":"…","releaseTimestamp":"…"}]}.
cat >"${work}/server.js" <<'JS'
const http = require('node:http');
const fs = require('node:fs');
const versions = {
  jq: ['1.6.0', '1.7.1', '1.8.0', '1.8.1', '1.8.2'],
  node: ['25.9.0', '25.10.0', '26.12.0', '26.13.0', '26.14.0', '26.15.0', '27.0.0'],
};
const server = http.createServer((req, res) => {
  const tool = req.url.replace(/^\//, '').replace(/\.json$/, '');
  if (!Object.hasOwn(versions, tool)) return res.writeHead(404).end();
  const releases = versions[tool].map((version) => ({ version, releaseTimestamp: '2026-01-01T00:00:00Z' }));
  res.writeHead(200, { 'content-type': 'application/json' }).end(JSON.stringify({ releases }));
});
server.listen(0, '127.0.0.1', () => fs.writeFileSync(process.argv[2], String(server.address().port)));
JS
node "${work}/server.js" "${work}/port" &
server_pid=$!
for _ in $(seq 50); do [[ -s "${work}/port" ]] && break; sleep 0.1; done
[[ -s "${work}/port" ]] || { echo "FAIL: the local server did not start" >&2; exit 1; }
registry="http://127.0.0.1:$(<"${work}/port")"

# The preset, with its datasource URL pointing to the local server. The loopback host is allowed for the requests.
grep -q 'https://camunda.github.io/infra-tools/' "${preset}" || { echo "FAIL: ${preset} does not read https://camunda.github.io/infra-tools/" >&2; exit 1; }
awk -v registry="${registry}" '
  { gsub("https://camunda.github.io/infra-tools/", registry "/") }
  $0 == "{" && !done { print; print "  hostRules: [{ matchHost: \"127.0.0.1\", allowInternal: true }],"; done = 1; next }
  { print }' "${preset}" >"${work}/config.json5"

report="${work}/report.json"
RENOVATE_CONFIG_FILE="${work}/config.json5" renovate \
  --platform=local \
  --dry-run=lookup \
  --onboarding=false \
  --require-config=ignored \
  --enabled-managers=custom.regex \
  --report-type=file \
  --report-path="${report}"

# file, dependency, versioning, current version, then the updates proposed (type and version; - for none).
actual="$(jq -r '.repositories.local.packageFiles.regex // [] | .[] | .packageFile as $file | .deps[]
  | [$file, .depName, .versioning, .currentValue, ((.updates // []) | map(.updateType + " " + .newVersion) | join(", ") | if . == "" then "-" else . end)] | @tsv' "${report}" | sort)"
expected="$(sort <<'EOF2'
.github/workflows/ci.yml	infra-tools/jq	loose	1.8.1	patch 1.8.2
.github/workflows/ci.yml	infra-tools/jq	loose	1.7.1	minor 1.8.2
.github/workflows/ci.yml	infra-tools/node	semver	26.13.0	minor 26.15.0, major 27.0.0
.github/workflows/ci.yml	infra-tools/node	semver	25.9.0	minor 25.10.0, major 27.0.0
.github/workflows/ci.yml	infra-tools/node	semver	26.12.0	minor 26.15.0, major 27.0.0
action.yml	infra-tools/jq	loose	1.8.2	-
action.yml	infra-tools/node	semver	26.14.0	minor 26.15.0, major 27.0.0
EOF2
)"

echo "Dependencies and updates (file, dependency, versioning, current version, updates):"
echo "${actual:-<none>}"
if [[ "${actual}" != "${expected}" ]]; then
  echo "FAIL: expected:" >&2
  echo "${expected}" >&2
  diff <(echo "${expected}") <(echo "${actual}") >&2 || true
  exit 1
fi
echo "PASS"
