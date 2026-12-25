# Workout logging: decisions

From the grilling on 2026-12-25, which closed the open proposals and gaps in [interview.md](interview.md). Where the two disagree, this file wins. Input for `intent.md` and `spec.md`. Terms are in [GLOSSARY.md](../../GLOSSARY.md).

**The spec is on hold until the [gym test](gym-test.md) is done.** It decides whether voice or the card is the main way to log.

Changed from the interview:
- Siri does ask about a new exercise, once (decision 2).
- One-sentence logging is possible, but not in App Store builds (decision 1, [ADR 0001](../../docs/adr/0001-two-step-voice-logging.md)).

Changed later on 2026-12-25, after checking the decisions against Apple's [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines): decisions 4, 9, 13, 16, 22 and 23, and version 1 if voice fails in the [gym test](gym-test.md).

## Decisions

**Voice**
1. Version 1 is designed around two steps: "Log a set in PrepLog", then "What did you do?". One-sentence logging is tested too, and added once Apple allows it in App Store builds.
2. Unknown exercise: Siri confirms it once ("New exercise: machine row?"). The muscle group is confirmed later in the app.
3. Every number said must be used, or the app asks again.
4. "Undo that" removes the most recent log, and Siri says what it removed. Saying it again removes the one before.
5. Questions cover last session, this week and last weight. Code counts, never the model. Nothing logged means it says so. English only.

**Weight**
6. Every exercise has a weight type: barbell/machine, dumbbell or bodyweight. The app suggests it when the routine is pasted, and the owner checks it.
7. Barbell/machine: "each side" or "each" is doubled, plates only. Dumbbell: the weight of one, shown as "30 kg each".
8. Bodyweight: "bodyweight", "+20 kg" or "-20 kg" (assisted). The app never asks what the owner weighs.
9. The unit is kept as said. "Each side" is saved as the total (80 each side is 160 kg), but kilos and pounds are converted only to compare, never in the log. The main unit comes from the iPhone's region settings and can be changed in the app; the first launch doesn't ask.
10. No weight said: use today's last working set of that exercise, otherwise last time's weight, and say it back. If last time had several weights, or there is none, ask.

**Tap ("Done as planned")**
11. It saves exactly what the card shows.
    - Fixed reps ("3 x 10"): the planned sets and reps at last time's weight.
    - A rep range ("3 x 8-12"): last time's reps, set by set. The first time, the low end.
    - Several weights last time: those weights, set by set.
12. Partly logged exercise: it adds only the missing working sets. The exercise is ticked off when all planned sets are in; warm-ups never count towards them.
13. No earlier weight: a starting weight from the routine is used. Without one, the button says "Add weight" and opens the app. The card never has more than one button.

**Workout and routine**
14. "Today" without a time: Siri asks for one. The card appears then, with the alert Apple requires.
15. Logging without saying "start" begins today's workout and shows the card. On a rest day it is a workout without a plan, and Siri says so.
16. One workout per day. It ends when the plan is done or 2 hours after the last log. A later log that day reopens it. Past midnight, it belongs to the day it started. When the plan is done, the card's last state is a short summary, for 15 to 30 minutes.
17. Moving or merging days happens in the app, for this week only. An exercise in both days appears once, with the higher number of sets.
18. "Instead of seated row" ticks off seated row. The new exercise is compared with its own last time. An unplanned exercise without "instead of" is saved as extra.

**Looking back**
19. Beating last time: a heavier best set wins; then more reps in that set; then more total reps at that weight. For bodyweight exercises, more added weight or less assistance is heavier.
20. Warm-ups never count for the last weight or the comparison. Effort is optional and never asked for.
21. One main muscle per exercise.
22. Grid: darkness is planned working sets done. Rest and moved days are neutral, and marked with a shape as well as a color. VoiceOver reads each day in words ("6 of 8 sets"). No streak. A workout without a plan counts as full. Changing the routine never recolours old days.

**App**
23. One silent nudge at 20:00 (adjustable) on every planned day with nothing logged, or 2 hours after a planned time later than that. None on rest or moved days. It states a fact ("Chest and back: nothing logged today") and never gives an instruction.
24. Without Apple Intelligence, plain rules still work. Anything else means repeating it or filling in a form.
25. CSV export stays in the MVP: one button, one file, no import.
26. App Store release after 4 weeks in a row with at least 80% of planned days logged, and no wrong data found later. The 4 weeks run on the build that ships: two-step, without one-sentence logging in it.

**Assumptions (in the plan the owner approved, but never asked about separately)**
- An exercise's first time gets no verdict against last time.
- Editing an old log recalculates the comparisons that used it.
- "Done as planned" on a partly logged exercise uses today's weight for the missing sets, shown on the card before the tap.

## Still open

- **Region:** blogs, not Apple, say the preview isn't offered on iPhones in the EU. If that applies to the owner, only the two-step build can be tested.
- **Name:** a US App Store search showed no exact "PrepLog". That is not a trademark check, which is still needed before the first upload.
- **Spike changes:** before the gym test it needs the PrepLog name, a second build, "undo that", the new-exercise question, the new weight rules, and the owner's real exercises instead of the nine made-up ones. That is separate work in `rep-log-spike`.
