# Design: Workout logging

From: [intent.md](intent.md). Mockup: [mockup.html](mockup.html), open it in a browser. Status: approved by the owner, 2026-12-26.

Numbers in brackets are decisions in [decisions.md](decisions.md). Terms are in [GLOSSARY.md](../../GLOSSARY.md). Buttons use Apple's title case, so decision 13's "Add weight" reads "Add Weight" on screen.

The [gym test](gym-test.md) hasn't been run, so this design works whether voice or the card comes first. See [Voice or card first](#voice-or-card-first).

The bar outside the phone (screens, voice or card first, light, dark, text size) belongs to the mockup, not the app.

## Screens and how they connect

```mermaid
flowchart LR
  subgraph Outside["Without opening the app"]
    Siri
    Card["Card: Lock Screen and Dynamic Island"]
    Nudge
  end
  Icon["App icon"] --> First["First launch"] --> Paste["Paste Routine"]
  Icon --> Today
  Siri -->|logs, updates| Card
  Card -->|tap the card| Form["Log form"]
  Card -->|plan done, or no plan| Today
  Nudge --> Today
  Today --> Form
  Today --> Pick["Add a Log"] --> Form
  Today --> Move["Move Day"]
  Today --> Later["Start Later"]
  Today --> Settings --> Export["Export CSV"]
  Today -->|exercise done| Exercise
  Form --> Swap["Swap Exercise"] --> Form
  Dashboard --> Calendar --> Day --> Exercise
  Dashboard --> Day
  Day -->|missed exercise| Form
  Dashboard --> Exercises --> Exercise
  Dashboard --> Exercise
  Exercise -->|earlier times| Day
  Day --> Pick
  Exercise -->|Correct| Form
  Routine --> Paste --> Check["Check Routine"] --> Routine
```

Three tabs: **Today**, **Dashboard**, **Routine**. Settings opens from the gear on Today.

## Card

- **For:** log the next exercise with one tap, phone locked.
- **Shows:** the exercise and its place in the plan ("1 of 6"), then in the largest text exactly what the button will save (11), one brick per planned set, and what was done last time. After a log, the last line says what was saved, until the next change.
- **Next exercise:** a partly logged one first, otherwise the first one with nothing logged.
- **Actions:** one button, "Done as Planned", or "Add Weight" when no weight is known (13). Tapping anywhere else opens the Log form for that exercise.
- **Appears:** on Start Workout, on the first log (15), or at the time set in Start Later, with an alert (14). "Hide Card" and "Show Card" are in the More menu on Today.
- **Goes away:** 15 to 30 minutes after the plan is done (16), when the workout ends 2 hours after the last log (or the next time iOS runs the app), or with Hide Card.
- **States:**
  - Partly logged: the big line holds only the missing sets (12).
  - Workout without a plan: the last log, how many exercises so far, no button.
  - Plan done: sets done and how many exercises beat last time, no button (16).
  - Dimmed display: outlines instead of filled shapes, same text.
- **Dynamic Island:** compact shows the place in the plan and the next weight ("2/6", "60 kg"), or "Add" without a weight. Without a plan it shows the number of exercises and the last weight. Minimal shows only the place. Expanded has the same content and button as the card, without the "last time" line.
- **Long text:** never taller than 160 pt. Long set lists get smaller, a long saved line drops the word "Saved", and at large text sizes the "last time" line goes first. The button always stays.

## Siri

