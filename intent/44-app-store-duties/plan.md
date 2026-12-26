# Plan: add Apple's privacy and support duties to the workout-logging spec

Issue: [micahchrls/preplog-ios#44](https://github.com/micahchrls/preplog-ios/issues/44)

## Acceptance criteria

- `spec.md` has R133 (privacy policy), R134 (support) and R135 (privacy manifest).
- R107 says iCloud sync is off, and R113 covers opening on an iPad.
- `design.md`, `docs/architecture.md` and ADR 0003 agree with the spec.

## Context

The App Store spec check on 2026-12-26 found 3 blockers (no privacy policy, no support contact, no privacy manifest) and 2 smaller gaps (iPad, iCloud sync). The owner chose to add all five. They are legal duties and checks, not features, so the closed feature list stays closed.

This plan changes documents and GitHub issues only. The app code comes later, in the new build ticket.

## Steps

1. **File a docs issue**, "Add Apple's privacy and support duties to the spec". Branch `<n>-app-store-duties` from `main`. Commit this plan as `intent/<n>-app-store-duties/plan.md`.

2. **`intent/workout-logging/spec.md`**
   - Under "Settings and export", after R106, add R133 to R135 (text below). A short note says they are numbered after the Siri section so existing ticket references stay valid, and that they are not about voice.
   - R107, add to "Done when": "iCloud sync is explicitly off for the saved log."
   - R113, add to "Done when": "The iPhone app also opens on an iPad, and logging by hand works there."
   - Out of Scope: "iPad" becomes "An iPad layout".
   - Closed-list row (line 373): Licenses, Privacy Policy, Support and the privacy manifest are legal duties, not features.
   - Concern 8: the name check comes before the first upload, TestFlight included. Remove "before release".

3. **`intent/workout-logging/design.md`**, "Settings and Export CSV": add the rows "Privacy Policy" and "Support" above "Licenses". Both open a page outside the app.

4. **`docs/architecture.md`**
   - Line 331: "R1 to R114" becomes "R1 to R114 and R133 to R135".
   - Containers: note the privacy manifest in the app target, declaring `UserDefaults`. The card extension needs its own only if it uses a listed API.

5. **`docs/adr/0003-swiftdata-opened-only-by-the-app.md`**, Consequences: iCloud sync is set to none, because SwiftData's default is automatic.

6. **Open a docs PR** that closes the docs issue. The owner merges it.

7. **After the merge, update the tickets**
   - New issue "Privacy policy, support and privacy manifest", label `ready-for-agent`, blocked by #26 (which starts Settings). It finishes R133 to R135 and is due before the first upload, TestFlight included.
   - #7: add the iCloud sync criterion (R107).
   - #35: add the iPad criterion (R113).

## Requirements to add

> R133. As a lifter, I want to read what happens to my data, so that I can trust the app. Done when: Settings has a "Privacy Policy" row above Licenses that opens a live page outside the app. The page says what is stored on the iPhone, that nothing is sent to the developer unless I write to support, that the log is in the iPhone backup and in any CSV I share, how long data is kept, and how to delete it: Delete Log, or removing the app and its backup. App Store Connect has the same link.
>
> R134. As a lifter with a problem, I want to reach the developer, so that I can get help. Done when: Settings has a "Support" row above Licenses that opens a live page outside the app with a working contact address, and the App Store Support URL is the same page.
>
> R135. As the developer, I want the privacy manifest to match the app, so that Apple accepts the upload. Done when: the app target contains `PrivacyInfo.xcprivacy` with no tracking, no collected data, and `UserDefaults` with reason CA92.1. Any other listed API is declared before it is used.

## Only the owner can do

These go in the new build ticket, not in this change:

- Choose a public contact address and where to host the two pages. GitHub Pages on the public repo is the simplest option. No address goes into the repo until the owner names one.
- Publish both pages, and enter the links and privacy answers in App Store Connect.

## Risks

- **Overlap:** the branch `docs/build-prompts` is checked out in another worktree and `docs/app-store-check-pointer` has an open PR. Before editing, check whether either touches these files.
- **Numbering:** R133 to R135 sit before the Siri section but have higher numbers. The note in step 2 explains it.

## Verification

- `grep -n -E 'R13[3-5]'` finds each new requirement defined once in `spec.md`. "R1 to R114" no longer stands alone in `architecture.md`.
- Every link in the changed files opens, and the diff contains no personal contact details.
- Run `scripts/ios.sh build`, `lint` and `test`, and paste the output. No new test, because only documents change.
- After step 7, `gh issue view` shows the new ticket with its blocker, and the added criteria in #7 and #35.
