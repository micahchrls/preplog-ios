# Interview summary: hands-free workout logging (iPhone)

From the brainstorm on 2026-12-25. Input for `/studio:grill-with-docs` and `/studio:to-intent` in the real project. "Owner" is what they said; "Proposal" is Claude's and still open to change.

## Why (owner)
- First: learn Apple's stack, all the way to an App Store release. Then: a portfolio piece. Later: income. The owner is the first user.
- Hobby is bodybuilding. Tracking workouts, food and when to change macros is hard to keep up.
- Used Hevy and MyFitnessPal and stopped: forgot to log, logging broke the flow, and one missed log led to giving up.
- It fails if: **they stop using it**, or **it logs wrong data**.

## Version 1 (owner agreed)
- iPhone only, native Swift. Built on Siri, App Intents and a Lock Screen card.
- Log by voice in their own words, without opening the app: one set, or a whole exercise with all its sets. Also by tapping the card.
- A fixed weekly routine. A missed day can be merged into another (example: Saturday shoulders and arms into Friday chest and back).
- The card appears when they say they're working out now, today or later.
- One quiet nudge per training day, only if nothing was logged.
- Weight: "80 kg each side" is logged as the total, 160 kg. The log always shows the unit, kg or lb.
- Machines may be busy, so swapping an exercise must be easy.

## MVP features (owner's choices, second round)

| # | Feature | Decision |
|---|---|---|
| 1 | Weekly routine | Pasted or typed like a note; the app turns it into a plan, and the owner checks it before it's saved |
| 2 | Start | Say now, today or later. The card shows the plan |
| 3 | Log by voice | One set or a whole exercise. Warm-up sets are marked. Effort as reps left ("8 reps, 2 left") |
| 4 | Log by tap | One "Done as planned" button on the card. Anything different is said or edited in the app |
| 5 | Weight | Each side is logged as the total, plates only. Kilos or pounds, remembered per exercise |
| 6 | Swap | "Machine row, 3 sets of 12 at 50, instead of seated row" ticks off seated row |
| 7 | Fix a mistake | "Undo that" by voice, and editing in the app later |
| 8 | End and nudge | Ends when the plan is done or after 2 hours without a log. One nudge that evening if nothing was logged |
| 9 | Looking back | A short history, and each exercise against last time |
| 10 | Workout grid | Like GitHub's contribution graph: one square per day, darker the more of that day's plan was done |
| 11 | Ask about my training | By voice: "How many sets and reps did I do for chest last session?" Needs a muscle group per exercise |

Left out of the MVP: drop sets, long-term charts.

**First update after the MVP: areas to work on.** The app names muscles that need more work, from three signals: too few sets, not trained lately, and not getting stronger. It uses the muscle groups from feature 11. Fixed rules, not AI opinions, with the reason shown. The thresholds need research, together with the macro cycle.

Proposals on top of these:
- Effort is optional; Siri never asks for it.
- Warm-ups never change the last weight or the comparison with last time.
- The nudge also comes on a planned training day when the owner never said they'd train, unless the day was moved. Forgetting is the main problem.
- Questions: the on-device model only works out what is asked (muscle or exercise, and which session). Code counts the numbers from the log. Nothing logged means it says so.
- Questions in the MVP: last session, this week, and last weight for an exercise. "Last session" for chest is the last workout that included chest.
- Muscle groups: suggested when the routine is pasted, and corrected by the owner while checking the plan. A new exercise logged by voice gets a suggestion to confirm in the app, never a question from Siri.
- The MVP list is closed at 11. A new feature means taking one out.
- Name (owner's decision): **PrepLog**. Its uniqueness hasn't been checked: do an App Store and trademark check before the first upload, because the bundle ID can't change after that.
- Not the same as the older Laravel app in `projects/prep-log`. Nothing carries over from it. This project's folder and repo are `preplog-ios`; the Xcode product name is `PrepLog`.
- Theme (owner): you build your body brick by brick. Proposal: each workout lays a brick in the workout grid, and a missed day never breaks the wall.
- Grid: planned rest days get their own neutral look, there is no streak count, and filling in a missed day later colours its square. Tapping a square opens that day.
- Grid: a workout without a plan counts as full. Each workout keeps a copy of the plan it was measured against, so changing the routine never recolours old days.
- "Undo that" probably needs the app's name. Test it before relying on it.

## Decisions from the last round (owner)
- **No weight said:** use the last weight for that exercise and say it back. If there is none, ask. Every log can be corrected later in the app.
- **"Done as planned":** the card shows last time's weight before the tap ("3 x 10 at 80 kg"), and that is what gets saved.
- **Units:** kilos and pounds. No unit said: use the last unit for that exercise, or the owner's main unit for a new one, and say it back.
- **The bar:** "each side" counts plates only, for barbells and machines alike. 60 each side is 120.
- **Misheard exercise:** match against the owner's own exercises and ask when unsure ("Chest press?"). Never save a guess.
- **Merged day in the grid:** the day trained is measured against the merged plan. The moved day looks neutral, like a rest day.
- **Losing the phone:** no account and no server. The log is part of the iPhone backup, and can be exported to a file.

## Proposals still open
- "Done as planned" on an exercise with no earlier weight: the card shows no weight and the app asks for it before saving.
- Store the number and unit as said. Convert only to compare, so 100 lb never turns into 45.4 kg in the log.
- Export is one plain file (CSV) from the settings screen. It was added after the list closed at 11, so keep it this small or take something out.
- Every number said must be used, or the app asks again.
- "Instead of seated row" ticks off the planned exercise. The test app doesn't do this.

## Not in version 1
Apple Watch app or Watch trigger, food logging, progress photos by body part, advice on volume when days are merged, the macro cycle, steps from Apple Health, and extra tools.

**Macro cycle, later:** the app suggests and the owner approves (example: two weeks of low carbs, then a Sunday refeed). The rules must come from published bodybuilding-prep research, which hasn't been done yet.

## What the test app showed
Test app: `projects/rep-log-spike` (throwaway, no code carries over unless the owner decides so). iPhone 17 Pro Max, iOS 27.2.1.

**Works**
- Siri runs the action and asks "What did you do?" The two-step exchange is needed: a full sentence in one go isn't supported for workout apps, as far as Apple's docs show.
- "Done as planned" logs planned sets.
- Clear sentences are read by plain rules; messy ones by Apple's on-device model in 1 to 2 seconds.

**Went wrong**
- Siri heard "chest press, first set" as "just press first step", so the exercise was saved as "Incline machine".
- "80 kg on each side" was saved as 80 kg. Fixed since; checked with typed sentences only.

**Not proven yet**
- Voice logging in a noisy gym, with AirPods and a locked phone.
- Siri's follow-up question for the weight, by voice.
- The card appearing at a later time.
- The owner reported three voice logs as saved that aren't in the app's log. Siri may have sent them elsewhere.

**Hold the spec until the gym test is done:** it decides whether Siri can be the main way to log.
