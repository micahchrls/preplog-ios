# Plan: let CI be required on main

Issue: [micahchrls/preplog-ios#48](https://github.com/micahchrls/preplog-ios/issues/48)

## Acceptance criteria

- A PR that only changes Markdown, `intent/` or `docs/` gets a passing `ci` check without starting a Mac.
- Any other PR, and every push to `main` that changes more than documents, lints, builds and tests as before.
- If working out what changed fails, the build and tests still run.
- The CI token can only read the repository.
- The PR template asks for the `/security-review` result.

## Changes

1. `.github/workflows/ci.yml`: pull requests no longer use `paths-ignore`. A short Linux job, `changes`, compares the PR with its base, and `ci` is skipped only when that job says nothing but documents changed. [The plan for faster CI](../3-faster-ci/plan.md) said to change this before making CI required.
2. `.github/workflows/ci.yml`: `permissions: contents: read`, which GitHub's code scan asked for (`actions/missing-workflow-permissions`).
3. `.github/pull_request_template.md`: a `/security-review` line.

After this merges: require the `ci` check on `main`.

## Why this works

- GitHub leaves the check of a skipped workflow waiting, but [reports a job skipped by a condition as passed](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks).
- That same rule is the risk: if `changes` failed, a plain `needs` would skip `ci`, and it would count as passed. The condition uses `!cancelled()` and checks for exactly `false`, so a failure runs the tests.

## Proof

The step's own script, run on real merge commits: only documents gives `false`; code, code with documents, code moved into `docs/`, deleted code, and the workflow itself give `true`. When git fails, it gives nothing, and the tests run.

The skipped check itself can only be seen on GitHub, on the first documents-only PR after this one.
