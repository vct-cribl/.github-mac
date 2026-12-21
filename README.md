# .github-mac

Reusable GitHub Actions workflows that test Cribl Edge packs on macOS runners.

## Edge gate

`edge-gate.yml` proves that a pack's Sources work on a real Cribl Edge for macOS. For each Cribl
version it:

1. Installs Cribl Edge and the pack.
2. Checks that the installed Sources match `default/inputs.yml`.
3. Runs every `.github/scripts/edge-gate/*.sh` script in the pack, in name order.

The versions come from the selector in
[`jpe-cribl/.github`](https://github.com/jpe-cribl/.github#test). A failure blocks the pull request
only on a version at or above the pack's `minLogStreamVersion`. Set `minLogStreamVersion` to the
oldest version that passes.

### Call it

```yaml
name: Edge gate

on:
  pull_request:

permissions:
  contents: read

jobs:
  edge-gate:
    uses: vct-cribl/.github-mac/.github/workflows/edge-gate.yml@v0
```

### Write a check

Keep one script per vendor. Each script sources the helpers, turns on a Source, and tests an event
that Edge captured after the Pipeline:

```bash
#!/usr/bin/env bash
. "$EDGE_GATE_LIB"

enable_source in_example
expect_event in_example 60 '.sourcetype == "example"'
expect_file_event in_example_file /var/log/example.log 80 '.index == "os"'
```

| Helper | What it does |
| --- | --- |
| `enable_source SOURCE` | Turns on one Source. |
| `expect_event SOURCE SECONDS TEST [MARKER]` | Waits for one event and checks it with `TEST`, a jq condition. With `MARKER`, the event must contain that text. |
| `expect_file_event SOURCE FILE SECONDS TEST` | Appends marked lines to `FILE`, then does the same check. |
| `api URL` | Calls the Cribl API with curl, already signed in. |
