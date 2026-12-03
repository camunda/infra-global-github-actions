#!/usr/bin/env bash
# The action (action.yml): installs the selected tools from the signed index into the tool cache, and puts plain tools on PATH.
# Inputs come from the environment: TOOLS (plain tool selectors), TOOL_CACHE_TOOLS (tool-cache tool selectors), MODE
# (`extract` or `validate`), TOKEN (registry token), INDEX (<registry>/<repository>:<tag> or <registry>/<repository>@<digest>;
# empty: ghcr.io/camunda/infra-tools:latest) and SUMMARY (`true`: table of the selected tools in the job summary).
# Requires bash 5, curl, jq, tar, sha256sum and openssl on Linux; yq for MODE=validate.
set -euo pipefail

# Other runners run the action with the bash they have (3.2 on macOS): nothing before this check may need bash 5.
if [[ "${RUNNER_OS:-}" != Linux ]]; then
  echo "::notice::infra-tools: ${RUNNER_OS:-this OS} runners are not supported, nothing installed"
  echo "versions={}" >>"${GITHUB_OUTPUT}"
  exit 0
fi

# The keyring (keys/<keyId>.pem) and the lowest release accepted (min-release) are this action's own files, pinned with it:
# never read from an input, the environment or the network (PLAN.md D14, P8).
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
keys="${here}/keys"
annotation=io.camunda.infra-tools
media_index=application/vnd.oci.image.index.v1+json
media_manifest=application/vnd.oci.image.manifest.v1+json
media_envelope=application/vnd.camunda.infra-tools.envelope.v1+json
statement_type=infra-tools-index/v1
# Strings from the index reach URLs, paths, rm -rf, tar and GITHUB_PATH: only these pass (A10). Folders are cache folders, arch
# folders, folder versions and each add-to-path segment.
tool_pattern='^[a-z0-9][a-z0-9-]*$'
folder_pattern='^[A-Za-z0-9][A-Za-z0-9._-]*$'
version_pattern='^[0-9A-Za-z][0-9A-Za-z.+_-]*$'
digest_pattern='^sha256:[0-9a-f]{64}$'
release_pattern='^[0-9]{1,9}\.[0-9]{1,9}\.[0-9]{1,9}$'
now_ms() { echo $((${EPOCHREALTIME//[.,]/} / 1000)); }
seconds() { printf '%d.%d' $(($1 / 1000)) $(($1 % 1000 / 100)); }
begin="$(now_ms)"
mb() { awk -v b="$1" 'BEGIN { printf "%.1f", b / 1048576 }'; }

# Per selector: its resolved version, and whether its install figures are written.
declare -A version figured
selectors=()
index_digest="" release="" signer="" layers="" got_layers="" in_group=""

group() {
  echo "::group::infra-tools: $1"
  in_group=1
}

end_group() {
  [[ -z "${in_group}" ]] || echo "::endgroup::"
  in_group=""
}

# Fails the step; selected tools without install figures yet get a failed line.
fail() {
  local selector
  end_group
  for selector in "${selectors[@]}"; do [[ -n "${figured[${selector}]:-}" ]] || write_figure "${selector}" failed; done
  echo "::error::infra-tools: $1"
  exit 1
}

# Linux platforms of the index; mode: validate checks selectors on each.
platforms=(amd64 arm64)
case "${RUNNER_ARCH:-}" in
X64) arch=amd64 ;;
ARM64) arch=arm64 ;;
*) fail "unsupported runner architecture ${RUNNER_ARCH:-}" ;;
esac
tool_cache="${RUNNER_TOOL_CACHE:?}"
tmp="${RUNNER_TEMP:?}"

# Every command the action needs, checked before anything else: container jobs may lack some (A15).
absent=()
for command in curl jq tar sha256sum openssl; do command -v "${command}" >/dev/null || absent+=("${command}"); done
((${#absent[@]} == 0)) || fail "missing commands: ${absent[*]}; install them in the job's image or before this step"

[[ "${MODE:-extract}" =~ ^(extract|validate)$ ]] || fail "unknown mode '${MODE}': use extract or validate"
min_release="$(head -n 1 "${here}/min-release" 2>/dev/null || true)"
[[ "${min_release}" =~ ${release_pattern} ]] || fail "invalid ${here}/min-release '${min_release}': X.Y.Z expected"

# The index: a tag, resolved once, or a digest. INFRA_TOOLS_MIRROR, from the runner environment, replaces ghcr.io (ADR 0007).
INDEX="${INDEX:-ghcr.io/camunda/infra-tools:latest}"
if [[ "${INDEX}" =~ ^([^/@]+/[a-z0-9][a-z0-9._/-]*)@(sha256:[0-9a-f]{64})$ ]]; then
  source_repo="${BASH_REMATCH[1]}" reference="${BASH_REMATCH[2]}"
elif [[ "${INDEX}" =~ ^([^/@]+/[a-z0-9][a-z0-9._/-]*):([A-Za-z0-9_][A-Za-z0-9._-]{0,127})$ ]]; then
  source_repo="${BASH_REMATCH[1]}" reference="${BASH_REMATCH[2]}"
else
  fail "invalid index '${INDEX}': use <registry>/<repository>:<tag> or <registry>/<repository>@sha256:<hex>"
fi
# A release's index, X.Y.Z-tools, must be signed as that release.
requested_release=""
if [[ "${reference}" =~ ^([0-9]+\.[0-9]+\.[0-9]+)-tools$ ]]; then requested_release="${BASH_REMATCH[1]}"; fi
mirror_repo=""
if [[ -n "${INFRA_TOOLS_MIRROR:-}" && "${source_repo}" == ghcr.io/* ]]; then
  mirror_repo="${INFRA_TOOLS_MIRROR%/}/${source_repo#ghcr.io/}"
fi

work="$(mktemp -d "${tmp}/infra-tools.XXXXXX")"
trap 'rm -rf "${work}"' EXIT

# Install figures (ADR 0010): one JSON line per selected tool, appended as soon as its outcome is known (present, installed, or
# failed when the step fails first), with the index digest and release it was resolved to. Writing them never fails the step.
figures_file="${tmp}/ci-analytics/tool-installs.jsonl"
write_figure() {
  figured["$1"]=1
  [[ -n "${figures_file}" ]] || return 0
  if ! {
    mkdir -p "${figures_file%/*}" &&
      jq -nc --arg selector "$1" --arg version "${version[$1]:-}" --arg outcome "$2" --argjson fields "${3:-"{}"}" \
        --arg index "${release:+${index_digest}}" --arg release "${release}" --arg platform "linux/${arch}" \
        '{tool: ($selector | sub("@.*"; "")), $selector, $version, $outcome} + $fields + {$index, $release, $platform}
          | with_entries(select(.value != ""))' >>"${figures_file}"
  } 2>/dev/null; then
    echo "::warning::infra-tools: cannot write the install figures to ${figures_file}"
    figures_file=""
  fi
}

# Highest version among the arguments that matches a selector's version prefix: equal, or followed by `.`, `+` or `-`
# (`+` is written `-` in tool cache folders). Ordered by every number, build metadata included.
highest() {
  local want="${1//+/-}"
  shift
  jq -rn --arg want "${want}" '[$ARGS.positional[] | select($want == "" or . == $want or (gsub("\\+"; "-")
    | . == $want or startswith($want + ".") or startswith($want + "-")))]
    | sort_by([scan("[0-9]+") | tonumber]) | last // empty' --args "$@"
}

# Why a tool's selector cannot be listed under an input (tools or tool-cache), or nothing when it can. The index says which
# input (ADR 0006): with add-to-path, a plain tool; without, a tool-cache tool.
selector_error() {
  local input="$1" tool="$2" add_path="$3"
  if [[ -n "${add_path}" && "${input}" != tools ]]; then
    echo "${tool} is a plain tool: list it under tools, not ${input}"
  elif [[ -z "${add_path}" && "${input}" != tool-cache ]]; then
    echo "${tool} is a tool-cache tool: list it under tool-cache, not ${input}, and keep its setup-* step"
  fi
}

# The registry in use: repo (<registry>/<name>), its API and Authorization header; why holds its last failure.
repo="" registry="" api="" auth=() why=""

# An ECR authorization token (base64 of AWS:<password>) for the region's registries, from the runner's IRSA role: STS takes the
# web identity token unsigned, and its temporary credentials sign GetAuthorizationToken (SigV4).
ecr_token() {
  local region="$1" scheme="${INFRA_TOOLS_REGISTRY_SCHEME:-https}" credentials key_id secret session
  [[ -n "${AWS_ROLE_ARN:-}" && -r "${AWS_WEB_IDENTITY_TOKEN_FILE:-}" ]] || return 1
  credentials="$(curl -fsS --retry 3 --connect-timeout 10 -m 30 -H "Accept: application/json" "${scheme}://sts.${region}.amazonaws.com/" \
    --data-urlencode Action=AssumeRoleWithWebIdentity --data-urlencode Version=2011-06-15 \
    --data-urlencode "RoleArn=${AWS_ROLE_ARN}" --data-urlencode RoleSessionName=infra-tools \
    --data-urlencode "WebIdentityToken@${AWS_WEB_IDENTITY_TOKEN_FILE}" \
    | jq -er .AssumeRoleWithWebIdentityResponse.AssumeRoleWithWebIdentityResult.Credentials)" || return 1
  key_id="$(jq -er .AccessKeyId <<<"${credentials}")" || return 1
  secret="$(jq -er .SecretAccessKey <<<"${credentials}")" || return 1
  session="$(jq -er .SessionToken <<<"${credentials}")" || return 1
  curl -fsS --retry 3 --connect-timeout 10 -m 30 --aws-sigv4 "aws:amz:${region}:ecr" --user "${key_id}:${secret}" \
    -H "x-amz-security-token: ${session}" -H "X-Amz-Target: AmazonEC2ContainerRegistry_V20150921.GetAuthorizationToken" \
    -H "Content-Type: application/x-amz-json-1.1" -d '{}' "${scheme}://api.ecr.${region}.amazonaws.com/" \
    | jq -er '.authorizationData[0].authorizationToken'
}

# Logs in to a repository's registry and uses it from then on; on failure sets why and returns 1.
login() {
  local name="${1#*/}" scheme="${INFRA_TOOLS_REGISTRY_SCHEME:-https}" challenge realm service bearer basic started
  repo="$1" registry="${1%%/*}"
  # INFRA_TOOLS_REGISTRY_SCHEME is for tests only (scripts/test/action.test.mjs and ci.yml serve fake registries, and fake AWS
  # APIs, over http).
  api="${scheme}://${registry}/v2/${name}"
  auth=()
  started="$(now_ms)"
  if [[ "${registry}" == *.pkg.dev ]]; then
    # Artifact Registry takes the pod's Workload Identity token directly, skipping its slow token endpoint.
    bearer="$(curl -fsS -m 5 --retry 2 -H "Metadata-Flavor: Google" \
      http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token | jq -er .access_token)" \
      || { why="no Workload Identity token for ${registry}"; return 1; }
    auth=(-H "Authorization: Bearer ${bearer}")
  elif [[ "${registry}" =~ ^[0-9]+\.dkr\.ecr\.([a-z0-9-]+)\.amazonaws\.com$ ]]; then
    # ECR takes Basic auth on every request, with a token of the pod's IRSA role. Its blobs redirect to S3, where curl does not
    # send the header.
    basic="$(ecr_token "${BASH_REMATCH[1]}")" || { why="no ECR token for ${registry}"; return 1; }
    auth=(-H "Authorization: Basic ${basic}")
  else
    challenge="$(curl -sS --retry 3 --connect-timeout 10 -m 30 -o /dev/null -D - "${scheme}://${registry}/v2/" \
      | tr -d '\r' | sed -nE 's/^[Ww][Ww][Ww]-[Aa]uthenticate: *//p')" || { why="cannot reach ${registry}"; return 1; }
    if [[ "${challenge}" == Bearer* ]]; then
      realm="$(sed -nE 's/.*realm="([^"]+)".*/\1/p' <<<"${challenge}")"
      service="$(sed -nE 's/.*service="([^"]+)".*/\1/p' <<<"${challenge}")"
      bearer="$(curl -fsSL --retry 3 --connect-timeout 10 -m 30 ${TOKEN:+-u "token:${TOKEN}"} "${realm}?service=${service}&scope=repository:${name}:pull" \
        | jq -r '.token // .access_token // empty')" || { why="login to ${registry} failed"; return 1; }
      auth=(-H "Authorization: Bearer ${bearer}")
    fi
  fi
  echo "login ${registry}: $(($(now_ms) - started)) ms"
}

# Aborts stalled reads (below 1 KB/s for 30 s), with no total limit for large layers.
get() { curl -fsSL --retry 3 --retry-all-errors --retry-delay 1 --connect-timeout 10 --speed-limit 1024 --speed-time 30 "${auth[@]}" "$@"; }

# Reads the index from the registry in use, by tag or digest, and hashes its bytes: the digest D every later read is by (D11).
# Once bytes are read, index_digest holds their digest, even when they then fail a check. On failure sets why and returns 1.
read_index() {
  local reference="$1" file="${work}/index.json" shown="${repo}:$1" status digest
  [[ "${reference}" != sha256:* ]] || shown="${repo}@${reference}"
  # A missing index (not copied yet) is no transient error: no retries.
  status="$(curl -sSL --retry 3 --connect-timeout 10 -m 60 --max-filesize 16777216 -o "${file}" -w '%{http_code}' "${auth[@]}" \
    -H "Accept: ${media_index}" "${api}/manifests/${reference}")" || { why="cannot read the index ${shown}"; return 1; }
  [[ "${status}" != 404 ]] || { why="no index ${shown}"; return 1; }
  [[ "${status}" == 200 ]] || { why="cannot read the index ${shown} (HTTP ${status})"; return 1; }
  digest="sha256:$(sha256sum "${file}" | cut -d' ' -f1)"
  [[ "${reference}" != sha256:* || "${digest}" == "${reference}" ]] || { why="the index ${shown} does not match its digest"; return 1; }
  index_digest="${digest}"
  jq -e --arg type "${media_index}" '.mediaType == $type and (.manifests | type == "array")' "${file}" >/dev/null 2>&1 \
    || { why="${repo}@${digest} is not an image index"; return 1; }
}

# Reads a manifest or blob by digest (kind: manifests or blobs) from the registry in use into a file and checks its sha256, with
# retries; on failure sets why and returns 1. Every read after the index lookup goes through it, through read_digest.
fetch() {
  local kind="$1" digest="$2" file="$3" what="$4" attempt
  echo "::debug::infra-tools: ${what} ${digest} from ${registry}"
  for attempt in 1 2 3; do
    # This loop retries, digest mismatches included.
    if get --retry 0 -H "Accept: ${media_manifest}, ${media_index}" -o "${file}" "${api}/${kind}/${digest}" \
      && [[ "sha256:$(sha256sum "${file}" | cut -d' ' -f1)" == "${digest}" ]]; then
      return 0
    fi
    echo "::warning::infra-tools: ${what} download failed or does not match its digest (attempt ${attempt})"
    ((attempt < 3)) || break
    sleep "${attempt}"
  done
  why="${what}: could not download ${digest}"
  return 1
}

# Stops using the mirror for the rest of the step.
mirror_failed() {
  end_group
  echo "::warning::infra-tools: mirror ${mirror_repo} failed (${why}), using ${source_repo}"
  mirror_repo=""
}

# fetch from the registry in use; when that is the mirror and it fails, from the source registry, which must hold the index by
# its digest; fails the step when the source fails too.
read_digest() {
  fetch "$@" && return 0
  [[ -n "${mirror_repo}" ]] || fail "${why}"
  mirror_failed
  { login "${source_repo}" && read_index "${index_digest}"; } || fail "${why}"
  fetch "$@" || fail "${why}"
}

# Whether release $1 is below release $2, comparing each number.
below() {
  local IFS=. i
  local -a a b
  read -r -a a <<<"$1"
  read -r -a b <<<"$2"
  for i in 0 1 2; do
    ((10#${a[i]} == 10#${b[i]})) || return $((10#${a[i]} > 10#${b[i]}))
  done
  return 1
}

# Checks the signature artifact of the index (D13, D14) on the registry in use: an envelope whose statement verifies with a key
# of this action's keyring and says it is about this index, a release not below min-release and, for X.Y.Z-tools, release X.Y.Z.
# Sets release and signer; on failure sets why and returns 1.
verify_signature() {
  local tag="${index_digest/:/-}.sig" artifact="${work}/signature.json" envelope="${work}/envelope.json"
  local statement="${work}/statement.json" signature="${work}/signature.der" status digest key_id encoded s_type="" s_index="" s_release=""
  status="$(curl -sSL --retry 3 --connect-timeout 10 -m 60 --max-filesize 1048576 -o "${artifact}" -w '%{http_code}' "${auth[@]}" \
    -H "Accept: ${media_manifest}" "${api}/manifests/${tag}")" || { why="cannot read the signature ${repo}:${tag}"; return 1; }
  [[ "${status}" != 404 ]] || { why="no signature ${repo}:${tag}"; return 1; }
  [[ "${status}" == 200 ]] || { why="cannot read the signature ${repo}:${tag} (HTTP ${status})"; return 1; }
  # Read by tag: the artifact only points to the envelope, whose signatures are the check.
  digest="$(jq -r --arg type "${media_envelope}" 'if (.layers | length) == 1 and .layers[0].mediaType == $type then .layers[0].digest else "" end' \
    "${artifact}" 2>/dev/null || true)"
  [[ "${digest}" =~ ${digest_pattern} ]] || { why="${repo}:${tag} is not a signature artifact"; return 1; }
  fetch blobs "${digest}" "${envelope}" "the signature envelope" || return 1
  jq -er .statement "${envelope}" 2>/dev/null | openssl base64 -d -A >"${statement}" 2>/dev/null || { why="invalid signature envelope ${digest}"; return 1; }
  signer=""
  while IFS=$'\t' read -r key_id encoded; do
    # keyId names a file: only a sha256 in hex does.
    [[ "${key_id}" =~ ^[0-9a-f]{64}$ && -f "${keys}/${key_id}.pem" ]] || continue
    openssl base64 -d -A <<<"${encoded}" >"${signature}" 2>/dev/null || continue
    if openssl dgst -sha256 -verify "${keys}/${key_id}.pem" -signature "${signature}" "${statement}" >/dev/null 2>&1; then
      signer="${key_id}"
      break
    fi
  done < <(jq -r '.signatures[] | [.keyId, .signature] | map(tostring) | @tsv' "${envelope}" 2>/dev/null || true)
  [[ -n "${signer}" ]] || { why="the index ${index_digest} has no valid signature from a key of this action"; return 1; }
  IFS=$'\t' read -r s_type s_index s_release < <(jq -r '[.type, .index, .release] | map(tostring) | @tsv' "${statement}" 2>/dev/null || true) || true
  [[ "${s_type:-}" == "${statement_type}" ]] || { why="the signed statement of ${index_digest} is not ${statement_type}"; return 1; }
  [[ "${s_index}" == "${index_digest}" ]] || { why="the signed statement is about another index (${s_index}), not ${index_digest}"; return 1; }
  [[ "${s_release}" =~ ${release_pattern} ]] || { why="the signed statement of ${index_digest} has an invalid release"; return 1; }
  ! below "${s_release}" "${min_release}" || { why="the index ${index_digest} is release ${s_release}, below this action's minimum ${min_release}"; return 1; }
  [[ -z "${requested_release}" || "${s_release}" == "${requested_release}" ]] \
    || { why="the index ${index_digest} is signed as release ${s_release}, not ${requested_release}"; return 1; }
  release="${s_release}"
}

# Resolves the index (D11): its reference read from the mirror, else or on failure from the source registry, its bytes hashed,
# its signature checked. A mirror failure, a failed check included (a forged signature, an unknown key, bad bytes), falls back
# to the source registry, asked for the reference of the input, tag or digest, not for the digest the mirror served: a mirror
# that moved its tag to a forged index costs a warning, not the install. The source must pass the same checks, else the step
# fails. Every read after this one is by the digest it resolved.
resolve() {
  local started
  group "index ${INDEX}"
  started="$(now_ms)"
  if [[ -n "${mirror_repo}" ]] && ! { login "${mirror_repo}" && read_index "${reference}" && verify_signature; }; then
    mirror_failed
    index_digest=""
    group "index ${INDEX}"
  fi
  if [[ -z "${mirror_repo}" ]] && ! { login "${source_repo}" && read_index "${reference}" && verify_signature; }; then
    fail "${why}"
  fi
  echo "index: $(($(now_ms) - started)) ms"
  end_group
}

# The first string of a platform manifest's layers the action may not use (A10), as `<field> <JSON value>`, or nothing. The
# patterns are anchored with \A and \z in jq, whose $ also matches before a trailing newline.
invalid_field() {
  jq -r --arg a "${annotation}." --arg tool "${tool_pattern}" --arg folder "${folder_pattern}" --arg version "${version_pattern}" \
    --arg digest "${digest_pattern}" '
    def ok($re): type == "string" and test("\\A" + ($re | ltrimstr("^") | rtrimstr("$")) + "\\z");
    first(.layers[] | .annotations as $n | (
      ["tool", $n[$a + "tool"], ($n[$a + "tool"] | ok($tool))],
      ["version", $n[$a + "version"], ($n[$a + "version"] | ok($version) and (contains("..") | not))],
      ["folder-version", $n[$a + "folder-version"], ($n[$a + "folder-version"] | ok($folder))],
      ["cache-folder", $n[$a + "cache-folder"], ($n[$a + "cache-folder"] | ok($folder))],
      ["arch-folder", $n[$a + "arch-folder"], ($n[$a + "arch-folder"] | ok($folder))],
      ["add-to-path", $n[$a + "add-to-path"], ($n[$a + "add-to-path"] | . == null or (type == "string" and length > 0 and (split("/") | all(ok($folder)))))],
      ["digest", .digest, (.digest | ok($digest))],
      ["size", .size, (.size | type == "number" and . >= 0 and . == floor)]
    ) | select(.[2] | not) | "\(.[0]) \(.[1] | tojson)") // empty' "$1"
}

# Reads the layers of the index's manifest for a platform, by digest, into got_layers, once each of its strings is checked.
platform_layers() {
  local platform="$1" file="${work}/manifest-$1.json" digest invalid
  digest="$(jq -r --arg arch "${platform}" '[.manifests[] | select(.platform.os == "linux" and .platform.architecture == $arch)]
    | if length == 1 then .[0].digest else "" end' "${work}/index.json" 2>/dev/null || true)"
  [[ "${digest}" =~ ${digest_pattern} ]] || fail "the index ${INDEX} has no linux/${platform} manifest"
  read_digest manifests "${digest}" "${file}" "the linux/${platform} manifest"
  invalid="$(invalid_field "${file}")" || fail "the linux/${platform} manifest of ${INDEX} is not valid"
  [[ -z "${invalid}" ]] || fail "the linux/${platform} manifest of ${INDEX} has an invalid ${invalid}"
  got_layers="$(jq -c .layers "${file}")"
}

# Versions of a tool in layers (this runner's platform by default).
published() {
  jq -r --arg tool "$1" --arg a "${annotation}." '.[] | select(.annotations[$a + "tool"] == $tool) | .annotations[$a + "version"]' \
    <<<"${2:-${layers}}"
}

# The tools in layers.
tools_of() { jq -r --arg a "${annotation}." '[.[].annotations[$a + "tool"]] | unique | join(" ")' <<<"$1"; }

# A tool's layer in this runner's layers, of a version (by default the highest), as cache folder, arch folder, folder version,
# digest, size and add-to-path, tab-separated (add-to-path last: read collapses empty fields between tabs); nothing without one.
layer_of() {
  jq -r --arg tool "$1" --arg version "${2:-}" --arg a "${annotation}." '
    [.[] | select(.annotations[$a + "tool"] == $tool and ($version == "" or .annotations[$a + "version"] == $version))]
    | sort_by(.annotations[$a + "version"] | [scan("[0-9]+") | tonumber]) | last // empty
    | [.annotations[$a + "cache-folder"], .annotations[$a + "arch-folder"], .annotations[$a + "folder-version"], .digest, .size,
      .annotations[$a + "add-to-path"] // ""] | @tsv' <<<"${layers}"
}

# Downloads a layer by digest and extracts its one expected member, opt/hostedtoolcache/<folder>/<version>/<arch> (ADR 0003),
# into the tool cache (two path components stripped), then marks the tool version complete.
install_layer() {
  local tool="$1" digest="$2" target="$3" member="opt/hostedtoolcache/${4}" file="${work}/layer.tar.gz"
  read_digest blobs "${digest}" "${file}" "${tool} layer"
  rm -rf "${target}" "${target}.complete"
  mkdir -p "${tool_cache}"
  tar xzf "${file}" -C "${tool_cache}" --strip-components=2 "${member}" || fail "${tool}: layer ${digest} does not hold ${member}"
  rm -f "${file}"
  [[ -d "${target}" ]] || fail "${tool}: layer ${digest} does not hold ${member}"
  touch "${target}.complete"
}

# Hash ./mvnw (only-script) names its distribution folder with: Java's String.hashCode of the distribution URL, in hex.
wrapper_hash() {
  local text="$1" h=0
  while [[ -n "${text}" ]]; do
    h=$(((h * 31 + $(LC_CTYPE=C printf %d "'${text:0:1}")) % 4294967296))
    text="${text:1}"
  done
  printf %x "${h}"
}

# Links Maven into the folder ./mvnw runs it from, $MAVEN_USER_HOME/wrapper/dists/apache-maven-<version>/<hash>, when the
# repository's .mvn/wrapper asks for the same version; ./mvnw then does not download it. Only the script-only ./mvnw of
# Maven Wrapper 3.3+ uses that folder, and MVNW_REPOURL is not honoured (./mvnw hashes the rewritten URL): ./mvnw then
# downloads Maven.
link_wrapper() {
  local home="$1" maven="$2" properties="${GITHUB_WORKSPACE:-}/.mvn/wrapper/maven-wrapper.properties" url name dists
  [[ -n "${GITHUB_WORKSPACE:-}" && -f "${properties}" ]] || return 0
  url="$(sed -n 's/^distributionUrl=//p' "${properties}" | tr -d '[:space:]')"
  name="${url##*/}"
  name="${name%.*}"
  name="${name%-bin}"
  [[ "${name}" == apache-maven-* ]] || return 0
  if [[ "${name}" != "apache-maven-${maven}" ]]; then
    echo "::notice::infra-tools: .mvn/wrapper asks for maven ${name#apache-maven-}, not the installed ${maven}: ./mvnw downloads it"
    return 0
  fi
  dists="${MAVEN_USER_HOME:-${HOME}/.m2}/wrapper/dists/${name}"
  mkdir -p "${dists}"
  [[ -e "${dists}/$(wrapper_hash "${url}")" ]] || ln -s "${home}" "${dists}/$(wrapper_hash "${url}")"
  echo "maven: ./mvnw linked to ${home}"
}

# Fails for a selector matching no version of this runner's platform. A version is published as soon as one platform has it
# upstream: when another platform of the index has a match, says the version is not published for this platform yet; when no
# platform has the tool, says it is unknown.
no_match() {
  local selector="$1" tool="$2" want="$3" platform resolved others="" known=""
  local -a candidates
  [[ -z "$(published "${tool}")" ]] || known=1
  for platform in "${platforms[@]}"; do
    [[ "${platform}" != "${arch}" ]] || continue
    platform_layers "${platform}"
    mapfile -t candidates < <(published "${tool}" "${got_layers}")
    ((${#candidates[@]} == 0)) || known=1
    resolved="$(highest "${want}" "${candidates[@]}")"
    [[ -z "${resolved}" ]] || others+="${others:+, }${resolved} on linux/${platform}"
  done
  [[ -z "${others}" ]] || fail "${selector} is not published for linux/${arch} yet in ${INDEX} (only ${others}): upstream has not released it for this platform; pin a version published for it"
  [[ -n "${known}" ]] || fail "unknown tool '${tool}'; tools: $(tools_of "${layers}")"
  fail "${selector} matches no version in ${INDEX}"
}

# mode: validate checks the selectors of the tools and tool-cache inputs of every infra-tools step in the repository's
# workflows and local actions against the index on every platform, so an invalid one fails before merge; it installs
# nothing and exits. Each invalid selector gets an error annotation on its file and fails the step.
validate() {
  echo "versions={}" >>"${GITHUB_OUTPUT}"
  command -v yq >/dev/null || fail "mode: validate needs yq"
  cd "${GITHUB_WORKSPACE:?}"
  local declared=() # "<file>\t<input>\t<selector>"
  local file inputs declaration input selector tool want error found missing platform resolved candidates add known failed=0
  for file in .github/workflows/*.y*ml .github/actions/*/action.y*ml; do
    [[ -f "${file}" ]] || continue
    inputs="$(yq -r '.. | select(type == "!!map" and has("uses")) | select(.uses | test("^camunda/(infra-tools|infra-global-github-actions/infra-tools)@"))
      | ("tools " + (.with.tools // "" | sub("\s+"; " ")), "tool-cache " + (.with["tool-cache"] // "" | sub("\s+"; " ")))' \
      "${file}" 2>&1)" || {
      echo "::error file=${file}::infra-tools: cannot read ${file}: ${inputs//$'\n'/ }"
      exit 1
    }
    mapfile -t -O "${#declared[@]}" declared < <(awk -v file="${file}" '{ for (i = 2; i <= NF; i++) print file "\t" $1 "\t" $i }' <<<"${inputs}")
  done
  if ((${#declared[@]} == 0)); then
    echo "::notice::infra-tools: no infra-tools step in .github/workflows or .github/actions, nothing to validate"
    exit 0
  fi
  resolve
  echo "infra-tools: ${INDEX} is ${index_digest}, release ${release}"
  local -A platform_layers_of
  for platform in "${platforms[@]}"; do
    platform_layers "${platform}"
    platform_layers_of["${platform}"]="${got_layers}"
  done
  for declaration in "${declared[@]}"; do
    IFS=$'\t' read -r file input selector <<<"${declaration}"
    tool="${selector%%@*}" want="" known="" add=""
    [[ "${selector}" == *@* ]] && want="${selector#*@}"
    for platform in "${platforms[@]}"; do
      layers="${platform_layers_of[${platform}]}"
      found=""
      IFS=$'\t' read -r found _ _ _ _ add < <(layer_of "${tool}") || true
      [[ -z "${found}" ]] || known=1
      [[ -z "${known}" ]] || break
    done
    if [[ -z "${known}" ]]; then
      echo "::error file=${file}::infra-tools: unknown tool '${tool}'; tools: $(tools_of "$(jq -sc add <<<"${platform_layers_of[*]}")")"
      failed=1
      continue
    fi
    error="$(selector_error "${input}" "${tool}" "${add}")"
    if [[ -n "${error}" ]]; then
      echo "::error file=${file}::infra-tools: ${error}"
      failed=1
      continue
    fi
    found="" missing=""
    for platform in "${platforms[@]}"; do
      layers="${platform_layers_of[${platform}]}"
      mapfile -t candidates < <(published "${tool}")
      resolved="$(highest "${want}" "${candidates[@]}")"
      if [[ -n "${resolved}" ]]; then
        found+="${found:+, }${resolved} on linux/${platform}"
      else
        missing+="${missing:+, }linux/${platform}"
      fi
    done
    if [[ -n "${missing}" && -n "${found}" ]]; then
      echo "::error file=${file}::infra-tools: ${selector} is not published for ${missing} yet in ${INDEX} (only ${found}): upstream has not released it for that platform"
      failed=1
    elif [[ -n "${missing}" ]]; then
      echo "::error file=${file}::infra-tools: ${selector} matches no version in ${INDEX} on ${missing}"
      failed=1
    else
      echo "${file}: ${selector}: ${found}"
    fi
  done
  exit "${failed}"
}

if [[ "${MODE:-extract}" == validate ]]; then validate; fi

# "<input> <selector>" for each selector, plain tools first.
mapfile -t listed < <(
  tr -s ' \t\r\n' '\n' <<<"${TOOLS:-}" | sed '/^$/d; s/^/tools /'
  tr -s ' \t\r\n' '\n' <<<"${TOOL_CACHE_TOOLS:-}" | sed '/^$/d; s/^/tool-cache /'
)
if ((${#listed[@]} == 0)); then
  echo "versions={}" >>"${GITHUB_OUTPUT}"
  echo "infra-tools: no tool selected"
  exit 0
fi
for entry in "${listed[@]}"; do selectors+=("${entry#* }"); done

# The layouts come from the index (D12): even present tools need it.
resolve
layers=""
platform_layers "${arch}"
layers="${got_layers}"
echo "infra-tools: ${INDEX} is ${index_digest}, release ${release}, signed by key ${signer} (linux/${arch})"

# Per selector: version prefix, add-to-path, home and log detail.
declare -A want add_path home detail
missing=()
for entry in "${listed[@]}"; do
  input="${entry%% *}" selector="${entry#* }"
  tool="${selector%%@*}"
  want["${selector}"]=""
  [[ "${selector}" == *@* ]] && want["${selector}"]="${selector#*@}"
  cache_folder="" arch_name="" add=""
  IFS=$'\t' read -r cache_folder arch_name _ _ _ add < <(layer_of "${tool}") || true
  [[ -n "${cache_folder}" ]] || no_match "${selector}" "${tool}" "${want[${selector}]}"
  error="$(selector_error "${input}" "${tool}" "${add}")"
  [[ -z "${error}" ]] || fail "${error}"
  add_path["${selector}"]="${add}"
  # Present: a complete matching version in the tool cache, whatever installed it.
  present=()
  for complete in "${tool_cache}/${cache_folder}"/*/"${arch_name}.complete"; do
    name="${complete%/*}" name="${name##*/}"
    [[ -f "${complete}" && "${name}" =~ ${version_pattern} ]] && present+=("${name}")
  done
  hit="$(highest "${want[${selector}]}" "${present[@]}")"
  if [[ -n "${hit}" ]]; then
    home["${selector}"]="${tool_cache}/${cache_folder}/${hit}/${arch_name}"
    # Folders write `+` as `-`; the first `-` is the build metadata one, since prereleases are never published.
    version["${selector}"]="${hit/-/+}"
    detail["${selector}"]=cached
    write_figure "${selector}" present
  else
    missing+=("${selector}")
  fi
done

for selector in "${missing[@]}"; do
  tool="${selector%%@*}"
  mapfile -t candidates < <(published "${tool}")
  resolved="$(highest "${want[${selector}]}" "${candidates[@]}")"
  [[ -n "${resolved}" ]] || no_match "${selector}" "${tool}" "${want[${selector}]}"
  IFS=$'\t' read -r cache_folder arch_name folder_version digest size add < <(layer_of "${tool}" "${resolved}")
  version["${selector}"]="${resolved}" add_path["${selector}"]="${add}"
  target="${tool_cache}/${cache_folder}/${folder_version}/${arch_name}"
  started="$(now_ms)"
  install_layer "${tool}" "${digest}" "${target}" "${cache_folder}/${folder_version}/${arch_name}"
  took="$(($(now_ms) - started))"
  home["${selector}"]="${target}"
  write_figure "${selector}" installed "$(jq -nc --argjson size "${size}" --argjson took "${took}" --arg registry "${registry}" \
    '{size_bytes: $size, duration_ms: $took, $registry}')"
  detail["${selector}"]="installed $(mb "${size}") MB in $(seconds "${took}") s ($(mb $((size * 1000 / (took > 0 ? took : 1)))) MB/s) from ${registry}"
done

versions='{}'
rows=()
for selector in "${selectors[@]}"; do
  if [[ -n "${add_path[${selector}]}" ]]; then echo "${home[${selector}]}/${add_path[${selector}]}" >>"${GITHUB_PATH}"; fi
  versions="$(jq -c --arg tool "${selector%%@*}" --arg version "${version[${selector}]}" '.[$tool] = $version' <<<"${versions}")"
  echo "${selector}: ${version[${selector}]} ${detail[${selector}]} -> ${home[${selector}]}"
  if [[ "${selector%%@*}" == maven ]]; then link_wrapper "${home[${selector}]}" "${version[${selector}]}"; fi
  rows+=("| ${selector} | ${version[${selector}]} | ${detail[${selector}]} | ${home[${selector}]} |")
done
echo "versions=${versions}" >>"${GITHUB_OUTPUT}"
echo "done in $(seconds $(($(now_ms) - begin))) s: $((${#selectors[@]} - ${#missing[@]})) cached, ${#missing[@]} installed"
# The index every job installed from (D10): jobs of one run may resolve different ones.
{
  echo "### infra-tools (linux/${arch})"
  echo
  echo "Index \`${INDEX}\`: \`${index_digest}\`, release ${release}."
  echo
  if [[ "${SUMMARY:-false}" == true ]]; then
    echo "| Selector | Version | Result | Tool cache path |"
    echo "| --- | --- | --- | --- |"
    printf '%s\n' "${rows[@]}"
    echo
  fi
} >>"${GITHUB_STEP_SUMMARY:-/dev/null}"
