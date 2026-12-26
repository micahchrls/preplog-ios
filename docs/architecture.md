# Architecture: PrepLog

Status: **partly built**. The app can read, check and save a routine, log its exercises by hand, and shows today's plan with what is logged. "(planned)" comes off a part in the PR that builds it.

From: [spec](../intent/workout-logging/spec.md), [design](../intent/workout-logging/design.md) and [decisions](../intent/workout-logging/decisions.md). Terms are in the [glossary](../GLOSSARY.md). R-numbers are the spec's requirements. This file is the source of truth; any draw.io copy is made from it.

## In short

- One iPhone app and one small extension that draws the card. No server, no account, no network requests (R107).
- Only the app opens the saved log. The card gets a small copy of what to show, and a tap on its button runs in the app.
- Every way of logging goes through one part, the **workout log**. All the rules are there and nowhere else.
- Siri is one folder on top. Nothing depends on it.

## System context

```mermaid
flowchart TB
  lifter(["Lifter"])
  preplog["PrepLog<br>logs workouts, compares with last time"]
  live["Lock Screen and Dynamic Island<br>iOS Live Activities"]
  siri["Siri<br>built last"]
  notif["iOS notifications"]
  model["Apple Intelligence<br>on-device model, optional"]
  share["iOS share sheet"]
  backup["iPhone backup"]

  lifter -->|"logs by hand, pastes a routine"| preplog
  lifter -->|"taps the card"| live
  lifter -->|"speaks"| siri
  live <-->|"card content, taps"| preplog
  siri -.->|"log, undo, start, ask"| preplog
  preplog -->|"plans nudges"| notif
  preplog -->|"pasted text"| model
  preplog -->|"one CSV file"| share
  backup -->|"includes the log"| preplog

  classDef person fill:#E7F6EC,stroke:#8BCB9F,color:#1B1F24
  classDef own fill:#EEF4FF,stroke:#9DB8F2,color:#1B1F24
  classDef outside fill:#F2F4F7,stroke:#B8C0CC,color:#1B1F24
  class lifter person
  class preplog own
  class live,siri,notif,model,share,backup outside
```

Everything outside PrepLog is part of the iPhone. There are no outside services.

## Containers

```mermaid
flowchart TB
  lifter(["Lifter"])
  subgraph phone["PrepLog on the iPhone"]
    app["iPhone app<br>SwiftUI: screens, all rules, all actions"]
    card["Card extension (planned)<br>WidgetKit: draws the card, no rules"]
    store[("Saved log<br>SwiftData, in the app's own folder")]
    settings[("Settings<br>UserDefaults")]
  end
  live["iOS Live Activities"]
  siri["Siri<br>built last"]
  notif["iOS notifications"]
  model["Apple Intelligence<br>optional"]

  lifter -->|"uses"| app
  lifter -->|"taps"| card
  app -->|"reads and writes"| store
  app -->|"reads and writes"| settings
  app -->|"what to show"| live
  live -->|"what to draw"| card
  card -.->|"button tap: iOS runs it in the app"| app
  siri -.->|"runs actions in the app"| app
  app -->|"next 6 weeks of nudges"| notif
  app -->|"pasted routine"| model

  classDef person fill:#E7F6EC,stroke:#8BCB9F,color:#1B1F24
  classDef own fill:#EEF4FF,stroke:#9DB8F2,color:#1B1F24
  classDef data fill:#F3EEFF,stroke:#B9A6F0,color:#1B1F24
  classDef outside fill:#F2F4F7,stroke:#B8C0CC,color:#1B1F24
  class lifter person
  class app,card own
  class store,settings data
  class live,siri,notif,model outside
```

**Privacy manifest (planned):** the app target contains `PrivacyInfo.xcprivacy`, which declares `UserDefaults` for Settings (R135). The card extension needs its own only if it uses an API on Apple's list [7]. As planned, it doesn't.

### How the app and the card share the saved log

They don't share the file. The card never opens it.

1. After each save, the app works out what the card should show and hands that to iOS as plain data: at most 4 KB, which is Apple's limit for the card's fixed and changing data together [1].
2. The extension draws exactly that.
3. A tap on the button runs a `LiveActivityIntent`. iOS runs that kind of action in the app's process, starting the app in the background if needed, without opening it on screen [2][3].

So there is one reader and one writer, no App Group, and no way for the two to disagree about the log. Why, and what it costs later, is in [ADR 0003](adr/0003-swiftdata-opened-only-by-the-app.md).

Two pieces of code are compiled into both targets: the shape of the card's content, and the button's action. The extension needs the action's type to draw the button, but never runs it. The first card ticket has to show how the action reaches the workout log without building the saved log into the extension.

## Parts inside the app

These are folders in the app target, not separate packages.