- **For:** log, undo and ask by voice, in two steps (1).
- **Actions:** the phrases are in [Exact wording](#exact-wording). Every reply repeats what was saved or removed.
- **States:** no weight known (10), several weights last time (10), new exercise (2), numbers left over (3), rest day (15), nothing logged (5).
- **Not understood:** Siri says what is missing and listens once more. If that fails too, nothing is saved and it points to the app (3, 24).

## Nudge

- **For:** one silent reminder on a planned day with nothing logged (23).
- **Actions:** a tap opens Today.

## First launch

- **For:** see what the app does, then paste a routine.
- **Shows:** a real card as the example, one headline, one sentence.
- **Actions:** "Paste Routine", or "Not Now", which opens an empty Today. No permission and no unit question here (9).

## Today

- **For:** see the plan and where I am in it.
- **Shows:** sets done out of planned, a tip about logging without the app (it can be closed), the muscle figure, one row per exercise, extras, and missed days of this week until the workout starts.
- **Rows:** a finished exercise opens Exercise; any other opens the Log form.
- **Actions:** Start Workout; + for Add a Log; More for "Move or Merge Day…" and "Start Later…" before the first log, or hiding and showing the card.
- **States:** before starting, start time set ("Starts at 18:30"), halfway, plan done, rest day (what's next, and missed days to move), workout without a plan, no routine yet.
- An exercise Siri added has a row under it, "Check Weight Type and Muscle" (2).

## Log form

- **For:** enter or correct the sets of one exercise.
- **Shows:** working sets and warm-ups apart (20), each with weight and reps. A new log is filled in from the plan and last time, and says so.
- **Actions:** Save, Cancel, Add Set, Add Warm-up, turn a set into a warm-up or back, delete a set, kg or lb. Swap Exercise for a planned exercise with no log yet; "Instead of" for one that isn't planned (18). Bodyweight has No Weight, Added and Assisted (8).
- **Steps:** weight goes up or down by 2.5 kg, 2 kg for a dumbbell, or 5 lb.
- **States:** Save stays off until every set has reps and a weight. Leaving with changes asks first. Delete Log asks first. An old log says that comparisons will update.

## Add a Log

- **For:** find an exercise, or add a new one.
- **Shows:** what is left in the plan, then every exercise, narrowed while typing. "New Exercise" asks for the name, weight type and main muscle.

## Move Day

- **For:** move a day, or merge it into another, this week only (17).
- **Shows:** today and the days left this week, and the resulting plan before anything is saved. An exercise in both days appears once and says why.
- **Can be moved:** today before its first log, and missed days.

## Dashboard

- **For:** see how often I train and whether I beat last time.
- **Shows, in order:**
  1. This week: planned days logged, and seven day squares.
  2. The workout grid (22) over the last 12 months or one calendar year: number of workouts, and the average per week once there are 4 weeks.
  3. The last workout.
  4. The four latest exercises against last time, and a link to all.
- **Actions:** a day square opens Day. A tap in the year opens Calendar at that month. VoiceOver reads each day square in words (22); for the year, see open question 5.
- **States:** nothing logged yet, first week ("Each day you log lays a brick."), no routine (counts workouts instead of planned days).

## Calendar

- **For:** find one day.
- **Shows:** one month of day squares with sets done, from the first month with a log to this one.

## Day

- **For:** see, complete or correct one day.
- **Shows:** sets done, the muscles trained, and each exercise against last time.
- **Actions:** tap an exercise to open Exercise, or + for Add a Log.
- **States:** a missed day lists its exercises, and a tap logs one afterwards. A moved day links to where it went. **A future day shows its plan, and nothing can be logged on it.**

## Exercise

- **For:** one exercise against last time (19).
- **Shows:** the verdict and its reason in words, a table of both workouts with the best sets marked, the main muscle, and up to five earlier times.
- **Actions:** "Correct" opens the Log form.
- **States:** beat, same, below, and first time (no verdict).

## Routine, Paste Routine and Check Routine

- **For:** paste the week once, and check what the app made of it.
- **Shows:** the week by day. Check Routine shows each exercise with its weight type and main muscle (6, 21). Lines that couldn't be read come first.
- **Actions:** in Check Routine, correct a line or leave it out. Save stays off until no line is left over and every exercise has a main muscle. In Routine, tap an exercise to change its name, plan or starting weight.
- **States:** no routine, reading, checked, Apple Intelligence failed (plain rules take over and say so), no Apple Intelligence (24).
- Once an exercise has logs, its weight type and name are fixed.
- A changed routine starts with the next workout. Old days keep their plan (22).
- The first check has the nudge switch. If it is on, iOS asks for permission after Save, not at launch.

## Settings and Export CSV

- **For:** the nudge and its time (23), the main unit (9), one CSV file (25).
- **States:** notifications off in iOS (says so and opens iOS Settings), nothing to export yet, export failed.

## Voice or card first

The gym test decides. Only these texts differ; the screens, the card and Siri stay the same.

| Where | Voice first | Card first |
|---|---|---|
| First launch, headline | Tell Siri what you did | Log with one tap |
| First launch, text | Or tap once on your Lock Screen when it went as planned. PrepLog shows whether you beat last time. | Tap once on your Lock Screen when it went as planned, or tell Siri what you did. PrepLog shows whether you beat last time. |
| Today, tip | Tell Siri “Log a set in PrepLog” | On your Lock Screen, tap the button if it went as planned. Tap the card to change it. |

## Choices

| Part | Options | Chosen | Why |
|---|---|---|---|
| Card | A: plan first. B: what to beat first | A | The largest text is what one tap saves, so a wrong number is seen before the tap |
| Dashboard | A: this week, then the year. B: one month, year behind a link | A | The year shows how often I train at a glance, and this week stays big enough to tap |
| Color | Brick, plate yellow, green, purple | Brick | Each workout lays a brick: the same shape is in the icon, the grid and the set marks |

Settled in the design, because the decisions don't cover it:

- **Grid steps:** under a third of the planned sets, under two thirds, under all, all.
- **Muscle figure:** front and back, on Today, Day and Exercise. A planned muscle is outlined and fills from the bottom as its working sets are logged. A trained muscle is solid. The names and sets are always written next to it. It is not on the card, and it never says what to train.
- **Swaps in the figure** count for the exercise really done. **Extras** count on Day, not in today's plan.

## Exact wording

What Siri says is built from the saved log, never from the sentence that was heard.

| Case | You say | Siri says |
|---|---|---|
| Log | Log a set in PrepLog | What did you do? |
| Saved | Bench press, 1 set of 8 at 80 kilos | Saved. Bench press, 1 set of 8 at 80 kilos. |
| Saved, each side (7) | Bench press, 3 sets of 10 at 60 each side | Saved. Bench press, 3 sets of 10 at 120 kilos in total. |
| Saved, dumbbell (7) | Incline dumbbell press, 3 sets of 10 at 30 each | Saved. Incline dumbbell press, 3 sets of 10 at 30 kilos each. |
| No weight said (10) | Seated row, 3 sets of 10 | Saved. Seated row, 3 sets of 10 at 60 kilos, the same weight as last time. |
| No weight known (10) | Cable fly, 3 sets of 12 | What weight for cable fly? |
| Several weights last time (10) | Lat pulldown, no weight | Lat pulldown was at 70 and 65 kilos last time. What weight today? |
| New exercise (2) | Machine row, 3 sets of 10 at 50 kilos | New exercise: machine row? |
| New exercise, answer is no | No | Which exercise was it? |
| Swap (18) | …, instead of seated row | Saved. Machine row, 3 sets of 10 at 50 kilos, instead of seated row. |
| Reps missing (3) | Bench press, a trap at 80 | I got bench press and 80, but no reps. Say it like: 1 set of 8 at 80 kilos. |
| Number left over, second try (3) | Bench press, 8 at 80, 3 | I couldn’t place the 3. Nothing was saved. You can add it in the app. |
| Undo (4) | Undo that in PrepLog | Removed seated row, 1 set of 10 at 60 kilos. |
| Nothing to undo | Undo that in PrepLog | There’s nothing left to undo today. |
| Start | Start my workout in PrepLog | Chest and back, 6 exercises. First up: bench press, 3 sets of 10 at 80 kilos. |
| Start later (14) | I’m training today in PrepLog | What time? Then: Chest and back at 18:30. |
| Rest day (15) | Dumbbell curl, 1 set of 12 at 14 kilos | Saved. Dumbbell curl, 1 set of 12 at 14 kilos each. Today is a rest day, so this workout has no plan. |
| Last workout (5) | What did I do last time in PrepLog? | Legs on Monday, 11 of 13 sets. |
| This week (5) | What did I train this week in PrepLog? | 1 workout this week: legs on Monday. |
| Last weight (5) | What was my last weight in PrepLog? | For which exercise? Then: Bench press, 3 sets of 10, 10 and 8 at 80 kilos, last Thursday. |
| Nothing logged (5) | The same three questions | Nothing is logged yet. / Nothing is logged this week. / Nothing is logged for cable fly yet. |

Bodyweight is spoken as "at bodyweight", "with 5 kilos added" or "with 20 kilos of assistance", and written as "bodyweight", "+5 kg" or "−20 kg".

| Where | Text |
|---|---|
| Nudge (23) | **Chest and back** Nothing logged today. |
| Card, saved | Saved bench press, 3 × 10 at 80 kg |
| Card, plan done | Chest and back: done. 19 of 19 sets. Beat last time on 2 of 5 exercises |
| Verdicts (19) | Beat last time, Same as last time, Below last time, First time |
| Today, no routine | No routine yet. Paste your weekly routine to see each day’s plan here. You can also log without one. |
| Dashboard, empty | Nothing logged yet. After your first workout, each day gets a brick here and each exercise is compared with last time. |
| Unsaved changes | Your changes haven’t been saved. Discard Changes, Keep Editing |
| Apple Intelligence failed | Apple Intelligence couldn’t read this, so PrepLog used its own simple rules. Lines it isn’t sure about are listed first. |
| A line that can't be read | No sets and reps found. Add Sets and Reps, Leave Out |
| Notifications off | The nudge can’t appear until you allow notifications for PrepLog in iOS Settings. |
| Export failed | Couldn’t Make the File. This iPhone is out of space. Free up some space, then export again. Every log is still saved. |

## Look

- **Direction:** Apple's own iPhone look, following its Human Interface Guidelines. It is used mid-workout, often at a glance, so it should feel like part of the phone and put sets and weights first.
- **The one memorable thing:** each workout lays a brick. The same brick is a set on the card, a day in the year, and the app icon. Everything around it stays plain.
- **Type:** the iPhone's own typeface (SF Pro), so it follows the owner's text size and stays readable on the Lock Screen. Titles are 34 pt, the plan on the card 28, headings 20 to 22, text 17, and details 13 to 15. Nothing is under 11.
- **Colors:** system backgrounds and main text color. Brick is the app's own color, with a warning color that goes with it:

| Use | Light | Dark |
|---|---|---|
| Tint: links, symbols, trained muscles | `#a83a0c` | `#ff9d75` |
| Filled buttons, with white text | `#b8420f` | `#c04a16` |
| Soft background | `#fbe9e1` | `#43230f`, in sheets `#54301c` |
| Warning, text on background | `#6b4a00` on `#fff3cf` | `#ffd166` on `#3a2e0c` |
| Grid, fewest sets to all | `#e08e68` `#cf6c3c` `#a83a0c` `#571d07` | `#7f3a1b` `#b9562a` `#f28a58` `#ffd0b8` |

- **Secondary text and red:** the mockup uses `#5f5f66` and `#c4001d` in light, `#a6a6ae` (in sheets `#b4b4bc`) and `#ff8a80` in dark, to stay at 4.5:1 or more. Use the system's own only where they reach that.
- The Dynamic Island is always black, so it uses the dark tint and button.
- **Grid:** a brick is a day with logs, darker (lighter in dark mode) with more sets done. An outline is a missed day. Rest and moved days have their own shapes, so color is never the only sign.
- **Icon:** a white brick laid on a wall, on `#b8420f`.
- **Muscle figure:** MuscleMap's male front and back shapes, unchanged. The parts colored for each main muscle, by MuscleMap's names:

| Main muscle | Colored | Main muscle | Colored |
|---|---|---|---|
| Chest | chest | Quads | quadriceps |
| Back | upperBack, rotatorCuff | Hamstrings | hamstring, adductors |
| Shoulders | deltoids | Glutes | gluteal |
| Biceps | biceps | Calves | calves |
| Triceps | triceps | Abs | abs |

Back has no single shape there, so Deadlift doesn't color the lower back.

## Left to the build

- Exact spacing, animation, and the real SF Symbols. The mockup draws stand-ins.
- Standard iOS time pickers instead of the mockup's half-hour lists.
- Text at 200% and more with real Dynamic Type. In the mockup, titles and buttons in the top bar keep their size and long titles wrap.
- VoiceOver on a real iPhone. The labels are written, but nobody has heard them yet.
- The Lock Screen card, Siri and the nudge on a real iPhone.
- If the nudge is first turned on in Settings, iOS asks for permission then.
- MuscleMap as a package, or its shapes copied in: an ADR. Either way the app has to show two MIT notices, MuscleMap's and react-native-body-highlighter's, where the shapes first appeared. Both are in `mockup.html`.
- The final app icon.

## Open questions

1. **Voice or card first?** The gym test decides, and the spec waits for it.
2. **What comes out for the muscle figure?** The intent closes the feature list: adding one means taking one out. The figure is new. The Dashboard mostly shows what decisions 19 and 22 already ask for, plus the average per week. Before the spec, the owner names what comes out or allows both as an exception, and `intent.md` and `decisions.md` say so.
3. **Is pasting again enough to change the week?** Exercises can be edited one by one, but adding, removing or reordering them, or renaming a day, means pasting the routine again.
4. **Should a later day this week move too?** Only today and missed days can be moved now.
5. **Does VoiceOver read all 365 days of the year view?** Decision 22 says it reads each day in words. The mockup does that for this week and in Calendar, but reads the year as two summaries ("16 workouts"), each opening its last month. Suggested: keep it so, and add that to decision 22.

`GLOSSARY.md` needs two small updates with the spec: "Dashboard" is missing, and the workout grid is described as one square per day, while the year view draws bricks.
