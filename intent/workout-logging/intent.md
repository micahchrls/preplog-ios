# Intent: Log my workouts without opening an app, and see whether I beat last time

Author: the owner, who is also the first user. Date: 2026-12-25. Status: approved.

Details are in [decisions.md](decisions.md), screens in [design.md](design.md), background in [interview.md](interview.md), terms in [GLOSSARY.md](../../GLOSSARY.md).

## Problem

Bodybuilders who track their training have to stop mid-workout, open an app and type. The owner used Hevy and MyFitnessPal and gave up on both: they forgot to log, logging broke the flow, and one missed log led to quitting. The evidence is one person's experience, so the owner's own use is the first real test.

## Proposed outcome

- I paste my weekly routine once and check what the app made of it.
- I log a set or a whole exercise in my own words, or with one tap on the card, with the phone locked. I can also log everything by hand in the app.
- I always hear or see what was saved. I can undo it, or correct it later in the app.
- I can swap an exercise when a machine is busy, and move or merge a missed day.
- If I forget, one silent nudge tells me nothing was logged.
- I see whether I beat last time, how much of each day's plan I did and which muscles I trained, and can ask about my training.
- Each workout lays a brick, so I see my year being built.

It fails if I stop using it, or if it saves wrong data. It is ready for the App Store after 4 weeks in a row with at least 80% of planned days logged and no wrong data found later.

## Affected users and systems

- Users: the owner first, then anyone who installs it from the App Store.
- On the iPhone: Siri, the Lock Screen, notifications, Apple Intelligence where available, and the iPhone backup.
- The older Laravel app `prep-log` is not affected, and nothing carries over from it.

## Constraints

- Native iPhone app, in English. No account and no server. The log can be exported as one CSV file.
- Voice takes two steps, because one-sentence logging doesn't work in App Store builds yet ([ADR 0001](../../docs/adr/0001-two-step-voice-logging.md)).
- Weight is counted by weight type, and the unit is kept as said ([ADR 0002](../../docs/adr/0002-weight-types-and-units.md)).
- Never save a guess: every number said is used, or the app asks again. Answers about training are counted from the log, never by a model.
- It still works without Apple Intelligence.
- Screens, card, nudge and Siri replies follow Apple's design guidelines ([rules](../../.claude/rules/ios-design.md)).
- The feature list is closed. Adding one means taking one out. The Dashboard and the muscle figure are the one exception (2026-12-26), because they only show what is already logged.

## Out of scope

- Apple Watch, food logging, progress photos, Apple Health steps and the macro cycle.
- Drop sets, long-term charts, streaks, CSV import, and advice on volume when days are merged.
- "Areas to work on" (muscles that need more work): the first update after version 1.
- One-sentence voice logging, until Apple allows it in App Store builds.

## Open questions

1. **Can voice be the main way to log?** Not in version 1: the card comes first (decided 2026-12-26, without waiting for the [gym test](gym-test.md)). Logging by hand works either way. Siri is built last, and the gym test decides whether it stays, changes or goes.
2. **Is one-sentence logging available on the owner's iPhone?** Blogs, not Apple, say the preview isn't offered in the EU. If so, only two-step voice can be tested.
3. **Is the name PrepLog free?** A US App Store search found no exact match, but a trademark check is still needed before the first upload, because the bundle ID can't change after that.
