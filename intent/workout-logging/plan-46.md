# Log by hand and see what was saved: implementation plan (#46)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans, inline (the studio's default). Steps use `- [ ]`.

**Goal:** I tap an exercise on Today, enter the sets I did, save, and see them on Today.

**Architecture:** `WorkoutLog` gets one new action, `saveLog`, which only ever adds. The Log form's rules live in a plain struct, `LogDraft`, so they are tested without a screen. Today shows a `TrainingDay`: the day's plan with what is logged against it.

**Stack:** Swift, SwiftUI, SwiftData, Swift Testing, XCUITest. iOS 26.0 minimum, no packages.

**Spec:** `spec.md`, `design.md` and `mockup.html` in this folder, `docs/architecture.md`, ADR 0002, 0003 and 0005.

| Requirement | In #46 | Left for |
|---|---|---|
| R1, R16, R48, R57, R58, R63 | Finished | |
| R107 | Checked again: no network code | |
| R2 | A set keeps its unit | #32 |
| R56 | Opening an exercise shows its saved sets | #15 |
| R70 | Pasting can't change the weight type of a logged exercise | #28 |
| R93 | Pasting after today's first log starts tomorrow | #28 |

## Is the data model right?

V1 is final from the first real log, so I checked it against every later ticket. **Nothing needs to change.**

| Later need | Where V1 keeps it |
|---|---|
| Workout end, past midnight (R12 to R15, R40) | `Workout.day`, `startsAt`, `Log.savedAt`. The end is calculated |
| Start Later (R36, R50) | `Workout.startsAt` in the future, without logs |
| Hide Card (R37) | `Workout.cardHidden` |
| Swap and extra (R17 to R19) | `Log.insteadOf`. An extra has none and isn't in the plan |
| Rest day or no routine (R20) | `Workout` without a `Plan` |
| Warm-ups, pounds, mixed sets (R8, R59, R61, R62) | `warmUp`, `unitRaw` and signed `weight`, on every set |
| Last time, verdicts, bricks (R4 to R7, R76) | Calculated from sets and the day's `Plan` |
| Undo (R125), card's double tap (R33) | `Log.order` and `savedAt` |
| Move and merge (R71 to R73) | `Plan.movedOrMerged`, `movedTo`. A plan can exist without a workout |
| Earlier days (R84) | `startsAt` empty |
| Old days keep their plan (R11) | `RoutineVersion.startsOn`, and `Plan` once a day has begun |
| CSV columns (R103) | All there |
| Siri's "still to be checked" (R122) | A new optional field, which is a simple migration |

**Guard for later (Task 6):** a saved file with made-up logs goes into the tests, and today's app must read all of it. If somebody edits V1 instead of adding V2, or an iOS update breaks old files, CI fails instead of your log.

## Choices I made

1. **Saved sets are shown but can't be changed yet.** Reopening an exercise lists what is saved, with the missing sets below it to fill in. Save only adds those, as a new log. Correcting and deleting is #14, so **a typo in a real log stays until #14**.
2. Missing sets of a half-done exercise start at the weight of today's last set (D10), not the starting weight.
3. A bodyweight exercise without a starting weight opens with none of No Weight, Added or Assisted chosen, and Save off. The mockup picks No Weight, but R57 says unknown stays empty.
4. A log goes to the day the form was opened for, even if midnight passes before Save.
5. A finished exercise shows a check mark and "Done", and opens the same form. Its verdict and the Exercise screen are #13.
6. The exercise's name is a title in the list, not in the top bar, because iOS cuts long titles off at large text sizes (as in #7).

