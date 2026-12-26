# Paste a routine and see today's plan: implementation plan (#7)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans, inline (chosen by the owner). Steps use `- [ ]`.

## Context

PrepLog is still Xcode's template app. #7 was "paste a routine, log it by hand, see what was saved", which is too big for one session. You agreed to split it: **#7 is now the routine half**, and a new issue (text at the end) is the logging half.

**Goal:** I paste my weekly routine, check what the app made of it, save it, and see today's plan.

**Architecture:** One `WorkoutLog` object owns the SwiftData store and every rule. Screens get plain structs from it, never database objects. The routine reader turns text into a draft and saves nothing.

**Stack:** Swift, SwiftUI, SwiftData, Swift Testing, XCUITest. iOS 26.0 minimum, no packages.

**Spec:** `intent/workout-logging/spec.md`, `design.md`, `mockup.html`, `docs/architecture.md`, ADR 0002 and 0003.

| Requirement | In #7 | Left for the logging issue |
|---|---|---|
| R3 main unit from region, R88 and R89 reader, R91 check, R107 no network | Finished | R107 is checked again |
| R1 weight types | Shown everywhere a weight appears | The Log form's explanations |
| R48 Today | Title, date, rows, empty bricks | Sets done out of planned |
| R74 tabs | Today and Routine | (#32) |
| R93 paste again | Replaces the routine from today | "From tomorrow" once today has a log |

**Don't use #7 at the gym yet.** It can't log. The first version of the data model ("V1") is final from your first real log. Until then, a change to it could mean deleting and reinstalling the app.

---

## The data model

Eight tables, all created now so that you review them once. #7 fills the first four. The rest are defined and tested, but no screen writes them yet.

```
Exercise ──< PlannedExercise >── PlannedDay >── RoutineVersion      written in #7
   │                └──────────> Plan ── Workout ──< Log ──< LoggedSet   logging issue
   └──< Log (exercise)   └──< Log (insteadOf)
```

| Model | Fields | Notes |
|---|---|---|
| `Exercise` | `name`, `weightTypeRaw`, `mainMuscleRaw` | Never deleted. Names are unique ignoring capitals |
| `RoutineVersion` | `startsOn` | One per start day. The newest with `startsOn <= day` applies |
| `PlannedDay` | `weekday` 1 to 7 from Monday, `title` | Belongs to a version |
| `PlannedExercise` | `position`, `sets`, `repsFrom`, `repsTo`, `startingWeight?`, `startingUnitRaw?` | Belongs to a planned day **or** a plan, never both |
| `Plan` | `day`, `title`, `movedOrMerged`, `movedTo?` | A day's own copy, so a new routine never rewrites history (R11) |
| `Workout` | `day`, `startsAt?`, `cardHidden` | One per day. A workout without a plan is a rest-day workout |
| `Log` | `order`, `savedAt` | One save. Two links to `Exercise`: what was done, and what it replaced |
| `LoggedSet` | `position`, `reps`, `weight`, `unitRaw`, `warmUp` | Not called `Set`, which is a Swift type |

**Example.** "Bench press 3x10 80 kg" under Thursday, saved on 14 January 2027:

```
Exercise         name "Bench press"  weightTypeRaw "barbellOrMachine"  mainMuscleRaw "chest"
RoutineVersion   startsOn 20270114
PlannedDay       weekday 4  title "Chest and back"
PlannedExercise  position 0  sets 3  repsFrom 10  repsTo 10  startingWeight 8000  startingUnitRaw "kg"
```

### Four choices that protect your data

The first three differ from the wording in `architecture.md`, so they go into a new **ADR 0005**, and `architecture.md` changes in the same PR.

1. **Weights are whole hundredths** (82.5 kg is `8250`), like money in cents. Developers report that SwiftData's `Decimal` changes slightly after saving ([thread](https://developer.apple.com/forums/thread/838122)). More than two decimals is refused, never rounded.
2. **No unique constraints in the database.** In SwiftData a duplicate isn't an error like in MySQL: it's an upsert, so a second workout for a day would silently overwrite the first. An Apple engineer's advice is to check in code instead ([thread](https://developer.apple.com/forums/thread/835763)). That is safe here because only one part of the app writes, on one thread.
3. **Each action gets a fresh `ModelContext`, thrown away if saving fails.** ADR 0003 says "rolls back". The result is the same, but `rollback()` is reported to crash after deleting a parent with children ([thread](https://developer.apple.com/forums/thread/820173)), which is what pasting again does.
4. **Every record is inserted and linked to its parent explicitly.** On iOS 27.2, children attached through the parent's list are reportedly saved without a parent, so sets would vanish ([thread](https://developer.apple.com/forums/thread/854184)). A test reopens the file and counts everything.

I read these four threads only as search results, because Apple's forum blocked automated reading. The choices are safe even if a report is wrong.

Also: days are numbers like `20270114`, so travel never moves them. Choices such as weight type are stored as text, so the file stays readable. Every list has a `position`, because SwiftData doesn't promise an order.

### How saving works

`WorkoutLog.saveRoutine(days)`:

1. **Check:** at least one day, no empty day, no exercise twice in a day. Otherwise throw, with nothing touched.
2. **Open** a fresh `ModelContext`: a unit of work, like Doctrine's EntityManager.
3. **Find or create** each exercise by name, ignoring capitals. Delete a version that already starts today. Its days go with it, its exercises stay.
4. **Insert** the version, days and planned exercises, each linked to its parent.
5. **Save once.** All of it is written in one `save()`. If that throws, drop the context and throw `couldNotSave`. The screen keeps everything you entered.
6. **Only now** update what screens show, from the saved records. So nothing looks saved when it isn't.

Logging will follow the same six steps. The day's first log also creates the `Workout` and copies the day's plan into `Plan`.

**Opening:** the file is `Application Support/PrepLog/log.store`, which the iPhone backup includes, with iOS's default protection (readable from the first unlock after a restart, [Apple](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files)). If it can't be opened, the app shows a message and creates nothing.

### Swift, for a backend engineer

| You'll see | It means |
|---|---|
| `@Model final class` | An ORM entity, like an Eloquent model. Changes are tracked and written on `save()` |
| `struct Routine` | A read-only DTO, copied when passed. Screens get these, so they can't change the database by accident |
| `VersionedSchema`, `SchemaMigrationPlan` | Migrations. V1 has none yet, but gives later ones a starting point |
| `@Relationship(deleteRule: .cascade, inverse:)` | `ON DELETE CASCADE`, plus the other side of the link |
| Optional parents (`var plan: Plan?`) | Needed because a deleted parent becomes `nil`. Reading a record with a missing link throws instead of guessing |
| `@MainActor` | Runs on the main thread. It is this project's default, so there are no races. `nonisolated` marks plain values that need no thread |
| `@Observable` | Screens redraw when a property they read changes, like a small store in React |
| `init?` | Returns nothing instead of a wrong value, such as for the weight "abc" |

---

## Reading rules

The mockup's reader is a demo and would save wrong data, so I'm not copying it. **The rule: every character of a line must be understood, or the line is listed as unread.**

Format: `name sets x reps[-reps] [weight [unit]]`

| Pasted | Mockup | This plan |
|---|---|---|
| `Pull-up 3x8 -20 kg` | 8 to 20 reps | 3 × 8 at −20 kg. A signed weight needs a unit |
| `Bench press 3x10 60 kg each side` | 60 kg | Unread: "Couldn’t read “each side”." |
| `Monday: Squat 3x5` | A day titled "Squat 3x5" | Unread: "Put the day on its own line." Lines below it still go to Monday |
| A second `Monday` heading | Replaces the first | Its exercises join Monday. The heading is unread: "Monday is already above." |
| Same exercise twice in a day | Both kept | The second is unread: "Already in this day." A log couldn't tell which one it fills |
| `Friday: Cardio` with nothing below | Dropped silently | Unread: "No exercises under this day." |
| `Squat 100x5` | 100 sets | Unread: "More than 20 sets." |
| `Mon/Thu: Upper` | Thursday is lost | Unread: "Only Monday was read. Give each day its own lines." |
| `Bench press 80 kg 3x10` | 80 kg becomes part of the name | Unread: "Couldn’t read “80 kg”." |
| `Bench press 3x10 - 60` | 10 to 60 reps | Unread: "Couldn’t read “- 60”.", as is any spaced range that more than doubles |

Bullets, "1.", Windows line ends, odd spaces and every kind of dash and × from Notes are accepted. No unit means the main unit.

**Other differences from the mockup:**
- Fix Line starts with empty sets and reps, not 3 × 10, because the app never invents numbers.
- A fixed line goes back to its place in the day, not to the end.
- Controls that do nothing yet are left out: Start Workout, +, More, Settings, nudge switch, tip and muscle figure. So is "You can also log without one."

**New texts, for your approval:** the reasons in the table, plus:
- *Can't open:* "Couldn’t Open Your Log. PrepLog couldn’t read the log saved on this iPhone. Nothing was changed or deleted. Close PrepLog and open it again." (#33 designs the real screen.)
- *Can't save:* "Couldn’t Save Your Routine. Nothing was saved. Everything you entered is still here."
- *Wrong starting weight:* "Only bodyweight exercises can start below 0." and "A dumbbell’s weight must be above 0."

---

## Global constraints

- Only `WorkoutLog` and `LogStore` import SwiftData in the app. Screens never do.
- Weights read "80 kg", "30 kg each", "bodyweight", "+5 kg", "−20 kg" (U+2212). Ranges use "–", sets use "×".
- Standard SwiftUI controls and text styles. Tap areas at least 44 × 44 pt, no fixed widths, no text under 11 pt.
- Colors come from the asset catalog with design.md's values. Secondary text is `#5f5f66` / `#a6a6ae`, because the system's own is below 4.5:1 in light mode.
- No network code. New Swift files are found by folder; don't edit `project.pbxproj`.
- Don't edit the template tests that are already on `main`. New tests go in new files.

## Files

```
PrepLog/PrepLogApp.swift                 changed: opens the store when the app starts
PrepLog/ContentView.swift                deleted, replaced by RootView
PrepLog/AppSettings.swift                main unit, kept from the first launch
PrepLog/LaunchOptions.swift              DEBUG only: test store, fixed date, failing saves
PrepLog/WorkoutLog/  Day, Weight, ExerciseKind, Routine, LogSchema, LogStore, WorkoutLog
PrepLog/RoutineReader/  RoutineReader, RoutineDraft, ExerciseSuggestion, LineCorrection
PrepLog/Screens/  RootView, CannotOpenLogView, TodayView, RoutineView,
                  PasteRoutineView, CheckRoutineView, LineCorrectionView, MessageView,
                  BrickMarks, ChoiceMenu, SideBySide, StepperField, PlannedText, KeepsTopBar
PrepLog/Assets.xcassets/                 AccentColor, ButtonFill, SecondaryText, Warning(Text|Background)
PrepLogTests/  WeightTests, DayTests, LogStoreTests, SaveRoutineTests,
               ExerciseSuggestionTests, RoutineReaderTests, RoutineDraftTests,
               LineCorrectionTests, ContrastTests
PrepLogUITests/RoutineFlowUITests.swift
docs/adr/0005-guard-the-log-against-silent-changes.md, docs/architecture.md
```

**Changed while building:**

- Tasks 6 and 7 are one commit, because Today and Routine open the Paste Routine sheet.
- `LineCorrection` holds Fix Line's rules apart from its screen, so they can be tested without one.
- `ChoiceMenu` replaces SwiftUI's menu picker, which draws over the line above it at the largest text sizes.
- `ContrastTests` calculates contrast from the colors. Apple's audit measures it from the screen, where iOS blurs text under its bars.
- Titles on Today and Routine are rows in the list, because iOS cuts a long title off at the largest text sizes.
- `KeepsTopBar` keeps Save and Done in sight on a closed iPhone Duo, which slides the top bar away while scrolling.
- The spec review found that correcting fixed reps could make a range, and that lines under a misspelled day joined the day above. Both are fixed. New reason: "Is this a day? Check the spelling."
- Saving also replaces a routine that starts later than today, which happens after a flight over the date line or a corrected date. If the iPhone's date is wrong and too early, that removes newer routines.
- There is no `weightsComeBackExactly`, because the reopening test already checks weights. `testPasteCheckAndSave` types a short routine to stay fast; the whole sample is a unit test, and I pasted it once by hand.
- `LaunchOptions` imports SwiftData too, for the failing save in tests.
- More new texts: "No exercise name found.", "Only bodyweight exercises can start at “bodyweight”.", "Use a number with at most two decimals.", "“Reps, to” is below “Reps, from”.", "Leave “Reps, to” empty for fixed reps." and "Couldn’t Show Your Routine. It was saved, but PrepLog couldn’t read it back. Close PrepLog and open it again."
- `/code-review` found 10 bugs, all fixed with a test. The last three rows of the reading rules come from it. A line with a problem can also be left out, and Fix Line says why Done is off.
- Fix Line has a kg/lb choice, and an empty "Reps, to" means fixed reps.

## Review focus

Inputs the spec doesn't mention that are most likely to bite. Each has a test in the task shown.

1. An assisted starting weight, `Pull-up 3x8 -20 kg` (Task 4)
2. Text left over after a weight, `60 kg each side` (Task 4)
3. A day and an exercise on one line, `Monday: Squat 3x5` (Task 4)
4. A weekday, or an exercise within a day, that appears twice (Task 4)
5. Midnight passing while the app stays open: Today must move on (Task 6)

---

## Tasks

`T <Suite>` means: `xcodebuild test -project PrepLog.xcodeproj -scheme PrepLog -destination "id=$SIM" -only-testing:PrepLogTests/<Suite> CODE_SIGNING_ALLOWED=NO -quiet`. Each task is red, green, `scripts/ios.sh lint`, commit. Test suites are `@MainActor`, because test targets don't have the app's default.

### Task 0: Workspace and issues

- [ ] Another session has been switching branches in this folder. If the folder is clean and on `main`, run `git pull --ff-only`. If not, leave it alone and run only `git fetch`.
- [ ] Work in a **separate worktree**, so neither session disturbs the other: add `.claude/worktrees/` to `.git/info/exclude`, then `git worktree add .claude/worktrees/7-paste-a-routine -b 7-paste-a-routine origin/main`, then `EnterWorktree`.
- [ ] Commit this plan as `intent/workout-logging/plan-7.md`: `docs: plan pasting a routine`.
- [ ] Create the logging issue, and update #7, #8 and #12 (last section).
- [ ] Run `scripts/ios.sh test` for a clean baseline, and screenshot the template app as the PR's "before".

### Task 1: Days, weights, exercise kinds and main unit (R1, R3)

**Produces:**
```swift
enum Weekday: Int, CaseIterable, Comparable { case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday; var name: String }
struct Day: Hashable, Comparable { let number: Int; init(_ date: Date, in: TimeZone); init(number: Int)
    var weekday: Weekday; func adding(days: Int) -> Day; var title: String }   // title: "Thursday 14 January"
enum WeightUnit: String { case kg, lb; static func main(for: Locale) -> WeightUnit }
enum WeightType: String, CaseIterable { case barbellOrMachine, dumbbell, bodyweight; var name: String }
enum MainMuscle: String, CaseIterable { case chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, abs; var name: String }
struct Weight: Hashable { let hundredths: Int; let unit: WeightUnit
    init?(_ text: String, unit: WeightUnit); func text(as: WeightType, locale: Locale = .current) -> String }
final class AppSettings { init(defaults: UserDefaults, locale: Locale); var mainUnit: WeightUnit { get } }
```

- [ ] `WeightTests`:
```swift
#expect(Weight("82.5", unit: .kg)?.hundredths == 8250)
#expect(Weight("82,5", unit: .kg)?.hundredths == 8250)
#expect(Weight("-20", unit: .kg)?.hundredths == -2000)
for bad in ["", "abc", "1.234", "1,000", "8 0", "."] { #expect(Weight(bad, unit: .kg) == nil) }
// text(as:locale:), en_US: 80 → "80 kg"; dumbbell 30 → "30 kg each"; bodyweight 0, 5, -20 → "bodyweight", "+5 kg", "−20 kg"
// de_DE: 82.5 → "82,5 kg". lb: 100 → "100 lb"
#expect(WeightUnit.main(for: Locale(identifier: "en_US")) == .lb)
for id in ["en_GB", "nl_NL", "en_AU"] { #expect(WeightUnit.main(for: Locale(identifier: id)) == .kg) }
```
Uses `Locale.measurementSystem == .us`. A second `AppSettings` on the same defaults with another region keeps the first unit.
- [ ] `DayTests`: one moment gives `20270114` in Amsterdam and `20270115` in Tokyo; `20270114` is a Thursday; adding 1 to `20261231` gives `20270101`.
- [ ] Implement. Weekdays use a fixed Gregorian calendar, whatever the iPhone's calendar is. Commit `feat: add days, weights and exercise kinds`.

### Task 2: Schema and store

**Produces:**
```swift
enum LogSchemaV1: VersionedSchema   // the 8 models above, with typealiases: typealias Exercise = LogSchemaV1.Exercise …
enum LogMigrationPlan: SchemaMigrationPlan   // schemas [V1], no stages
enum LogStore { static var defaultURL: URL; static func open(at url: URL) throws -> ModelContainer }
```

- [ ] `LogStoreTests`, on real files in a temporary folder. That proves more than the in-memory store the spec suggests:
  - `everyRecordAndLinkSurvivesReopening`: write one of each model, including a swap with two sets and a warm-up. Open the file with a **new** container, then check every field and every link in both directions.
  - `weightsComeBackExactly`: 10, 2250, 10230 and −2000 hundredths.
  - `deletingAVersionKeepsItsExercises`: days and planned exercises go, exercises stay.
  - `aFileThatCannotBeOpenedIsLeftAlone`: write junk bytes, `open` throws, the bytes are the same afterwards.
- [ ] Implement with `ModelConfiguration(schema:url:cloudKitDatabase: .none)`, which takes no App Group (ADR 0003). Create the folder first.
- [ ] Write ADR 0005 and update `architecture.md`: data model, "One path for saving", and remove "(planned)" from what now exists. Commit `feat: add the saved log`.

If the junk-file test shows that SwiftData changes the file, stop and tell the owner.

### Task 3: Save a routine and look up a day's plan (starts R11, R48, R93)

**Produces:**
```swift
struct RoutineExercise: Hashable { var name: String; var weightType: WeightType; var mainMuscle: MainMuscle
    var sets: Int; var repsFrom: Int; var repsTo: Int; var startingWeight: Weight? }
struct RoutineDay: Hashable { var weekday: Weekday; var title: String; var exercises: [RoutineExercise] }
struct Routine: Hashable { let startsOn: Day; let days: [RoutineDay] }
struct AppClock { var now: () -> Date; var timeZone: () -> TimeZone }
enum LogError: Error { case invalid, couldNotSave(Error), unreadable }
@Observable final class WorkoutLog {
    init(container: ModelContainer, clock: AppClock, save: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws
    var today: Day { get }
    var routine: Routine? { get }                       // the newest version
    var exercises: [String: (WeightType, MainMuscle)] { get }   // known exercises, by lowercased name
    func plan(on day: Day) -> RoutineDay?
    func nextPlan(after day: Day) -> (Day, RoutineDay)? // within 7 days
    @discardableResult func saveRoutine(_ days: [RoutineDay]) throws -> Routine }
```

- [ ] `SaveRoutineTests`, with the clock on Thursday 14 January 2027:
  - A saved routine is identical when read by a second `WorkoutLog` on the same file, in the same order.
  - `plan(on:)` gives Thursday's day today, nothing on Friday, and nothing the week before the first routine.
  - Saving twice on one day leaves one version. Saving again a week later leaves two, and last week's plan is still the old one.
  - "bench press" reuses "Bench press", so there is one exercise with the first spelling.
  - With a `save` that throws: `couldNotSave` is thrown, `routine` is unchanged, and a reopened file holds the old routine.
  - No days, an empty day, or the same exercise twice in a day throws `invalid`.
- [ ] Implement the six steps above. Commit `feat: save a routine in versions`.

### Task 4: Read pasted text (R88, R89)

**Produces:**
```swift
enum ExerciseSuggestion { static func suggest(_ name: String) -> (weightType: WeightType, mainMuscle: MainMuscle?) }
struct ReadLine: Identifiable { let id: Int; var weekday: Weekday; var name: String; var sets: Int; var repsFrom: Int; var repsTo: Int; var startingWeight: Weight? }
struct UnreadLine: Identifiable { let id: Int; let text: String; let weekday: Weekday?; let reason: String; let canFix: Bool }
struct ReadRoutine { var titles: [Weekday: String]; var lines: [ReadLine]; var unread: [UnreadLine] }   // id: line number in the text
enum RoutineReader { static func read(_ text: String, mainUnit: WeightUnit) -> ReadRoutine }
```

- [ ] `ExerciseSuggestionTests`: the mockup's 18 exercises (`baseX`) get exactly its types and muscles. "Cable woodchop" gets no muscle; the mockup would say abs, because "cable" contains "ab".
- [ ] `RoutineReaderTests`:
  - The mockup's sample, copied exactly: 4 days with their titles and 4, 5, 5 and 4 exercises, every set, rep, range and starting weight checked. Unread is exactly "Seated row, three sets of ten" and "Abs if there's time", both with "No sets and reps found."
  - One test per row of the "Reading rules" table.
  - A line above any day is unread: "No day above this line.", and can't be fixed, only left out.
  - `Squat 3x5 100` uses the main unit, `100 lb` stays lb, and `22,5 kg` is 2250.
  - Bullets, numbering, `\r\n`, a no-break space, `3 × 8–12` and `3X8 - 12` are read.
  - `0x5`, `3x0`, `3x12-8` and `3x8 -12` are unread.
- [ ] Implement with Swift `Regex`, matching whole lines. Commit `feat: read a pasted routine with plain rules`.

### Task 5: The draft behind Check Routine (R91)

**Produces:**
```swift
struct RoutineDraft { init(_ read: ReadRoutine, known: [String: (WeightType, MainMuscle)])
    var unread: [UnreadLine] { get }; var days: [DraftDay] { get }
    mutating func setWeightType(_: WeightType, for name: String); mutating func setMainMuscle(_: MainMuscle, for name: String)
    mutating func leaveOut(_ id: Int); mutating func put(_ line: ReadLine)   // fixes or corrects the line with that id
    func problem(with line: ReadLine) -> String?
    var settled: [RoutineDay]? { get } }                                     // nil while anything is open
```
Save is on exactly when `settled` isn't nil, and `saveRoutine` only takes that type. So an unchecked routine can't be saved.

- [ ] `RoutineDraftTests`:
  - The sample isn't settled until both unread lines are fixed or left out.
  - An unknown exercise blocks until it has a muscle.
  - Changing Pull-up on Tuesday also changes it on Thursday.
  - Fixing "Seated row" puts it second, between Bench press and Incline dumbbell press.
  - A known exercise keeps its saved type and muscle.
  - −20 kg on a barbell exercise and 0 kg on a dumbbell each show their problem and block.
  - Renaming a line to an exercise already in that day blocks.
  - A day whose lines were all left out disappears. With no lines at all, nothing is settled.
- [ ] Implement, commit `feat: check a routine before saving it`.

### Task 6: App start, Today and Routine (R48, R54 in part, R74)

**Consumes:** `WorkoutLog`, `LogStore`, `AppSettings`. **Produces:** `RootView(log:settings:)`, `BrickMarks(done:total:)` with the label "0 of 3 sets", and the DEBUG launch values `PREPLOG_STORE`, `PREPLOG_NOW` and `PREPLOG_FAIL_SAVES`.

- [ ] Read Apple's current pages on layout, writing and tab bars before the first screen (`ios-design.md`).
- [ ] Failing `RoutineFlowUITests`: `testEmptyTodayOffersPasteRoutine`. In `SaveRoutineTests`: `today` and `plan(on: today)` move on when the clock passes midnight.
- [ ] `PrepLogApp.init` opens the store, not a screen, because a card tap (#8) starts the app without one. If that fails, `CannotOpenLogView`.
- [ ] **Today:** title, "Thursday 14 January", and rows such as "3 × 10 at 80 kg", "3 × 8–12 at 30 kg" or "4 × 10, no weight yet", with bricks. Rows can't be tapped yet. A rest day shows "Rest day" and what's next. It refreshes on `NSCalendarDayChanged` and when the app becomes active.
- [ ] **Routine:** "Repeats every week.", Monday to Sunday with rest days, type and muscle per exercise, and "Paste New". Empty state as in the mockup.
- [ ] Commit `feat: show today's plan and the week`.

### Task 7: Paste, check, fix and save (R88, R89, R91)

- [ ] Read Apple's pages on entering data and `PasteButton`.
- [ ] Failing UI tests, on 14 January 2027 with their own store:
  - `testPasteCheckAndSave`: enter the sample. Save is off. Fix "Seated row" as 3 × 10, leave out "Abs", Save turns on. Routine shows four days, and Today shows "Chest and back" with six exercises. Quit and relaunch: still there.
  - `testAFailedSaveKeepsTheRoutine`: with `PREPLOG_FAIL_SAVES`, the message appears and the checked routine is still on screen.
  - `testLeavingAsksFirst`: Cancel after typing asks "Your changes haven’t been saved."
- [ ] **Paste Routine:** text field, the system `PasteButton` (no permission prompt), the format hint, Cancel and Next. Going back and tapping Next again keeps your fixes unless the text changed.
- [ ] **Check Routine:** unread lines first, each with its reason and "Add Sets and Reps" / "Leave Out". Then the days, with a menu for type and muscle per exercise. Tapping an exercise corrects it.
- [ ] **Fix Line / Exercise form:** name, type, muscle, sets, reps from and to, starting weight. `StepperField` has 44 pt buttons and can be typed in; the Log form reuses it.
- [ ] Saving closes the sheet and opens the Routine tab. Commit `feat: paste, check and save a routine`.

### Task 8: Verify, review and open the PR

- [ ] In the simulator, compare each screen with `mockup.html` (r1, r3 to r6, t1, t4, e2, e4), in light, in dark and at the largest text size. Also check iPhone 17e and iPhone Duo. Read the VoiceOver labels with `inspect`. Fix what differs, or list it.
- [ ] R107: search the code for network calls, and run the flow with no sign-in. Airplane mode itself is an iPhone check.
- [ ] `/code-review`, fix the real findings. Then the `studio:spec-reviewer` agent on #7, fix gaps.
- [ ] `scripts/ios.sh build`, `lint` and `test`, with the real output pasted. While developing, unit and UI tests run on two simulators at once from one build.
- [ ] Push the branch, open the PR from the template with before and after screenshots, and report when CI is green. **You merge.**

## Risks

| Risk | What covers it |
|---|---|
| SwiftData loses links or changes numbers | ADR 0005's choices, and tests that reopen the file |
| Only iOS 27.3 is installed here, while the app supports 26.0 | Not covered. Tell me if your iPhone runs iOS 26, and I'd ask to download that simulator |
| A misread line becomes your plan | Whole-line rule, Check Routine, and `settled` as the only way to save |
| Apple's controls differ from the mockup | Expected. The mockup draws stand-ins (design.md, "Left to the build"). Differences go in the PR |
| Two sessions in one folder | Own worktree |

**Undo:** easy. Nobody has real logs yet, so reverting the PR and deleting the app is enough.

**Only your iPhone can prove:** pasting from your real Notes, airplane mode, VoiceOver as heard, and that the routine survives a restart. The PR and my final message will have the install steps, these checks and a reading order for your review.

---

## GitHub changes in Task 0

**New issue: "Log by hand and see what was saved"** (label `ready-for-agent`, blocked by #7)

> `intent/workout-logging/spec.md`. This ticket finishes R1, R16, R48, R57, R58, R63. Split from #7.
>
> I tap an exercise on Today, enter the sets I did, save, and see them on Today. This is the smallest version I can use at the gym.
>
> - [ ] Today shows sets done out of planned, and fills one brick per set. An exercise is ticked off only when all its planned sets are in (R16, R48)
> - [ ] The Log form starts with the planned number of sets, the planned reps (the low end of a range) and the routine's starting weight. Anything unknown is empty, and the first weight fills the working sets that are still empty (R57)
> - [ ] Add Set and Delete Set work, so 2 of 3 sets can be logged (moved from #12)
> - [ ] Save follows R58. Bodyweight has No Weight, Added and Assisted (R63), and the form explains each weight type (R1)
> - [ ] The day's first log creates its workout and its own copy of the plan, with the start time, order and saved time
> - [ ] Once an exercise has logs, pasting again can't change its weight type, and Check Routine says so (starts R70, finished in #28)
> - [ ] Pasting a routine after today's first log starts it tomorrow (R93, finished in #28)
> - [ ] Logs are still there after the app is force-quit. If a save fails, the form says so and keeps what I entered
> - [ ] Checked at the largest text size, in dark mode and with VoiceOver labels
>
> Only a real iPhone can prove: one real workout, in airplane mode.

- **#7:** new title "Paste a routine and see today's plan", finishes R3, R88, R89, R91, R107, with the logging criteria removed and a link to the new issue.
- **#8 and #12:** blocked by the new issue instead of #7. **#12** loses "Add Set" and "delete a set", and still finishes R61.
