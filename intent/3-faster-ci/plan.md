# Plan: faster CI

Issue: [micahchrls/preplog-ios#3](https://github.com/micahchrls/preplog-ios/issues/3)

## Acceptance criteria

- A PR that changes only Markdown, `intent/` or `docs/` doesn't start CI. Any other change still runs lint, build and tests.
- `scripts/ios.sh test` uses one simulator.
- With `CI` set, `testLaunchPerformance` is left out. Without it, all three tests run.

## Changes

1. `.github/workflows/ci.yml`: `paths-ignore` for pull requests and `main`.
2. `scripts/ios.sh`: turn off parallel testing, and skip the speed test when `CI` is set.

## Risks

- A documents-only PR shows no check at all. If CI is ever made a required check, GitHub would block those PRs, so change this first.
- Turn parallel testing back on when the tests take longer than starting a second simulator.
