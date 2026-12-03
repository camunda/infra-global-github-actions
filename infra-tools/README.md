# 📦 infra-tools

Installs the tools a job needs into the runner's tool cache, from the signed `infra-tools` index, and puts plain tools on `PATH`. The index is built, tested and signed by `camunda/infra-tools` and published as OCI artifacts on `ghcr.io`, with mirrors next to the self-hosted runners.

## 🔧 Usage

```yaml
- id: tools
  uses: camunda/infra-global-github-actions/infra-tools@<sha> # infra-tools-X.Y.Z
  with:
    tools: |
      jq@1.8.2
    tool-cache: |
      node@26.14.0
- uses: actions/setup-node@<sha> # <version>
  with:
    node-version: ${{ fromJSON(steps.tools.outputs.versions).node }}
```

A selector is `<tool>[@<version prefix>]`: `jq@1` resolves to the highest `1.x.y` of the index, `jq@1.8.2` pins a version. A tool that is already present is not downloaded again.

| Input | Default | Description |
|:------|:--------|:------------|
| `tools` | empty | Plain tools, one selector per line, put on `PATH`. |
| `tool-cache` | empty | Tool-cache tools, one selector per line, only placed in the tool cache: keep their `setup-*` step, given the version from the `versions` output. |
| `mode` | `extract` | `extract` installs the selected tools; `validate` checks the selectors of the repository's workflows and local actions against the index, installing nothing (needs `yq`). |
| `token` | `${{ github.token }}` | Token allowed to pull from the index registry. |
| `index` | `ghcr.io/camunda/infra-tools:latest` | Index to read, `<registry>/<repository>:<tag>` or `<registry>/<repository>@sha256:<hex>`; a release is `X.Y.Z-tools`. It must be signed by a key of this action. |
| `summary` | `false` | `true` adds a table of the selected tools (version, result, tool cache path) to the job summary. |

| Output | Description |
|:-------|:------------|
| `versions` | Resolved version per selected tool, as JSON (`{"jq":"1.8.2","node":"26.14.0"}`), in the form `setup-*` actions expect; `{}` when nothing is installed. |

## 🔄 Keeping Tool Versions Current

The pin of the action (`@<sha> # infra-tools-X.Y.Z`) is bumped by [`renovate-action-versions.json5`](../renovate-action-versions.json5). The tool versions are pinned by the selectors, and bumped by [`renovate-infra-tools.json5`](../renovate-infra-tools.json5):

```json5
{
  extends: [
    "github>camunda/infra-global-github-actions:renovate-action-versions.json5",
    "github>camunda/infra-global-github-actions:renovate-infra-tools.json5",
  ],
}
```

The preset reads the `<tool>@<x.y.z>` lines of the `tools` and `tool-cache` inputs of a step that uses this action, in the workflows under `.github/` and in any `action.yml`, and looks the versions up in `https://camunda.github.io/infra-tools/<tool>.json`. It names the dependencies `infra-tools/<tool>` (datasource `custom.infra-tools`). A selector with a version prefix (`node@26`) is left alone: it follows the `latest` index, so the jobs of one run can resolve different versions. Labels, grouping and automerge stay with the consumer.

## 🤔 Why

- The action trusts what it can verify: it hashes the raw bytes of the index, checks the signature of its statement with the public keys of its own [`keys/`](keys/README.md) folder (`openssl`), and reads every manifest and layer by digest.
- The keys and `min-release`, the lowest release of the index it accepts, are files of this folder, pinned with the action by the consumer's `@<sha>`. The action reads them from nowhere else: not from an input, an environment variable or the network.
- A key or a minimum release changes only by reviewed pull request (see `.github/CODEOWNERS`) and a new release of the action.

## ⚠️ Constraints

- Linux runners only; on another OS the action prints a notice and installs nothing.
- Needs `bash` 5, `curl`, `jq`, `tar`, `sha256sum` and `openssl` (and `yq` for `mode: validate`); it checks the commands up front and names the missing ones.
- This folder is the action's only source: change it by pull request here, reviewed by a code owner (`.github/CODEOWNERS`). `camunda/infra-tools` keeps a frozen copy for its own tests until they move here.
