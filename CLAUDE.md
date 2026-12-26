# preplog-ios

Log workouts by voice or one tap, without opening the app, and see whether you beat last time.

Stack: swift. Part of the AI dev studio; studio-wide conventions load from the studio's root `CLAUDE.md`.


## Commands

- Run the app: open the `.xcodeproj` in Xcode and press Run, or use Claude's iOS Simulator tools
- Build (this is the type-check): `scripts/ios.sh build`
- Lint: `scripts/ios.sh lint`; fix formatting with `scripts/ios.sh format`
- Tests: `scripts/ios.sh test` (Swift Testing for logic, XCUITest for screens)
- Xcode adds new files to a target by folder, so create files on disk; don't hand-edit `project.pbxproj` for them.
- The simulator can't prove everything: Siri, Lock Screen, HealthKit background delivery and signing need a check on a real iPhone. Say what you couldn't check.
- Look up Apple APIs in the current docs before using them: append `.md` to a `developer.apple.com/documentation/...` URL to read it as text.
- App Store rules: run `/studio:app-store-check` on the spec before its planning PR, and on the whole app before each TestFlight or App Store release.

## Verifying your work

- Build: `scripts/ios.sh build` (healthy: no errors, exit 0)
- Lint: `scripts/ios.sh lint` (healthy: no output, exit 0)
- Tests: `scripts/ios.sh test` (healthy: ends with `** TEST SUCCEEDED **`)

Run all of them before reporting any task complete, and paste the output. If a test fails, fix the code, not the test.

## Studio workflow

- Every change has a folder `intent/<slug>/` at the repo root, the source of truth for what was asked and decided. GitHub issues only link to it.
  - Feature: `intent.md` (`/studio:to-intent`) and `spec.md` (`/studio:to-spec`) merge together in a planning PR; then one `plan-<issue>.md` per ticket.
  - Small change: `intent/<issue>-<slug>/plan.md` with the acceptance criteria at its top.
  - Spike: no folder.
- superpowers skills save specs and plans in that folder, never in `docs/superpowers/`.
- Sessions start in plan mode, which blocks file edits. Leave it (`Shift+Tab`) before `/studio:grill-with-docs`, `/studio:to-intent`, `/studio:to-spec`, `/studio:architecture` or `/studio:to-tickets`: they write files. A plan names the files that change, the order, the risks, and the tests that prove it, citing the spec's R-numbers. Commit the approved plan on the ticket branch; if the work departs from it, update the plan in the same commit.
- Work happens on a branch per ticket (`<issue-number>-<slug>`), never directly on `main`. The studio factory (`/factory`) follows the project by its issues, these branch names, plan files and PRs: work without them doesn't show, so file the issue first. Open a PR; CI must be green before merge.
- One failing test first, then the smallest change that passes it. If a test looks wrong, stop and tell the user instead of editing it to pass. A hook asks before Claude's edit tools change a test that already exists on `main`; it can't see shell edits, so the PR's test-diff check is the backstop.
- A good test fails when the behaviour breaks and still passes when only the internals change. Report a test that doesn't.
- Before reporting a task done, run every check under "Verifying your work" and paste the output. A Stop hook runs type-check and lint on uncommitted code. For user-facing changes, also run `/verify` on the running app.
- Before the PR: `/code-review`, then for features the `studio:spec-reviewer` agent against the spec and plan.
- The architecture lives in `docs/architecture.md` (`/studio:architecture`, C4 context and containers, data model, key flows), with an interactive artifact generated from it. Update it in the PR that changes the architecture; refresh the artifact after a feature's last ticket merges. It's for people: don't load it into this file.
- Design follows Apple's Human Interface Guidelines. The rules that matter here are in `.claude/rules/ios-design.md`, which loads by itself with Swift files; read it yourself before writing a spec or plan with a screen, card, notification or Siri reply, and put the design choices in the spec as testable requirements.
- Code-level decisions go in `docs/adr/` (format from `/studio:domain-modeling`); domain terms go in `GLOSSARY.md`.
- A mistake made twice gets a type, lint or CI check if one can catch it cheaply, otherwise a test, otherwise a line under Gotchas. Show the check fails on the real mistake. Hooks are only for rules that must hold every time. Keep this file under 200 lines; never describe architecture Claude can read from the code.

## Agent skills

### Issue tracker

Tickets are GitHub issues in `micahchrls/preplog-ios`; intent, spec and plans stay in `intent/<slug>/`. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## Gotchas

- (none yet)
