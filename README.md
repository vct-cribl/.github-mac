# .github-mac

A GitHub Actions workflow that tests a Cribl Edge pack on a real Mac.

## What it does

For each supported Cribl version, it:

1. Starts Cribl Edge with your pack and turns on every Source.
2. Runs your commands for two minutes, so the Mac has something to log.
3. Checks that each Source you listed delivered an event.

You don't write any scripts.

## Add it to your pack

Create `.github/workflows/edge-gate.yml` in your pack. Change the Source names
and the commands:

```yaml
name: Edge gate

on:
  pull_request:

permissions:
  contents: read

jobs:
  edge-gate:
    uses: vct-cribl/.github-mac/.github/workflows/edge-gate.yml@v0
    with:
      sources: in_system_metrics in_example_log
      activity: echo "test event" | sudo tee -a /var/log/example.log
```

- `sources`: the Sources that must deliver an event.
- `activity`: optional commands that make the Mac log something.

## If it fails

Open the step **Check that each Source delivered**. It lists the Sources that
delivered, then names the missing ones.

The test runs on recent Cribl versions and on your pack's
`minLogStreamVersion`. Older versions than that can't block a pull request.
