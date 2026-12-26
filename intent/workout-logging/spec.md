# Spec: Workout logging

From: `intent/workout-logging/intent.md`. Design: `intent/workout-logging/design.md`. Status: accepted by the owner, 2026-12-26.

D1 to D31 are the decisions in [decisions.md](decisions.md). Screen names and exact texts are those in [design.md](design.md), which stays the source for wording. Terms are in [GLOSSARY.md](../../GLOSSARY.md). "Log" as a noun is always a saved entry.

## Problem Statement

I train with a fixed weekly routine and want to know whether I beat last time. Every app I tried made me stop, open it and type. I forgot to log, it broke my flow, and one missed log was enough to quit.

## Solution

I paste my routine once. When I train, a card on the Lock Screen shows the next exercise with last time's weight, and one tap saves it as planned. If it went differently, I tap the card and correct the numbers. Anything can also be logged by hand in the app, including warm-ups, swaps, extras and earlier days. The app shows whether I beat last time, how much of each plan I did and which muscles I trained. Each workout lays a brick.

Version 1 is **card first**: the card is the main way to log, and logging by hand is complete on its own. Logging by voice comes last, in [its own section](#siri-requirements-built-last). Everything before that section can be built, tested and used without it. The [gym test](gym-test.md) can later change or drop the Siri section without touching the rest.

## Requirements

"I" is anyone who installs the app. The owner is the first.

### Counting and comparing

These rules hold for every way of logging.

R1. As a lifter, I want every exercise to have a weight type, so that a number always means the same thing. Done when: each exercise is barbell/machine, dumbbell or bodyweight, and its weight shows as "80 kg", "30 kg each", or "bodyweight", "+5 kg" and "−20 kg". Barbell/machine is the total, plates only, a dumbbell is the weight of one, and the Log form says so: "Total weight, plates only. 40 on each side is 80." and "The weight of one dumbbell." (D6, D7, D8).

R2. As a lifter, I want my weights kept in the unit I entered, so that the log never shows a number I didn't use. Done when: a set saved as 100 lb still shows and exports as 100 lb after the main unit changes, and is converted only inside a comparison (D9).

R3. As a new user, I want the main unit taken from my iPhone's region, so that I'm not asked at launch. Done when: a first launch in a pounds region uses lb and any other uses kg, no question appears, and an exercise with earlier logs uses its own last unit instead (D9).

R4. As a lifter, I want "last time" to mean the latest earlier workout with that exercise, so that comparisons are fair. Done when: it skips days without the exercise and days with only warm-ups of it, and a past day is compared with what came before that day, not with today.

R5. As a lifter, I want one clear rule for beating last time, so that I can trust the verdict. Done when: a heavier best set gives "Beat last time"; at equal weight, more reps in the best set does; at equal reps, more total reps at that weight does; all equal gives "Same as last time"; anything else gives "Below last time" (D19).

R6. As a lifter doing pull-ups, I want added weight and assistance compared the right way round, so that less help counts as progress. Done when: −15 kg beats −20 kg, bodyweight beats −5 kg, and +5 kg beats bodyweight (D19).

R7. As a lifter, I want no verdict the first time I do an exercise, so that nothing is made up. Done when: it shows "First time" and "Next time is compared with this."

R8. As a lifter, I want warm-ups kept apart, so that they never distort my numbers. Done when: adding warm-ups changes neither the plan's progress, last time's weight, the best set nor the verdict (D12, D20).

R9. As a lifter, I want corrections to carry through, so that old mistakes don't linger. Done when: changing or deleting an old log updates every verdict and suggested weight that used it.

R10. As a lifter, I want nothing saved that I didn't see or enter, so that the log stays true. Done when: every saved set matches what the card showed at the tap or what the form held at Save, and no route saves a set without reps, or without a weight unless it is "bodyweight".

### Plan and workout

R11. As a lifter, I want each day measured against the plan it had, so that changing my routine never rewrites history. Done when: after a new routine is saved, every earlier day keeps its plan, sets done and brick, including days on which I never opened the app (D22).

R12. As a lifter, I want one workout per day, so that a day is never split. Done when: every log on a day joins that day's workout, and a log made after the workout ended reopens it (D16).

R13. As a lifter, I want logging to start my workout by itself, so that I can't forget to start. Done when: saving today's first log without Start Workout begins today's workout and shows the card, and logging an earlier day does neither (D15).

R14. As a lifter, I want the workout to end by itself, so that I never have to close it. Done when: it ends when the plan is done, or 2 hours after the last log, or 2 hours after it started if nothing was logged. A workout with no log counts as nothing logged (D16).

R15. As a late lifter, I want a session past midnight kept together, so that it isn't cut in two. Done when: a log made after midnight, less than 2 hours after the workout's last log (or its start, if nothing is logged), belongs to the day the workout started, and Today keeps showing that workout until it ends (D16).

R16. As a lifter, I want an exercise ticked off only when its planned sets are in, so that progress is real. Done when: 2 of 3 working sets shows "2 of 3 sets logged", the third ticks it off, and extra sets never count as more than the plan (D12).

R17. As a lifter, I want a swap to tick off the exercise it replaces, so that a busy machine doesn't cost me the plan. Done when: machine row instead of seated row fills seated row's sets, is compared with machine row's own last time, and counts for machine row's main muscle. If it is partly logged, the card offers the missing sets as machine row (D18).

R18. As a lifter, I want a set to count once, so that a swap can't tick off two exercises. Done when: exercises already in that day's plan aren't offered as swaps, and each log fills at most one planned exercise.

R19. As a lifter, I want an unplanned exercise saved as an extra, so that nothing I did is lost. Done when: it is listed under "Extra", gets its own verdict, and doesn't change the sets done out of planned (D18).

R20. As a lifter, I want to train on a rest day or without a routine, so that the app never blocks me. Done when: logging then makes a workout without a plan, which counts as a full brick (D15, D22).

### What one tap saves

R21. As a lifter, I want "Done as Planned" to save exactly what the card shows, so that I can check before I tap. Done when: the saved sets equal the card's largest line, set by set (D11).

R22. As a lifter, I want fixed reps saved as planned, so that "3 x 10" means that. Done when: it offers the planned sets and reps at last time's weight, or at last time's weights set by set if there were several (D11).

R23. As a lifter, I want a rep range filled from last time, so that the target is realistic. Done when: "3 x 8-12" offers last time's reps set by set, or 8 for each set the first time (D11).

R24. As a lifter, I want a sensible offer when the plan has more sets than last time, so that no set is blank. Done when: each set beyond last time's copies last time's last working set.

R25. As a lifter, I want a partly logged exercise completed, not repeated, so that sets aren't counted twice. Done when: only the missing working sets are offered, at the weight of today's last working set of that exercise (D10, D12).

R26. As a lifter, I want my starting weight used the first time, so that one tap works from day one. Done when: an exercise with no last time offers the routine's starting weight, and with neither shows "Add Weight" (D13).

### Card

R27. As a lifter, I want the card to show the next exercise at a glance, so that I don't have to think mid-workout. Done when: it shows the exercise, its place in the plan ("1 of 6"), what the button will save in the largest text, one brick per planned set, and what was done last time or "No earlier weight".

R28. As a lifter, I want the card to pick the right exercise, so that I rarely correct it. Done when: a partly logged exercise comes first, otherwise the first one in plan order with nothing logged.

R29. As a lifter, I want one button on the card, so that I can't hit the wrong one. Done when: it has only "Done as Planned", or only "Add Weight", which opens the Log form for that exercise (D13).

R30. As a lifter, I want to log from the Lock Screen, so that I never open the app. Done when: once the iPhone has recognised me, a tap saves the sets and moves the card on while the Lock Screen stays; if it hasn't, nothing is saved. See concern 1.

R31. As a lifter, I want to see what a tap saved, so that I can trust it. Done when: the last line reads like "Saved bench press, 3 × 10 at 80 kg" with a check mark, until the next change to the card. A line too long to fit drops the word "Saved".

R32. As a lifter, I want to tap the card when it went differently, so that correcting is quick. Done when: tapping anywhere but the button opens the Log form for that exercise, and when the plan is done or there is none, opens Today.

R33. As a lifter, I want a tap to save only what I was looking at, so that a late or double tap can't save something else. Done when: a tap carries the exercise and sets it was shown with, and saves nothing if they are no longer what the card offers. A second tap within 2 seconds of a save also saves nothing.

R34. As a lifter, I want a forgotten card to be harmless, so that yesterday's card can't change today. Done when: a tap after the 2-hour end reopens the workout if it is still the same day; on a later day it saves nothing and removes the card.

R35. As a lifter, I want the card to appear when I train, so that it's there when I need it. Done when: it appears on Start Workout, on today's first log by any route, and at the time set in Start Later. There is never more than one.

R36. As a lifter who plans ahead, I want the card to appear at a set time, so that it's waiting for me. Done when: at that time the card appears with an alert, without the app being opened, showing the plan and weights as they are then, and the workout counts as started. Starting or logging earlier, or moving the day, cancels it (D14).

R37. As a lifter, I want to hide the card, so that I control my Lock Screen. Done when: Hide Card removes it and later logs don't bring it back; Show Card does; and swiping it away counts as hiding it.

R38. As a lifter, I want a short summary at the end, so that I know I'm done. Done when: the last planned set changes the card to the plan's name and "done", the sets done, and "Beat last time on 2 of 5 exercises", with no button. It goes away after 20 minutes. If no exercise had a last time, the last line is "First time for every exercise" (D16).

R39. As a lifter, I want the card back if the plan is no longer done, so that a correction can be finished. Done when: deleting a set of today's plan within the open workout shows that exercise on the card again. An extra logged after the plan is done doesn't bring the card back.

R40. As a lifter, I want the card gone when the workout has ended, so that it isn't left behind. Done when: it is removed 2 hours after the last log, or the next time iOS runs the app. Until then R34 applies.

R41. As a lifter without a plan, I want the card to confirm my logs, so that I know they're in. Done when: it shows the last exercise and its sets, "No plan today", how many exercises so far, and no button.

R42. As a lifter, I want the same information in the Dynamic Island, so that I see it in other apps. Done when: compact shows the place and next weight ("2/6", "60 kg", or "Add"), or without a plan the number of exercises and last weight; minimal shows only the place; expanded has the card's content and button without the "last time" line.

R43. As a lifter with long names or large text, I want the card to stay whole, so that the button is always there. Done when: the longest name in the mockup, six sets and the largest text size stay within 160 pt; long set lists shrink, then the "last time" line goes, and the button never does.

R44. As a lifter with an Always-On display, I want the card readable when dimmed, so that a glance is enough. Done when: shapes become outlines and all text stays.

R45. As a lifter who turned Live Activities off, I want to know why there is no card, so that I can fix it. Done when: Start Workout still works, all logging by hand still works, and Today says the card is off and where to allow it. The same holds if iOS refuses to start a card. See concern 3.

### First launch

R46. As a new user, I want to see what the app does before setting it up, so that I know why to paste my routine. Done when: the first launch shows an example card, the headline "Log with one tap", the text "Tap once on your Lock Screen when it went as planned. PrepLog shows whether you beat last time.", "Paste Routine" and "Not Now". It appears once.

R47. As a new user, I want no permission or unit questions yet, so that I can look around. Done when: no iOS permission prompt appears before the feature that needs it is used, and "Not Now" opens an empty Today.

### Today

R48. As a lifter, I want today's plan and where I am in it, so that I know what's next. Done when: it shows the day's title, the date, sets done out of planned once started, and one row per exercise with its sets and bricks.

R49. As a lifter, I want a tap on a row to do the useful thing, so that I don't search. Done when: a finished exercise shows its verdict and opens Exercise, and any other shows what is planned or logged and opens the Log form.

R50. As a lifter, I want to start now or later, so that the card is there on time. Done when: Start Workout shows the card; Start Later offers times later today; and Today then shows "Starts at 18:30" with "Start Now". Setting it again replaces the time.

R51. As a lifter, I want rare actions out of the way, so that Today stays simple. Done when: More holds "Move or Merge Day…" until the first log, "Start Later…" until the workout starts, and after that "Hide Card" or "Show Card".

R52. As a new user, I want one tip about logging without the app, so that I find the card. Done when: it reads "On your Lock Screen, tap the button if it went as planned. Tap the card to change it.", and once closed never returns.

R53. As a lifter who missed a day, I want it shown before I start, so that I can still fit it in. Done when: planned days earlier this week with nothing logged are listed with "Move" until today's workout starts.

R54. As a lifter, I want Today to make sense every day, so that it is never blank. Done when: each of these states matches the design: before starting, start time set, halfway, plan done, rest day with what's next, workout without a plan, and no routine yet with its text and both buttons.

### Logging by hand

R55. As a lifter, I want to log everything in the app, so that I never depend on the card. Done when: with Live Activities off, I can log a planned exercise, a warm-up, a swap, an extra, a new exercise and an earlier day (D27).

R56. As a lifter, I want the form filled in for me, so that I only change what differed. Done when: a new log holds the sets "Done as Planned" would save, or last time's sets for an unplanned exercise, and says they were filled in and nothing is saved yet. An exercise already logged that day opens with its saved sets.

R57. As a lifter doing something new, I want empty fields, not invented ones, so that nothing false gets saved. Done when: without a known weight the weight is empty, and without a plan or last time the reps are too. The first weight entered fills the working sets that are still empty.

R58. As a lifter, I want Save only when the form is complete, so that a half log can't happen. Done when: Save is off until there is at least one set and each has whole reps of 1 or more and a weight, or is "No Weight" for bodyweight. A barbell/machine weight may be 0, for an empty bar, but only if entered; an empty field never counts as 0. Dumbbell, added and assisted weights are above 0. A decimal comma and a decimal point both work.

R59. As a lifter, I want opening a log to be safe, so that looking never changes it. Done when: opening and saving any log without changes leaves every set as it was, including sets in different units or a mix of bodyweight, added and assisted. See concern 4.

R60. As a lifter with sweaty hands, I want big step buttons, so that I rarely type. Done when: weight moves by 2.5 kg, 2 kg for a dumbbell, or 5 lb, reps by 1, and both can be typed.

R61. As a lifter, I want to add, remove and mark sets, so that the log matches what I did. Done when: Add Set and Add Warm-up each add one, a set can become a warm-up and back, a set can be deleted, and warm-ups are listed apart.

R62. As a lifter on a machine in pounds, I want to choose kg or lb per log, so that I enter what the machine says. Done when: switching keeps the numbers and changes only their unit.

R63. As a lifter, I want No Weight, Added and Assisted for bodyweight, so that I never type a minus. Done when: Assisted 20 kg is saved and shown as "−20 kg", and the app never asks what I weigh (D8).

R64. As a lifter, I want to swap from the form, so that a busy machine is quick to handle. Done when: a planned exercise with no log that day offers Swap Exercise, and an unplanned one offers "Instead of" with the plan's open exercises or "Nothing (extra)", saying which it will be (D18).

R65. As a lifter, I want a warning before losing changes, so that a stray swipe costs nothing. Done when: leaving a changed form by any route asks "Your changes haven’t been saved." with Discard Changes and Keep Editing, and an unchanged form just closes.

R66. As a lifter who tapped by mistake, I want to remove a log, so that a wrong one never stays. Done when: Delete Log asks first, then removes that exercise's log for that day, and the plan, card, verdicts and bricks update. For a wrong card tap the way there is Today, the exercise, Correct.

R67. As a lifter, I want to correct any past day, so that mistakes found later can be fixed. Done when: Correct opens the form for that day and says that comparisons will update.

R68. As a lifter, I want to find an exercise fast, so that adding one is easy. Done when: Add a Log lists what is left in the plan, then every exercise, narrows while I type, and offers "New Exercise" unless the name matches exactly.

R69. As a lifter, I want to add an exercise once, so that it counts correctly from then on. Done when: it needs a name, weight type and main muscle, both of the last two are suggested from the name, and a name that differs only in capitals reuses the existing exercise (D21).

R70. As a lifter, I want an exercise's meaning protected, so that old logs stay true. Done when: once it has logs, its name and weight type can't be changed anywhere and the app says why, while its main muscle still can.

### Moving a day

R71. As a lifter who missed a day, I want to move it within this week, so that the plan fits my life. Done when: today before its first log, and missed days, can go to today or a day left this week. Later days can't be moved, and the routine stays the same (D17).

R72. As a lifter, I want two days merged without doubles, so that I don't do an exercise twice. Done when: an exercise in both appears once with the higher number of sets and says why, and the full result is shown before anything is saved (D17).

R73. As a lifter, I want a moved day treated as neutral, so that it doesn't look missed. Done when: it has its own mark, links to where it went, gets no nudge and doesn't count as a planned day, and the new day is measured against the moved or merged plan (D22).

### Dashboard, Calendar, Day and Exercise

R74. As a lifter, I want three tabs, so that everything is close. Done when: Today, Dashboard and Routine are the only tabs, and Settings opens from the gear on Today (D29).

R75. As a lifter, I want to see this week first, so that I know if I'm on track. Done when: it says how many planned days are logged and shows Monday to Sunday as seven squares that open Day.

R76. As a lifter, I want a brick to show how much I did, so that a glance is enough. Done when: a day with a log is one of four steps: under a third of the planned sets, under two thirds, under all, all (D22).

R77. As a lifter, I want every kind of day told apart without color, so that it works for everyone. Done when: logged, nothing logged, rest, moved, and before my first workout each have their own shape, a key explains them, and no streak is shown anywhere (D22, D28).

R78. As a lifter, I want my year as a wall, so that I see it being built. Done when: it shows the last 12 months or a calendar year without sideways scrolling, the number of workouts, and the average per week once there are 4 weeks. A tap opens Calendar at that month.

R79. As a lifter who logs later, I want the brick laid afterwards, so that a missed log isn't held against me. Done when: logging a missed day turns its mark into a brick of the right step.

R80. As a lifter, I want my last workout and latest exercises, so that I see progress without searching. Done when: it shows the last workout with how many exercises beat last time, the four latest exercises with their verdicts, and a link to all when there are more.

R81. As a new user, I want an early Dashboard to make sense, so that it isn't discouraging. Done when: nothing logged, the first weeks ("Each day you log lays a brick.") and no routine (workouts counted, not planned days) match the design.

R82. As a lifter, I want to find one day, so that I can check or fix it. Done when: Calendar shows a month of squares with sets done, from the month of my first log to this one.

R83. As a lifter, I want one day in full, so that I can review it. Done when: it shows sets done, the muscles trained and each exercise with its verdict, and + adds a log to that day.

R84. As a lifter who forgot to log, I want to fill in a missed day, so that my log is complete. Done when: a missed day lists its plan and a tap opens the Log form for that day. A future day shows its plan and offers no way to log.

R85. As a lifter, I want one exercise next to last time, so that I see why I beat it or didn't. Done when: it shows the verdict with its reason in words, both workouts set by set with the best sets marked, warm-ups apart, the main muscle, up to five earlier times that open Day, and Correct.

R86. As a lifter, I want to see the muscles in my plan, so that I know what the day covers. Done when: on Today a planned muscle is outlined and fills from the bottom with its working sets; on Day and Exercise a trained muscle is solid; names and sets are written next to it; a swap counts for the exercise done; and extras count on Day only (D30).

R87. As a lifter, I want the figure to only report, so that it never tells me what to train. Done when: it gives no advice and isn't on the card (D30).

### Routine

R88. As a lifter, I want to paste my week the way I wrote it, so that setup takes a minute. Done when: the mockup's sample routine becomes four days with the right exercises, sets, reps, rep ranges and starting weights, and its last line, "Abs if there's time", is listed as unread. With plain rules only, "Seated row, three sets of ten" is listed as unread too.

R89. As a lifter without Apple Intelligence, I want pasting to work anyway, so that I'm not left out. Done when: plain rules read "Squat 3x5 100 kg" under a day name, the screen shows that format, and nothing else in the app is missing (D24).

R90. As a lifter with Apple Intelligence, I want freer wording understood, so that I don't have to reformat. Done when: "Seated row, three sets of ten" is read correctly, the screen says it's read on the iPhone, every number in the result appears in the pasted line as digits or as a word, and if it fails, plain rules take over and the screen says so (D24).

R91. As a lifter, I want to check the result before it counts, so that a misreading can't become my plan. Done when: each exercise shows its weight type and main muscle, both changeable; unread lines come first with their reason, and can be fixed or left out; and Save is off until no line is left over and every exercise has a main muscle (D6, D21).

R92. As a lifter, I want to change one exercise without pasting again, so that small changes are quick. Done when: tapping it in Routine changes its sets, reps, starting weight and main muscle, and its name and weight type while it has no logs (D31).

R93. As a lifter with a new program, I want to paste again, so that I can add, remove, reorder or rename. Done when: the new routine replaces the old one from the next workout: today if nothing is logged yet, otherwise tomorrow. Days already moved or merged this week keep their plan, and every log stays. An exercise with logs that is pasted under a new name becomes a new exercise without a last time, and its old logs keep the old name (D31).

R94. As a new user starting midweek, I want no missed days from before I began, so that I don't start behind. Done when: days before the first routine was saved are never shown as missed.

R95. As a lifter, I want Routine clear when empty or busy, so that I know what to do. Done when: no routine, reading, checked and Apple Intelligence failed match the design.

### Nudge

R96. As someone who forgets, I want one silent reminder, so that a missed log doesn't end the habit. Done when: on a planned day with nothing logged, one notification without sound arrives at 20:00 with the day's title and "Nothing logged today."; a tap opens Today (D23).

R97. As a lifter, I want no pointless reminders, so that I keep it on. Done when: none comes after any log that day, or on rest days, moved days or days without a plan. Deleting the day's only log before the nudge time brings it back.

R98. As an evening lifter, I want the nudge to wait for my plan, so that it isn't early. Done when: with a start time set later than the nudge time, it comes 2 hours after that start, and not at all if that is past midnight (D23).

R99. As someone who forgets the app too, I want the nudge to work without opening it, so that it helps when I need it. Done when: nudges keep coming for at least 4 weeks after the app last ran.

R100. As a new user, I want to be asked for notifications when it makes sense, so that I understand why. Done when: the first Check Routine has the nudge switch, on by default; iOS asks after Save only if it's on, or when it is first turned on in Settings; and declining turns it off.

### Settings and export

R101. As a lifter, I want to change the nudge and main unit, so that the app fits me. Done when: the nudge can be turned off or moved to another time, the main unit can be changed, and changing it alters no saved weight.

R102. As a lifter with notifications off, I want to know why there's no nudge, so that I can fix it. Done when: Settings says so and opens iOS Settings.

R103. As a lifter, I want all my logs in one file, so that they're mine to keep. Done when: Export CSV opens the iOS share sheet with "PrepLog 2027-01-14.csv", with one row per set: date, workout title, exercise, weight type, main muscle, instead of, set number, warm-up, reps, weight and unit. Assistance is negative (D25).

R104. As a lifter, I want the file to open correctly, so that I can use it anywhere. Done when: names with commas, quotes or accents survive, numbers use a decimal point, and dates are year-month-day in any region.

R105. As a lifter, I want to know when a file can't be made, so that I don't think data is lost. Done when: with no logs it says "Nothing to export yet", and a failure shows the design's text.

R106. As the maker of a tool this app uses, I want my license shown, so that its terms are met. Done when: Settings has a last row, "Licenses", with the notices of MuscleMap and react-native-body-highlighter (D30).

R133 to R135 are legal duties, added after the App Store check of 2026-12-26. They are not about voice. They are numbered after the Siri section so that the numbers in existing tickets stay valid.

R133. As a lifter, I want to read what happens to my data, so that I can trust the app. Done when: Settings has a "Privacy Policy" row above Licenses that opens a live page outside the app. The page says what is stored on the iPhone, that nothing is sent to the developer unless I write to support, that the log is in the iPhone backup and in any CSV I share, how long data is kept, and how to delete it: Delete Log, or removing the app and its backup. App Store Connect has the same link.

R134. As a lifter with a problem, I want to reach the developer, so that I can get help. Done when: Settings has a "Support" row above Licenses that opens a live page outside the app with a working contact address, and the App Store Support URL is the same page.

R135. As the developer, I want the privacy manifest to match the app, so that Apple accepts the upload. Done when: the app target contains `PrivacyInfo.xcprivacy` with no tracking, no collected data, and `UserDefaults` with reason CA92.1. Any other listed API is declared before it is used.

### Every screen

R107. As a lifter, I want my data to stay on my iPhone, so that I need no account. Done when: the app makes no network requests of its own, has no sign-in, and works in airplane mode. The log is part of the iPhone backup. iCloud sync is explicitly off for the saved log.

R108. As a lifter, I want a saved log to survive anything, so that I can rely on it. Done when: a log made from the card, right before the app is force-quit or the iPhone restarts, is there afterwards, and one that couldn't be stored is never shown as saved.

R109. As someone who needs larger text, I want every screen usable at 200% and more, so that nothing is cut off. Done when: at the largest accessibility size every screen scrolls, no action is lost, and no text is under 11 pt.

R110. As a VoiceOver user, I want everything read in words, so that I can use the whole app. Done when: every control has a label; bricks read "2 of 3 sets"; day squares in this week and Calendar read like "6 of 8 sets"; the year reads as two summaries; and the figure reads its muscles and sets (D22).

R111. As someone in a bright gym, I want readable colors in light and dark, so that I can read at a glance. Done when: the design's colors are used, text up to 17 pt has a contrast of at least 4.5:1 in both, and there is no appearance setting in the app.

R112. As a lifter in a hurry, I want targets I can hit, so that I don't mistap. Done when: every control's tap area is at least 44 × 44 pt. The year isn't made of small targets: a half-year is one.

R113. As someone with any iPhone, I want screens that fit, so that nothing is hidden. Done when: every screen works on the smallest and largest supported iPhone and on iPhone Duo, open and closed, without fixed widths. The iPhone app also opens on an iPad, and logging by hand works there.

R114. As a lifter, I want an icon I recognise, so that I find the app. Done when: it is a white brick laid on a wall on brick red, as in the design.

## Siri requirements (built last)

R115 to R132 are the only requirements about voice. No requirement above refers to one, and none may be needed to pass one above. They use the counting, plan and saving rules above, and add no other way to store or compare. If the gym test changes or drops them, only this section changes.

The phrases and replies are in design.md under "Exact wording".

R115. As a lifter with my hands full, I want to log in two steps by voice, so that I don't touch the phone. Done when: "Log a set in PrepLog" makes Siri ask "What did you do?", and my answer saves one set, or one exercise with all its sets (D1).

R116. As a lifter with AirPods in, I want to hear what was saved, so that I catch mistakes. Done when: the reply is built from the saved log, never from the sentence heard, with exercise, sets, reps, weight and unit as in the design. If saving failed, it never says "Saved".

R117. As a lifter, I want every number I say used, so that nothing is dropped. Done when: missing reps or a number left over makes Siri say what is missing and listen once more; if that fails too, nothing is saved and it points to the app (D3).

R118. As a lifter, I want weights understood the way I say them, so that totals are right. Done when: "60 each side" on a barbell or machine saves 120 and says "in total"; "30 each" on a dumbbell saves 30 each; and "bodyweight", "plus 5" and "minus 20" work for bodyweight. Without a unit, the exercise's last unit is used, or the main unit (D7, D8, D9).

R119. As a lifter, I want to leave the weight out, so that sentences stay short. Done when: today's last working set is used, otherwise last time's weight, and said back; with several weights last time, or none known, Siri asks (D10).

R120. As a lifter in a noisy gym, I want Siri to ask when unsure of the exercise, so that it never saves the wrong one. Done when: a name that fits no exercise, or more than one, is never saved without my answer.

R121. As a lifter, I want to add a new exercise by voice, so that I needn't stop. Done when: Siri asks "New exercise: machine row?" once; yes saves it, and no asks "Which exercise was it?" (D2).

R122. As a lifter, I want to confirm what the app guessed for a new exercise, so that it counts correctly. Done when: the exercise has a row "Check Weight Type and Muscle" on Today, Day and Exercise until I save it, and its weight type can still be changed until then. This is the one exception to R70 (D2).

R123. As a lifter, I want to say a set is a warm-up, so that it doesn't count. Done when: "warm-up" saves it as one and the reply says so.

R124. As a lifter, I want to swap by voice, so that a busy machine doesn't slow me. Done when: "instead of seated row" follows R17 and R18, and the reply repeats it; if the new exercise is already in the plan, nothing is saved and Siri says so (D18).

R125. As a lifter, I want to undo by voice, so that a mistake is gone at once. Done when: it removes today's most recent log, made by any route, and says what it removed; again removes the one before; with none left it says so (D4).

R126. As a lifter, I want to start by voice, now or later, so that the card appears without opening the app. Done when: "Start my workout" shows the card and says the plan and first exercise, and "I’m training today" asks for a time and then follows R36 (D14).

R127. As a lifter on a rest day, I want to be told there is no plan, so that I know how it's saved. Done when: the first log's reply adds the design's sentence about the rest day (D15).

R128. As a lifter, I want to ask about last session, this week and last weight, so that I needn't look it up. Done when: the numbers match Dashboard and Exercise for the same data, are counted by code and never by a model, and nothing logged says so (D5).

R129. As a lifter without Apple Intelligence, I want clear sentences to work, so that voice isn't only for new iPhones. Done when: every sentence in the design's wording table works with plain rules alone (D24).

R130. As a lifter, I want voice to work with the phone locked, so that it stays in my pocket. Done when: on a real, locked iPhone, a log by voice is saved and the card updates.

R131. As a lifter, I want natural variants of each phrase, so that I needn't remember one. Done when: each action has at least two English phrases, and its label is at most three words and starts with a verb.

R132. As a new user, I want to learn that voice exists, once it does, so that I can try it. Done when: from the build that includes this section, the first launch text becomes the design's full card-first text, "Tap once on your Lock Screen when it went as planned, or tell Siri what you did. PrepLog shows whether you beat last time."

## Implementation Decisions

- **One core for every route.** A workout log module holds the routine, plans, logs and all the rules above. The card, the app and later Siri call the same few actions: start, log, change, delete, move, save a routine. None of them has rules of its own.
- **The core decides what the card shows.** It returns the card's content as plain data, and the tap sends back what was shown. That makes R21 and R33 one check in one place.
- **Time comes from outside.** The core is given the current time and calendar, so midnight, the 2-hour end and week borders can be tested.
- **A training day is a calendar date**, taken from the iPhone's time zone when the workout starts. Travelling later never moves it. Weeks run Monday to Sunday.
- **The routine is kept in versions**, each with the day it takes effect. A day's plan is copied when it is started, logged, moved or merged. For any other day it is derived from the version of that time. This is what makes R11 hold for days the app never ran.
- **Main data:** exercise (name, weight type, main muscle), routine version with planned days, day plan, workout, log (exercise, instead of, order saved), set (weight, unit, reps, warm-up). Weight is stored as entered; assistance is negative.
- **Verdicts, sets done and bricks are calculated, never stored**, so a correction can't leave an old one behind.
- **The card is a Live Activity** with a scheduled start for Start Later, which needs iOS 26, the project's current minimum. Its button is an app intent that runs without opening the app.
- **The store is readable and writable while the iPhone is locked**, from the first unlock after a restart.
- **Nudges are planned ahead** as local notifications and planned again after every change to a log, plan, start time or setting.
- **Reading a routine** is one step with two readers, Apple's on-device model and plain rules, giving the same kind of result. Both go through the same check of numbers against the text.
- **Not settled here:** how the data is stored, and whether MuscleMap comes in as a package or as copied shapes. Both belong in an ADR.

Defaults chosen in this spec, where the decisions and design were silent:

| Default | Requirement |
|---|---|
| A started workout with no log ends after 2 hours | R14 |
| The summary stays 20 minutes, within the decided 15 to 30 | R38 |
| A second tap within 2 seconds saves nothing | R33 |
| A hidden card stays hidden until Show Card. The mockup brings it back on the next log | R37 |
| Exercises already in the plan aren't offered as swaps. The mockup offers them | R18 |
| Reps start empty without a plan or last time. The mockup fills in 10 | R57 |
| No nudge after midnight | R98 |
| Moved or merged days keep their plan when a new routine is pasted. The mockup replaces it | R93 |
| The columns of the CSV file | R103 |
| An empty bar can be logged as 0 | R58 |
| The first launch text leaves out "or tell Siri what you did" until Siri is built | R46, R132 |

## Testing Decisions

- **A good test** does what a person or iOS does, then checks what is saved or shown. It fails when the behaviour breaks and passes when only the internals change.
- **One main seam: the workout log module.** Tests use a store in memory and a set time, perform actions, and check the logs, the card's content and what Today, Dashboard and Exercise would show. Most requirements are proven here with Swift Testing. Siri's actions will be tested through the same seam.
- **A few screen tests** with XCUITest, on made-up data: paste and save a routine, log by hand, correct and delete, move a day, and export. They also cover the states that only a screen shows, and run at the largest text size and in dark mode.
- **The routine reader** is tested through the same module with pasted text, using the plain rules. The model's own answers vary, so only the check on its result is tested automatically.
- **Wrong data gets the most tests:** R10, R21, R33, R34, R59, R18 and R9.
- **Prior art:** none. The project has only Xcode's template tests.
- **Only a real iPhone can prove:** R30, R36, R40, R44, R108 after a restart, R96, R110 as heard, and R130. Each ticket says which of these are still to be checked.

## How each constraint in the intent is met

| Constraint | Met by |
| :--- | :--- |
| Native iPhone app, in English | All screens. The stack is Swift |
| No account and no server | R107 |
| One CSV file | R103 to R105 |
| Voice takes two steps (ADR 0001) | R115, in the Siri section only |
| Weight types and units as said (ADR 0002) | R1 to R3, R59, R70, R118 |
| Never save a guess | R10, R21, R33, R57, R58, R91, R117, R120 |
| Answers are counted from the log | R128 |
| Works without Apple Intelligence | R89, R129 |
| Follows Apple's design guidelines | R29, R43, R44, R47, R100, R109 to R113, R131 |
| The feature list is closed | Out of Scope. Licenses, Privacy Policy, Support and the privacy manifest (R106, R133 to R135) are legal duties, not features |

## Out of Scope

- Everything the intent leaves out: Apple Watch, food, progress photos, Apple Health steps, the macro cycle, drop sets, long-term charts, streaks, CSV import, volume advice on merged days, "areas to work on", and one-sentence voice logging.
- Effort, such as "2 reps left" (concern 5).
- Moving a day to another week, or moving a later day.
- An iPad layout, and languages other than English.

## Architecture impact

This is the first feature, so everything is new:

- **Containers:** the iPhone app, and the extension that draws the card.
- **On the iPhone:** Live Activities, local notifications, the on-device model where available, the share sheet and the iPhone backup. Later, Siri through App Shortcuts. No outside services.
- **Main data:** exercise, routine version, day plan, workout, log and set.
- **Key flows:** a tap on the card, logging by hand, pasting a routine, a card at a set time, and the nudge.

Run `/studio:architecture` before the planning PR.

## Open questions from the intent

1. **Can voice be the main way to log?** Answered for version 1: no, the card comes first (owner, 2026-12-26). The gym test now decides only what happens to the Siri section.
2. **Is one-sentence logging available on the owner's iPhone?** Carried forward. Nothing in version 1 depends on it.
3. **Is the name PrepLog free?** Carried forward as concern 8.

## Areas of concern

The owner accepted all nine proposals on 2026-12-26. What still has to be checked, such as the locked iPhone in concern 1 and the name in concern 8, stays open until it is done.

1. **The card's button needs an unlocked iPhone.** The intent promises one tap "with the phone locked". Apple says buttons in a Live Activity do nothing until the person has unlocked the device ([source](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities), read 2026-12-26). In practice that should mean Face ID has to see you, without leaving the Lock Screen, but nobody has checked. With the card first, this is the biggest risk in the spec. *Proposal:* keep R30 as written, and try it before the first card ticket. Steps 4 and 5 under "At home" in the `rep-log-spike` README cover this and the card at a set time. If tapping turns out to be awkward, stop and look at the design again.
2. **Undoing a wrong tap takes several steps.** The card has one button, so without Siri the way back is Today, the exercise, Correct, Delete Log. *Proposal:* accept this for version 1, with R33 to prevent double taps. The owner's own use will show whether it's enough.
3. **No design for "Live Activities are off".** The card is the main way to log, and iOS lets people turn it off. *Proposal:* a note on Today in the style of the notifications warning: "The card can’t appear until you allow Live Activities for PrepLog in iOS Settings.", with Open iOS Settings. If iOS refuses for another reason: "The card couldn’t start. You can still log here."
4. **The Log form can't show mixed sets.** The mockup has one unit and one bodyweight choice for the whole form, so saving pull-ups done at bodyweight and then with assistance would change them. *Proposal:* when sets differ, each row shows its own unit or kind and neither control has a selection. Choosing one applies it to all sets, as a normal change.
5. **Effort has no place in the design.** D20 calls it optional, but no screen or reply shows it. *Proposal:* leave it out of version 1. A spoken "2 left" is then a number left over, and Siri asks again.
6. **Without Siri, two promises wait.** Logging in my own words and asking about training exist only by voice. *Proposal:* accept it. Version 1 is usable at the gym without them, and Dashboard and Exercise show the same facts.
7. **When the 4-week trial starts.** D26 runs it on the build that ships. *Proposal:* use the app from the first card ticket, but count the 4 weeks from the build that has everything version 1 will ship with. If the gym test drops Siri from version 1, that is the build without it. The share of planned days comes from the Dashboard and Calendar, because the CSV file holds only logs and so can't show missed days.
8. **The name isn't cleared.** The trademark check must come before the first upload, because the bundle ID can't change after that. *Proposal:* do it before the first upload, TestFlight included. It blocks no ticket.
9. **Two approved texts mention voice before it exists.** The first launch text is handled by R46 and R132. The other is in the mockup, where Settings explains the main unit as "Used when you don’t say a unit." *Proposal:* "Used for exercises you haven’t logged before. Set from your iPhone’s region. Weights already logged keep their unit."
10. **No screen for a log that can't be opened.** Added with the architecture, after the owner accepted the nine above, so not decided yet. The app must say so and never start an empty log in its place, but there is no screen or text for it. *Proposal:* one full screen with the reason and what to do next. Design it before release. It blocks no early ticket.

## Further Notes

- A good first ticket is the smallest thing usable at the gym: a routine, logging by hand, and what was saved. The card comes next, once concern 1 is checked.
- Apple keeps a card up for at most 8 hours, plus up to 4 on the Lock Screen after that ([source](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities), read 2026-12-26). That is why R34 exists.
- Colors, type sizes, the muscle shapes per main muscle and the icon are in design.md under "Look" and aren't repeated here.
