# Plan: tell the planning skills where tickets and domain docs live

Issue: [micahchrls/preplog-ios#5](https://github.com/micahchrls/preplog-ios/issues/5)

## Acceptance criteria

- `CLAUDE.md` has one `## Agent skills` block, and both files it links to exist.
- `docs/agents/issue-tracker.md` sends tickets to GitHub Issues, names `ready-for-agent`, and keeps intent, spec and plans in `intent/<slug>/`.
- `docs/agents/domain.md` describes this repo's real layout.

## Changes

1. `docs/agents/issue-tracker.md`: the `/studio:setup-matt-pocock-skills` GitHub template. Its opening said specs live as issues; here they live in `intent/<slug>/`. The `/wayfinder` section is left out because that skill isn't installed.
2. `docs/agents/domain.md`: the single-context version, with this repo's folders and skill names.
3. `CLAUDE.md`: an `## Agent skills` block linking to both.

No triage labels file: the `triage` skill isn't installed.

## Proof

Documents only, so no new test. Check that the block appears once, both linked files exist, and the repo and label they name are real. Build, lint and tests still pass.

## Risks

- `main` tests on the last iPhone listed, which has crashed the UI test runner. [micahchrls/preplog-ios#4](https://github.com/micahchrls/preplog-ios/pull/4) fixes that; this branch doesn't.
