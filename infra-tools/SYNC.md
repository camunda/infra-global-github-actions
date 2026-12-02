# Sync from `camunda/infra-tools`

Until the move of the action is final, the files of this folder are synced from `camunda/infra-tools` (`action.yml`, `action/setup.sh`, `action/min-release`, `action/keys/*.pem`), and changed there first. Do not edit them here, except through the sync below.

Synced from `camunda/infra-tools` at commit `79c94d4feca777b271417d6ab88030c2cee697c2` (branch `refactor-architecture`).

Change the commit named above with each sync. From the root of this repository, with `src` a clone of `camunda/infra-tools` checked out at that commit:

```sh
src=../infra-tools
cp "$src/action/setup.sh" "$src/action/min-release" infra-tools/
sed 's#"${GITHUB_ACTION_PATH}/action/setup.sh"#"${GITHUB_ACTION_PATH}/setup.sh"#' "$src/action.yml" > infra-tools/action.yml
find "$src/action/keys" -name '*.pem' | while read -r pem; do
  grep -qx "$(basename "$pem" .pem)" "$src/action/keys/test-keys.txt" 2>/dev/null || cp "$pem" infra-tools/keys/
done
```

- `action.yml` differs by one line only: the script is `setup.sh` here, `action/setup.sh` there.
- A key listed in `test-keys.txt` is a test key of a test branch and never comes here: the loop skips it, and the keyring check of `test-infra-tools.yml` does not know that file.
- `keys/README.md` and `SYNC.md` are written for this repository and are not synced.
- Open a pull request with the result, reviewed by a code owner (`.github/CODEOWNERS`).

When the move is final, `camunda/infra-tools` drops its copy, this file is deleted, and the files here are changed by pull request.
