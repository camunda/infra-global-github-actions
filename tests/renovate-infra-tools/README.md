# Renovate preset fixtures

Fixtures for [`test-renovate-infra-tools.yml`](../../.github/workflows/test-renovate-infra-tools.yml), which checks [`renovate-infra-tools.json5`](../../renovate-infra-tools.json5). The versions of each tool are served by a local server, not by GitHub Pages. The test asserts which `<tool>@<version>` selectors of the `infra-tools` step the preset tracks, and which updates it proposes:

- tracked: exact versions in the `tools` and `tool-cache` inputs, as a block or on one line, with a comment, in either order, in a workflow and in an `action.yml`;
- not tracked: a selector with a version prefix (`jq@1`, `node@26.13`), the same inputs of another action, a `<tool>@<version>` outside the inputs.
