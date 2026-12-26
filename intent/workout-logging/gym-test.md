# Gym test: can voice be the main way to log?

No longer blocks the spec: on 2026-12-26 the owner chose card first for version 1, before this test was run. It now decides what happens to the Siri section of the [spec](spec.md), so do it before building that section. See [decisions.md](decisions.md).

## Before you go

The test app (`rep-log-spike`) needs:
- the name PrepLog, because the spike used "Rep Log" and nobody knows yet whether Siri hears "PrepLog" well
- two builds: two-step, and one-sentence
- "undo that", the question about a new exercise, and the new weight rules
- the owner's real exercises instead of the made-up ones

The one-sentence build needs iOS 27.3 or later. The phone was on 27.2.1.

## Setup

Phone locked, AirPods in, normal gym noise. At least 20 sentences per build.

- **Two-step:** "Log a set in PrepLog", then answer "What did you do?".
- **One-sentence:** most with the card active and no app name, plus a few without the card, using the name.

Check every sentence against the app's log, not against Siri's reply. In the spike, three logs reported as saved were never found.

## Also check

- [ ] Siri's follow-up question for the weight, answered by voice
- [ ] "Undo that", with and without the app's name, and twice in a row
- [ ] A card scheduled for later appears on time
- [ ] Tapping the card works on a locked phone

## Pass mark, per build

- At least 18 of 20 saved correctly, with at most one follow-up question each. With more than 20 sentences, at least 90%.
- No set that is wrong or missing without Siri's reply showing it. One is enough to fail.

## What the result means

| Two-step | One-sentence | What happens to Siri |
|---|---|---|
| Pass | Either | Build the Siri section as written. Voice can become the main way later |
| Fail | Either | Change the Siri section or leave it out of version 1. The card stays first, with one button, and changing reps or weight opens the app at that exercise |

One-sentence can't rescue a failed two-step test, because it can't ship in the App Store yet. Its result decides whether to add it once it can.

## Results

Not run yet.
