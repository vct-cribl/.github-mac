# .github-mac

A GitHub Actions workflow that tests a Cribl Edge pack on a real Mac. It needs
no scripts and no settings.

## What it does

For each Cribl version, it:

1. Adds your pack to Cribl Edge and turns on every Source.
2. Starts Cribl Edge and lets it run for three minutes. Halfway, it resets one
   privacy setting, so that Unified Logs has an event to read.
3. Checks that every Source type in your pack delivered an event.

A Source type is, for example, File Monitor or System Metrics. The test checks
types because a quiet Mac has nothing to log for some Sources.

## Add it to your pack

Create `.github/workflows/mac-test.yml` in your pack:

```yaml
name: Mac test

on:
  pull_request:

permissions:
  contents: read

jobs:
  mac-test:
    uses: vct-cribl/.github-mac/.github/workflows/mac-test.yml@main
```

## If it fails

Open the step **Check that every Source type delivered**. It names each type
that delivered nothing.

## Cribl versions

The test runs on the newest patch of the five newest Cribl minors, and on the
oldest release that your pack's `minLogStreamVersion` allows. A version below
that minimum can't block a pull request.