| Part | Does | Uses |
|---|---|---|
| **Workout log** (routine and logging by hand so far) | Holds the routine, plans, workouts and logs, and every rule. Decides what the card shows and when nudges are due | The saved log |
| **Screens** (Today, Log form and Routine so far) | Today, Dashboard, Routine and everything under them. Show what the workout log returns | Workout log, routine reader, muscle figure |
| **Card and nudges** (planned) | Start, update and end the card, and plan notifications, as the workout log says | ActivityKit, UserNotifications |
| **Routine reader** (plain rules only so far) | Turns pasted text into a routine to check. Saves nothing | Apple's model when available |
| **Muscle figure** (planned) | Draws the body shapes, copied from MuscleMap ([ADR 0004](adr/0004-copy-the-musclemap-shapes.md)) | Nothing |
| **Siri** (planned, last) | Turns speech into the same actions, and results into replies | Workout log, number check |

Three rules keep it this simple:

- The workout log knows nothing about screens, ActivityKit, Siri or notifications. It only says what should be shown, as plain data. It gets the time and calendar from outside, so tests can set them.
- Screens, the card's button and Siri never touch the saved log directly.
- It is created when the app's process starts, not when a screen appears, because a tap on the card can start the app without any screen.

There is no separate storage layer: the workout log uses SwiftData directly, and tests give it a temporary file, so they can reopen it.

## One path for saving

Saving a routine and logging do steps 1, 2 and 4: they read back what was written, and the screens show that. The other actions, and step 3, are planned.

The card, the Log form and Siri all call the same few actions: start, log, change, delete, move, save a routine. Each action does this, in this order:

1. **Check.** Every set has reps, and a weight unless it is bodyweight (R10). A card tap must still match what the card offers (R33).
2. **Save.** Work in a fresh SwiftData context and write to disk at once. If that fails, throw the context away and return an error, so nothing is ever called saved when it isn't (R108, [ADR 0005](adr/0005-guard-the-log-against-silent-changes.md)).
3. **Follow.** Signal that the log changed. "Card and nudges" picks that up, asks what to show and when to remind, and tells iOS. The action waits for this before it finishes, because iOS may pause the app right after. If iOS refuses, the log is still saved.
4. **Return what was saved.** The card's last line and Siri's reply are built from this, never from what was asked.

| Rule | Exists once, as |
|---|---|
| Weight | One weight value: number, unit and weight type. Shown, compared and stepped the same way everywhere. Pounds and kilos are converted only while comparing (R1, R2, R6) |
| Last time | One lookup: the latest earlier workout with a working set of that exercise, seen from a given day (R4) |
| Verdict | One comparison of two workouts (R5 to R7) |
| What one tap saves | One "offer" per exercise. The card shows it, the Log form is filled with it, and a tap is checked against it (R21 to R26, R56) |
| Undo | Delete, applied to today's most recent log. Delete Log uses the same delete. Only Siri offers it as "undo" (R66, R125) |

## Data model

```mermaid
erDiagram
  ROUTINE_VERSION ||--|{ PLANNED_DAY : "has"
  PLANNED_DAY |o--|{ PLANNED_EXERCISE : "lists"
  PLAN |o--|{ PLANNED_EXERCISE : "has its own copy of"
  EXERCISE ||--o{ PLANNED_EXERCISE : "planned as"
  PLAN |o--o| WORKOUT : "measures"
  WORKOUT ||--o{ LOG : "holds"
  EXERCISE ||--o{ LOG : "done in"
  EXERCISE |o--o{ LOG : "replaced in"
  LOG ||--|{ SET : "has"

  EXERCISE {
    text name "one of each, ignoring capitals"
    choice weightType "barbell or machine, dumbbell, bodyweight"
    choice mainMuscle "one of ten"
  }
  ROUTINE_VERSION {
    day startsOn "one per day"
  }
  PLANNED_DAY {
    int weekday
    text title
  }
  PLANNED_EXERCISE {
    int position
    int sets
    int repsFrom
    int repsTo "same as repsFrom if fixed"
    int startingWeight "in hundredths, empty if none was given"
    choice startingUnit "kg or lb, empty without a weight"
  }
  PLAN {
    day day "one per day"
    text title
    bool movedOrMerged
    day movedTo "only on the day it left"
  }
  WORKOUT {
    day day "one per day"
    time startsAt "empty for an earlier day"
    bool cardHidden
  }
  LOG {
    int order "order saved"
    time savedAt
  }
  SET {
    int position
    int reps
    int weight "in hundredths. 0 is an empty bar, or bodyweight alone"
    choice unit "kg or lb"
    bool warmUp
  }
```

