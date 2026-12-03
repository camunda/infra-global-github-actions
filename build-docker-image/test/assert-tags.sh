#!/usr/bin/env bash
# Usage: IMAGE=<registry/name> assert-tags.sh <image_metadata JSON> <tag>...
# Fails unless the tags in the build metadata are exactly <tag>... on $IMAGE.
set -euo pipefail

metadata=$1
shift

actual=$(jq -r '."image.name"' <<<"$metadata" | tr ',' '\n' | sort)
expected=$(printf '%s\n' "$@" | sed "s|^|${IMAGE:?}:|" | sort)

echo "Expected:"
echo "$expected"
echo "Actual:"
echo "$actual"
diff <(echo "$expected") <(echo "$actual")
