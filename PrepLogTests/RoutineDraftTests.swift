import Testing

@testable import PrepLog

@MainActor struct RoutineDraftTests {
    private func draft(_ text: String, known: [KnownExercise] = []) -> RoutineDraft {
        let byKey = Dictionary(uniqueKeysWithValues: known.map { ($0.name.exerciseKey, $0) })
        return RoutineDraft(RoutineReader.read(text, mainUnit: .kg), known: byKey)
    }

    private func line(_ name: String, in draft: RoutineDraft, on weekday: Weekday = .monday) throws -> ReadLine {
        let day = try #require(draft.days.first { $0.weekday == weekday })
        return try #require(day.lines.first { $0.name == name })
    }

    /// The whole path of R91, and the only way to get something `saveRoutine` accepts.
    @Test func theSampleIsSettledOnceEveryLineIs() throws {
        var draft = draft(SampleRoutine.text)
        #expect(draft.settled == nil)

        let row = try #require(draft.unread.first)
        draft.put(ReadLine(id: row.id, weekday: .thursday, name: "Seated row", sets: 3, repsFrom: 10, repsTo: 10))
        #expect(draft.settled == nil, "the last line is still open")

        draft.leaveOut(try #require(draft.unread.only).id)
        let days = try #require(draft.settled)
        #expect(days.map(\.title) == ["Legs", "Shoulders and arms", "Chest and back", "Full body"])
        #expect(
            days[2].exercises.map(\.name) == [
                "Bench press", "Seated row", "Incline dumbbell press", "Lat pulldown", "Pull-up", "Cable fly",
            ], "a fixed line goes back to its own place")
        #expect(
            days[2].exercises[2]
                == RoutineExercise(
                    name: "Incline dumbbell press", weightType: .dumbbell, mainMuscle: .chest, sets: 3, repsFrom: 8,
                    repsTo: 12, startingWeight: Weight(hundredths: 3000, unit: .kg)))
    }

    @Test func anUnknownExerciseNeedsAMuscle() {
        var draft = draft("Monday: Core\nCable woodchop 3x12")
        #expect(draft.kind(of: "Cable woodchop").mainMuscle == nil)
        #expect(draft.settled == nil)
        draft.setMainMuscle(.abs, for: "Cable woodchop")
        #expect(draft.settled?.first?.exercises.first?.mainMuscle == .abs)
    }

    /// After Fix Line it isn't an unread line any more, but it still has to go somewhere.
    @Test func aLineWithAProblemCanBeLeftOut() throws {
        var draft = draft("Monday\nBench press 3x5\nBench press 3x10")
        let twice = try #require(draft.unread.only)
        draft.put(ReadLine(id: twice.id, weekday: .monday, name: "Bench press", sets: 3, repsFrom: 10, repsTo: 10))
        #expect(draft.settled == nil)
        draft.leaveOut(twice.id)
        #expect(draft.settled?.first?.exercises.map(\.repsFrom) == [5])
    }

    @Test func onlyExercisesThatAreAlreadyThereHaveAKind() {
        let saved = KnownExercise(name: "Dip", weightType: .bodyweight, mainMuscle: .triceps)
        let draft = draft("Monday\nPull-up 3x5", known: [saved])
        #expect(draft.existingKind(of: "pull-up") == DraftKind(weightType: .bodyweight, mainMuscle: .back))
        #expect(draft.existingKind(of: "DIP") == DraftKind(weightType: .bodyweight, mainMuscle: .triceps))
        #expect(draft.existingKind(of: "Squat") == nil)
    }

    @Test func aChoiceCountsOnEveryDay() throws {
        var draft = draft("Monday\nMachine row 3x8\nThursday\nmachine row 3x10")
        draft.setWeightType(.dumbbell, for: "Machine row")
        draft.setMainMuscle(.shoulders, for: "machine ROW")
        let days = try #require(draft.settled)
        #expect(days.flatMap(\.exercises).map(\.weightType) == [.dumbbell, .dumbbell])
        #expect(days.flatMap(\.exercises).map(\.mainMuscle) == [.shoulders, .shoulders])
    }

    @Test func aKnownExerciseKeepsWhatWasSaved() throws {
        let saved = KnownExercise(name: "Bench press", weightType: .dumbbell, mainMuscle: .triceps)
        let days = try #require(draft("Monday\nBENCH PRESS 3x10", known: [saved]).settled)
        let exercise = try #require(days.first?.exercises.only)
        #expect((exercise.name, exercise.weightType, exercise.mainMuscle) == ("Bench press", .dumbbell, .triceps))
    }

    @Test(arguments: [
        ("Bench press 3x10 0 kg", WeightType.barbellOrMachine, nil),
        ("Bench press 3x10 0 kg", .dumbbell, "A dumbbell’s weight must be above 0."),
        ("Pull-up 3x8 -20 kg", .bodyweight, nil),
        ("Pull-up 3x8 -20 kg", .barbellOrMachine, "Only bodyweight exercises can start below 0."),
        ("Pull-up 3x8 -20 kg", .dumbbell, "Only bodyweight exercises can start below 0."),
        ("Pull-up 3x8 bodyweight", .bodyweight, nil),
        ("Pull-up 3x8 bodyweight", .barbellOrMachine, "Only bodyweight exercises can start at “bodyweight”."),
    ])
    func aStartingWeightHasToFitItsType(text: String, type: WeightType, problem: String?) throws {
        var draft = draft("Monday\n\(text)")
        let line = try #require(draft.days.first?.lines.only)
        draft.setWeightType(type, for: line.name)
        #expect(draft.problem(with: line) == problem)
        #expect((draft.settled == nil) == (problem != nil))
    }

    /// The text itself says how the weight is counted, so the word list doesn't have to know the exercise.
    @Test(arguments: ["Ring row 3x8 bodyweight", "Ring row 3x8 -20 kg", "Ring row 3x8 +5 kg"])
    func bodyweightInTheTextSuggestsTheType(text: String) {
        #expect(draft("Monday\n\(text)").kind(of: "Ring row").weightType == .bodyweight)
    }

    @Test func renamingToAnExerciseInTheSameDayIsAProblem() throws {
        var draft = draft("Monday\nSquat 3x5\nLeg press 3x10\nTuesday\nLunge 3x10")
        var press = try line("Leg press", in: draft)
        press.name = "squat"
        draft.put(press)
        #expect(draft.problem(with: press) == "Already in this day.")
        #expect(draft.problem(with: try line("Squat", in: draft)) == nil)
        #expect(draft.settled == nil)

        var lunge = try line("Lunge", in: draft, on: .tuesday)
        lunge.name = "Squat"
        #expect(draft.problem(with: lunge) == nil, "another day may have it too")
    }

    @Test func correctingALineReplacesIt() throws {
        var draft = draft("Monday\nSquat 3x5\nLeg press 3x10")
        var squat = try line("Squat", in: draft)
        squat.sets = 5
        draft.put(squat)
        let day = try #require(draft.settled?.only)
        #expect(day.exercises.map(\.name) == ["Squat", "Leg press"])
        #expect(day.exercises.map(\.sets) == [5, 3])
    }

    @Test func aDayWithEverythingLeftOutDisappears() throws {
        var draft = draft("Monday: Legs\nSquat 3x5\nSaturday: Core\nsome abs")
        draft.leaveOut(try #require(draft.unread.only).id)
        #expect(draft.settled?.map(\.weekday) == [.monday])
    }

    @Test func nothingReadIsNeverSettled() throws {
        var draft = draft("hello")
        #expect(draft.settled == nil)
        draft.leaveOut(try #require(draft.unread.only).id)
        #expect(draft.unread.isEmpty)
        #expect(draft.settled == nil)
    }
}