| Term | In the model |
|---|---|
| Routine | Kept in versions, each with the day it starts. Pasting again or editing one exercise makes a new version. A second change for the same start day replaces the first |
| Planned day | One weekday in a routine version |
| Plan | A day's own copy, made when the day is started, scheduled, logged, moved or merged. Any other day is worked out from the version that applied then, so days the app never ran are right too (R11) |
| Workout | One per day. A plan can exist without a workout (a day moved to Friday), and a workout without a plan (a rest day) |
| Log | One save. The same exercise can have several on one day |
| Set | Stored as entered, always with a weight. Assistance is negative. 0 is an empty bar, or bodyweight alone, depending on the weight type. So "bodyweight" in a routine is a starting weight of 0, and no starting weight is empty |
| Exercise | Never deleted. Name and weight type are fixed once it has logs (R70) |
| Weight type, main muscle | Fixed lists on the exercise, not tables of their own |

**Details that prevent wrong data:**

- A planned exercise belongs to a planned day or to a plan, never both.
- Days are stored as year-month-day, such as 20270114, not as a moment, so travelling never moves them.
- Weights are whole hundredths, such as 8250 for 82.5 kg, so saving never changes them. "One per day" and "one of each" are checked in code, because SwiftData would overwrite a duplicate instead of refusing it ([ADR 0005](adr/0005-guard-the-log-against-silent-changes.md)).
- "Replaced in" is the exercise named in "instead of". It fills that exercise's planned sets (R17).
- If a new routine starts today, today's copy is made again, unless the day was moved or merged (R93, planned). Once today has a log, a new routine starts tomorrow.
- Version 1 of the data model is final, because real logs exist. A saved file from it is part of the tests: they fail if version 1 is edited, or if that file no longer opens.
- The Log form shows all of an exercise's sets for that day, and so far only adds new ones. Planned: changed sets stay in their own log, added sets become a new one, and a log without sets is removed. That way undo still removes one save.
- Every list has a position. SwiftData doesn't promise an order.

**Calculated each time, never stored:** last time, verdicts, sets done, bricks, missed days, and whether a workout has started or ended. The end follows from the start time and when logs were saved, because no code is sure to run at that moment (R14, R40). A log only counts for this if it was saved on the workout's own day, or after midnight within 2 hours of the last one that counted (R15). Adding a set to yesterday the next morning therefore never reopens yesterday. A few thousand sets a year is little enough to calculate directly.

**In Settings, not in the log:** main unit, nudge on or off and its time, and whether the first launch and the tip were seen.

## Key flows

### Done as Planned (planned)

```mermaid
sequenceDiagram
  actor L as Lifter
  participant C as Card
  participant A as Button action, in the app
  participant W as Workout log
  participant D as Saved log
  participant N as Card and nudges
  L->>C: taps Done as Planned
  C->>A: exercise and sets that were shown
  A->>W: log these, if still offered
  alt still the offer, not a double tap
    W->>D: save
    D-->>W: saved
    W->>N: the log changed
    N->>C: next exercise, "Saved bench press…"
  else no longer the offer, or a double tap
    W->>N: nothing saved
    N->>C: what is offered now
  else the workout ended on an earlier day
    W->>N: nothing saved
    N->>C: remove the card
  end
```

If saving fails, the card doesn't say "Saved" and doesn't move on. "Add Weight" and a tap elsewhere on the card are links that open the Log form.

### Logging by hand

So far only for an exercise in today's plan, starting from the plan and not from last time. Changing saved sets, earlier days and the card are planned.

```mermaid
sequenceDiagram
  actor L as Lifter
  participant F as Log form
  participant W as Workout log
  participant D as Saved log
  participant C as Card and nudges
  L->>F: opens an exercise, for today or an earlier day
  F->>W: what is logged or offered?
  W-->>F: saved sets, or the offer as a draft
  L->>F: corrects, taps Save
  F->>W: log or change these sets
  W->>D: save
  alt saved
    W->>C: the log changed
    W-->>F: saved, form closes
  else could not save
    W-->>F: error, form keeps everything
  end
```

Today's first log starts the workout and shows the card (planned). A log for an earlier day does neither (R13). A form that was open while midnight passed saves to the day it was opened for.

### Pasting a routine

The model (R90) is planned: so far only the plain rules read.

```mermaid
sequenceDiagram
  actor L as Lifter
  participant S as Paste and Check Routine
  participant R as Routine reader
  participant M as Apple's model
  participant W as Workout log
  L->>S: pastes the week
  S->>R: read this text
  opt Apple Intelligence available
    R->>M: read the lines
    M-->>R: result, or an error
  end
  R->>R: plain rules, if there is no model or it failed
  R->>R: is every number in the pasted line?
  R-->>S: exercises, and unread lines with the reason
  L->>S: fixes or leaves out lines, checks types and muscles
  S->>W: save the routine
  W-->>S: saved, starts today or tomorrow
```

### Logging by Siri (planned, last)