**Not here:** kg/lb switch and warm-ups (#12), last time's weight (#8), a warning before losing changes (#14), rest-day logs (#15), staying on the same workout after midnight (#11). Until #11, Today moves to the next day at midnight.

**New texts, for your approval** (the rest is from the mockup):
- "Filled in from your plan. Nothing is saved until you tap Save."
- "Choose No Weight, Added or Assisted."
- "Use whole reps, 1 or more."
- "Added weight must be above 0." and "Assistance must be above 0."
- "Couldn’t Save Your Log. Nothing was saved. Everything you entered is still here."
- "Couldn’t Show Your Log. It was saved, but PrepLog couldn’t read it back. Close PrepLog and open it again."
- Routine, when it starts later: "Starts Friday 15 January. Repeats every week."

## Global constraints

- Only `WorkoutLog`, `LogStore` and `LaunchOptions` import SwiftData. Screens get plain structs.
- Every record is inserted and linked to its parent explicitly. A fresh context per action, one `save` (ADR 0005).
- V1's models don't change. Existing tests on `main` aren't edited; new tests go in new files.
- Unlogged rows on Today keep their VoiceOver label, such as "Pull-up, 3 sets of 8, no weight yet, 0 of 3 sets".
- Tap areas at least 44 × 44 pt, no fixed widths, no text under 11 pt, colors from the asset catalog.
- No network code. New files are found by folder; don't edit `project.pbxproj`.

## Review focus

Inputs the spec doesn't spell out that are most likely to bite:

1. A fast double tap on Save must save once (Task 5).
2. Typing "80" passes through "8": the filled sets must end at 80 (Task 3).
3. Correcting one set afterwards must not change the others (Task 3).
4. Midnight passes while the form is open (Task 1).
5. Fix Line renames a line to an exercise that has logs: its weight type must follow (Task 2).

## Files

```
PrepLog/WorkoutLog/TrainingDay.swift     new: WorkoutSet, DayExercise, TrainingDay
PrepLog/WorkoutLog/WorkoutLog.swift      saveLog, trainingDay(on:), plan copy, R70 and R93 in saveRoutine
PrepLog/WorkoutLog/Routine.swift         KnownExercise.hasLogs
PrepLog/WorkoutLog/LogSchema.swift       comment only: V1 is final
PrepLog/RoutineReader/RoutineDraft.swift, LineCorrection.swift   weight type lock
PrepLog/Screens/LogDraft.swift           new: the form's rules
PrepLog/Screens/LogFormView.swift        new
PrepLog/Screens/LoggedText.swift         new: "10, 10, 8 at 80 kg", and as spoken
PrepLog/Screens/SaveFailure.swift        moved out of CheckRoutineView, shared
PrepLog/Screens/TodayView, RootView, RoutineView, CheckRoutineView, LineCorrectionView, StepperField
PrepLog/LaunchOptions.swift, PrepLogApp.swift   DEBUG only: PREPLOG_ROUTINE fills in a routine, so UI tests skip typing
PrepLogTests/  SaveLogTests, WeightTypeLockTests, LogDraftTests, LoggedTextTests, FirstVersionTests, Fixtures/first-version.store
PrepLogUITests/LogFlowUITests.swift
docs/architecture.md
```

## Tasks

Each task is red, green, `scripts/ios.sh lint`, commit. Unit tests run with `-only-testing:PrepLogTests/<Suite>`. Suites are `@MainActor` and use `TestClock` (Thursday 14 January 2027, 17:42) and real files, reopened to check what was written.

### Task 1: Save a log (R10, R11, R12, R16, R58)

**Produces:**
```swift
struct WorkoutSet: Hashable { var reps: Int; var weight: Weight; var isWarmUp = false }
struct DayExercise: Hashable { let planned: RoutineExercise; let saved: [WorkoutSet]   // in the order saved
    var done: Int; var isDone: Bool }                                                  // done: working sets, at most planned.sets
struct TrainingDay: Hashable { let day: Day; let title: String; let exercises: [DayExercise]
    var hasLogs: Bool; var setsDone: Int; var setsPlanned: Int; var isDone: Bool }
extension WorkoutLog {
    func trainingDay(on day: Day) -> TrainingDay?                                      // nil without a plan
    func saveLog(_ sets: [WorkoutSet], of name: String, on day: Day) throws }
```
`plan(on:)` returns the day's own copy once there is one.

- [ ] `SaveLogTests`:
  - `theFirstLogCreatesTheWorkoutAndItsOwnPlan`: reopened, there is one `Workout` (day 20270114, `startsAt` 17:42), one `Plan` with new `PlannedExercise` records in order (the routine keeps its own), and one `Log` (order 0, `savedAt` 17:42) with its sets, every link checked.
  - `aSecondLogJoinsTheSameWorkout`: still one workout and one plan, order 1, `startsAt` unchanged.
  - `twoOfThreeIsNotDone`: 2 sets give `done == 2`, not done. The third, in a second log, makes it done. A fourth keeps `done == 3`, and `saved` has 4.
  - `warmUpsDoNotCount`: a warm-up is in `saved` but not in `done`.
  - `weightsKeepTheirUnitAndSign`: 100 lb, −20 kg, 0 and 82.5 kg come back unchanged.
  - `aLogGoesToTheDayItWasOpenedFor`: the clock is at 00:05 on the 15th and the log is for the 14th. It is in the 14th's workout, `startsAt` is empty, and the 15th has nothing.
  - `aFailedSaveWritesNothing`: throws `couldNotSave`; `trainingDay` and the reopened file are as before.
  - `refusesWhatMustNeverBeSaved`: no sets, 0 reps, 0 on a dumbbell, −20 on a barbell, an exercise that isn't in the plan. All throw `invalid`, and there is no workout afterwards.
- [ ] Implement. `order` is the highest plus 1. `startsAt` is now when `day` is today, otherwise nil. After a save, only that day is read again.
- [ ] Measure opening a file with 5 years of logs (about 20,000 sets), once, not as a test. Above 0.3 s, prefetch the links. Put the number in the PR.
- [ ] Commit `feat: save a log with its workout and plan`.

### Task 2: Pasting again after a log (R70, R93, both started)

**Produces:** `KnownExercise.hasLogs` (default false), `DraftKind.isWeightTypeFixed` (default false).

- [ ] `WeightTypeLockTests`:
  - After a log, `saveRoutine` starts on the 15th. Today keeps its plan and sets, and the 21st has the new plan. A second paste replaces only the first.
  - Without a log today, it still starts today.
  - `saveRoutine` with another weight type for a logged exercise throws `invalid` and writes nothing. Another main muscle is fine.
  - In `RoutineDraft`, `setWeightType` does nothing for a logged exercise.
  - In `LineCorrection`, renaming to a logged exercise takes its weight type, even after another type was picked by hand.
- [ ] Implement. Check Routine shows the type as text instead of a menu, and its summary adds "Exercises with logs keep their weight type." Fix Line does the same, with "The weight type is fixed once an exercise has logs, because changing it would change what those logs mean. To count it differently, add it as a new exercise."
- [ ] Routine shows its start day when that is later than today. Commit `feat: keep today and logged exercises when pasting again`.

### Task 3: The rules of the Log form (R57, R58, R63)

**Produces:**
```swift
enum BodyweightKind: CaseIterable { case none, added, assisted; var name: String }   // No Weight, Added, Assisted
struct LogDraft { struct Row: Identifiable { let id: Int; var weight: String; var reps: String }
    init(_ exercise: DayExercise, mainUnit: WeightUnit, locale: Locale = .current)
    let unit: WeightUnit; private(set) var rows: [Row]; var kind: BodyweightKind?
    mutating func setWeight(_: String, of id: Int); mutating func setReps(_: String, of id: Int)
    mutating func stepWeight(of id: Int, by: Int);  mutating func stepReps(of id: Int, by: Int)
    mutating func addSet(); mutating func deleteSet(_ id: Int)
    var problem: String?; var sets: [WorkoutSet]? }                                  // nil until complete. Save is on when it isn't
```

- [ ] `LogDraftTests`:
  - 3 × 8–12 at 60 kg opens with three rows of 60 and 8. Without a weight, the weights are empty and `sets` is nil.
  - Typing "8", "80" in row 1 fills all three with 80. Changing row 3 to 75, then row 1 to 82.5, changes nothing else. A row that already had a weight is never filled.
  - 2 of 3 saved at 85 opens with one row at 85. 3 of 3 opens with none, and Add Set gives one.
  - Add Set copies the row above it. Deleting every row makes `sets` nil.
  - Barbell: empty isn't 0, "0" is allowed. Dumbbell: "0" isn't. "82,5" and "82.5" both give 8250. "1.234" and "abc" block and explain.
  - Reps: "", "0", "8.5" and "1000" block.
  - Bodyweight: −20 kg opens as Assisted, 20. 0 opens as No Weight. No starting weight opens with no kind, and blocks. Assisted 20 gives −2000, Added 5 gives 500, No Weight gives 0. Added "0", "-5" and "+5" block.
  - Steps follow `Weight.step`: from empty, + gives 2.5. A step never goes to a weight that can't be saved.
- [ ] Implement. Only the row being edited fills others, and only those that were empty when that edit began. Any other change ends it. Commit `feat: add the rules of the log form`.

### Task 4: What was logged, in words (R1)

**Produces:** `setsText(_ sets: [WorkoutSet], as: WeightType, locale: Locale = .current) -> String` and `spokenSetsText(_:as:locale:)`, as `show` and `say` in the mockup.

- [ ] `LoggedTextTests`: "3 × 10 at 80 kg", "10, 10, 8 at 80 kg", "2 × 10 at 80 kg, then 1 × 8 at 75 kg", "3 × 8, bodyweight", "3 × 8 at −20 kg", "3 × 12 at 30 kg each". Spoken: "3 sets of 10, 10 and 8 at 80 kg", "3 sets of 8 at bodyweight", "3 sets of 8 with 20 kg of assistance".
- [ ] Implement, commit `feat: put logged sets into words`.

### Task 5: The Log form and Today (R1, R16, R48, R57, R58, R63)

- [ ] Read Apple's current pages on sheets, steppers and segmented controls.
- [ ] Failing `LogFlowUITests`, both starting from `PREPLOG_ROUTINE`:
  - `testLogTwoOfThreeAndFindThemAfterAForceQuit`: open Bench press, delete a set, **double-tap** Save. Today reads "2 of 3 sets logged" and the total counts 2. Terminate, relaunch with `PREPLOG_FAIL_SAVES`: still there. Open it, change the last set, Save: the message appears, and what was entered is still in the form.
  - `testTheLogFormAtTheLargestTextSizeInDarkMode`: log all sets of one exercise, reach Add Set and Save, see "Done". Pictures of the form and Today. Apple's audit runs on both screens, with the same two checks left out as in #7.
- [ ] **Log form:** a sheet with Cancel and Save. Title and plan ("3 × 8–12 at 60 kg"), saved sets as text, then Working Sets. Each row has a set number that opens a menu with Delete Set, a weight and a reps `StepperField`, with the unit inside. Add Set below. Bodyweight has its three choices on top. The footer explains the weight type:
  - "Total weight, plates only. 40 on each side is 80."
  - "The weight of one dumbbell."
  - "Never includes what you weigh."
- [ ] Rows fit on one line where there is room, and stack where there isn't. The field's ideal width is set, so typing can't change the layout. VoiceOver: "Set 1 weight", "More set 1 weight", "Set 1, options".
- [ ] After a save, or a save that can't be read back, Save does nothing more.
- [ ] **Today:** "2 of 19 sets" once something is logged, and "Plan done" at the end. Rows open the form and show what was logged, with their bricks. The sheet hangs on the screen, not on the list, so midnight can't close it.
- [ ] Commit `feat: log an exercise by hand from Today`.

### Task 6: Freeze V1

- [ ] `FirstVersionTests.aFileFromTheFirstVersionStillOpens`: copy `Fixtures/first-version.store` to a temporary folder, open it with `WorkoutLog`, and check the routine, a day with two logs, and every field of a swap with a warm-up, pounds and assistance. All made-up data, written once by the app's own code.
- [ ] Prove that it works: add a field to V1 temporarily, see the test fail, take it out again.
- [ ] Update the comment in `LogSchema.swift` and `docs/architecture.md` ("Logging by hand", "One path for saving", and what's still planned). Commit `test: keep files from the first version readable`.

### Task 7: Verify, review and open the PR

- [ ] In the simulator, compare Today and the form with the mockup (t1, t4, l1, l2, l5), in light, dark and the largest text size, on iPhone 17e and iPhone Duo. Read the VoiceOver labels with `inspect`. Search for network code.
- [ ] `/code-review`, fix the real findings. Then `studio:spec-reviewer` on #46, fix gaps.
- [ ] `scripts/ios.sh build`, `lint` and `test`, with the real output in the PR.
- [ ] Push, open the PR with before and after pictures, and report when CI is green. **You merge.**

## Risks

| Risk | What covers it |
|---|---|
| Wrong or lost data in a real log | `saveLog` only adds, checks everything first and saves once. Tests reopen the file |
| V1 turns out wrong after your first log | The table above, and Task 6 |
| CI takes 21 of its 30 minutes already | Two UI tests with a filled-in routine, about 2 to 3 minutes more there |
| Only iOS 27.3 is installed here, the app supports 26.0 | Not covered |

**Undo:** easy until your first real log. After that, reverting the code is still safe, because the data model is the same as in #7.

**Only your iPhone can prove:** one real workout in airplane mode, logs after a restart, VoiceOver as heard, and the − and + buttons with sweaty hands.

## Changed while building

- **Loading** reads each table once and groups it, instead of prefetching the links. It is more than twice as fast with five years of logs.
- **Apple's audit** runs on Today and the Log form in the first UI test, at the normal text size. At the largest size it reports "Assisted" as clipped although it shows in full, so pictures cover that size. On the Log form it also skips "element not found", because the "kg" and "reps" under the numbers are hidden from VoiceOver. The field's own label says them: "Set 1 weight, kg".
- **UI test 1** looks for the row's VoiceOver label ("2 of 3 sets") and the total, not for the text "2 of 3 sets logged".
- **FirstVersionTests** also compares the model with the saved file, because SwiftData silently accepts some edits, such as a new optional field.
- **"Filled in from your plan."** shows only while nothing is saved for that exercise. After that, the weight comes from the last saved set.
- **More files:** Weight.swift, PlannedText.swift, ChoiceMenu.swift.
- **One more text to approve:** "Use whole reps, 1 or more."

## Changed after the reviews


- Once something was saved but couldn't be read back, the workout log refuses to save more until the app is opened again. Today still shows the old state then, so the same sets would be entered twice. New text: "Nothing was saved this time. Close PrepLog and open it again."
- If an exercise without logs gets another weight type, today's own copy of the plan forgets its old starting weight. "80 kg" on a barbell isn't 80 kg added to a pull-up, so the form starts empty (R57). Earlier days keep theirs (R11). For #15: a past plan can therefore hold a weight from before the change, and version 1 doesn't record which type it was entered under.
- Leaving the weight field ends the filling, and so does going from typing to + or −. Correcting set 1 later no longer changes the other sets (R57).
- The saved sets in the form read "8 reps at −20 kg". Only VoiceOver says "20 kg of assistance" (R63).
- + and − do nothing on text that isn't a number yet, such as "82,".
- Weights and reps are read in the digits of any region, such as "٨٢٫٥", because the form fills them in that way.