```mermaid
sequenceDiagram
  actor L as Lifter
  participant I as Siri
  participant A as Siri action, in the app
  participant W as Workout log
  participant C as Card and nudges
  L->>I: "Log a set in PrepLog"
  I->>L: "What did you do?"
  L->>I: "Bench press, 1 set of 8 at 80 kilos"
  I->>A: the sentence
  A->>A: read it, is every number used?
  opt something missing or unclear
    A->>L: asks for it
    L->>A: answers
  end
  alt complete
    A->>W: log these sets
    W->>C: the log changed
    W-->>A: saved log
    A-->>L: "Saved. Bench press, 1 set of 8…"
  else still unclear, or saving failed
    A-->>L: says nothing was saved
  end
```

### At a set time (planned)

- **Start Later:** the app hands iOS the card, its content and the time [4]. iOS shows it without running the app. The content is fixed when it is handed over, so every change to a log, plan or routine before then hands it over again (R36).
- **Nudge:** the app plans one notification per planned day for the next 6 weeks, and plans them again after every change and every time it runs. That is at most 42, under the 64 iOS keeps [5], and more than the 4 weeks R99 asks for.
- **Two hours after the last log:** nothing is sure to run then. The card is removed the next time iOS runs the app. Until then, a tap is checked like any other (R34, R40).

## Siri comes last (planned)

Siri is one folder. Without it, the app builds and does everything in R1 to R114 and R133 to R135. If the [gym test](../intent/workout-logging/gym-test.md) changes or drops voice, only this changes:

- **The folder:** the phrases, the sentence reader and the spoken replies.
- **One optional field on the exercise,** "still to be checked", and its row on Today, Day and Exercise (R122). An empty field can be added to the saved log later, so version 1 leaves it out.
- **The first launch text** (R132).

Actions that log, start or undo are `LiveActivityIntent`s too, because only that kind may show a card while the app isn't open [2]. Undo can bring the card back (R39). The card's own button action is hidden from Siri and Shortcuts.

## Without Apple Intelligence (planned)

Only two places ever use the model, and both work without it.

| | With Apple Intelligence | Without it, or when it fails |
|---|---|---|
| Pasting a routine | Reads freer wording, such as "three sets of ten" | Plain rules read "Squat 3x5 100 kg". Other lines are listed to fix by hand, and the screen shows the format (R89) |
| Siri, later | Reads freer sentences | Plain rules read every sentence in the design's table (R129) |
| Everything else | The same | The same |

- The app asks iOS each time whether the model is available, because it can be missing, off or still downloading [6].
- Both readers give the same kind of result and go through the same number check, so the model can't add a number that wasn't there.
- Suggested weight types and main muscles come from a word list, with or without the model. An unknown name gets no main muscle, and the lifter picks one.
- The model never counts, compares or answers questions about training.

## To check on a real iPhone

| Check | When | If it fails |
|---|---|---|
| Tapping the button on a locked iPhone. Apple says it does nothing until the person is recognised [3] | Before the first card ticket | Stop and look at the design again (spec, concern 1) |
| A tap saves while the app isn't running, with the store closed to the extension | First card ticket | Revisit ADR 0003 |
| The log can be read and written while locked, after the first unlock | First card ticket | Set the file's protection explicitly |
| Changing a scheduled card before it starts | Start Later ticket | End it and schedule a new one |
| Telling a swiped-away card from one iOS removed (R37) | Card ticket | Treat both as hidden; Show Card brings it back |

## Not covered by the spec or design

If the saved log can't be opened at all, the app must say so and must never start an empty one in its place. For now it shows a plain message and leaves the file alone. [#33](https://github.com/micahchrls/preplog-ios/issues/33) designs the real screen, which has to be there before release.

## Decisions

- [ADR 0001](adr/0001-two-step-voice-logging.md): voice in two steps
- [ADR 0002](adr/0002-weight-types-and-units.md): weight types, and units as said
- [ADR 0003](adr/0003-swiftdata-opened-only-by-the-app.md): SwiftData, opened only by the app
- [ADR 0004](adr/0004-copy-the-musclemap-shapes.md): MuscleMap's shapes are copied in
- [ADR 0005](adr/0005-guard-the-log-against-silent-changes.md): guards against SwiftData changing or losing data silently

## Sources

Apple's documentation, read on 2026-12-26:

1. [Displaying live data with Live Activities](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
2. [LiveActivityIntent](https://developer.apple.com/documentation/appintents/liveactivityintent)
3. [Adding interactivity to widgets and Live Activities](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities)
4. [Scheduling a Live Activity](https://developer.apple.com/documentation/activitykit/activity/request(attributes:content:pushtype:style:alertconfiguration:start:)), iOS 26 and later
5. [Scheduling a notification locally from your app](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)
6. [SystemLanguageModel](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel)
7. [Describing use of required reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
