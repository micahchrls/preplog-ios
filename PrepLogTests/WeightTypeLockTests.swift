import Foundation
import SwiftData
import Testing

@testable import PrepLog

/// Pasting again once there are logs (R70, R93).
@MainActor struct WeightTypeLockTests {
    private let folder = TemporaryFolder()
    private let clock = TestClock()
    private let thursday = Day(number: 20_270_114)
    private let nextThursday = Day(number: 20_270_121)
    private let sets = [WorkoutSet(reps: 10, weight: Weight(hundredths: 8000, unit: .kg))]

    private let bench = RoutineExercise(
        name: "Bench press", weightType: .barbellOrMachine, mainMuscle: .chest, sets: 3, repsFrom: 10, repsTo: 10,
        startingWeight: Weight(hundredths: 8000, unit: .kg))
    private let curl = RoutineExercise(
        name: "Curl", weightType: .dumbbell, mainMuscle: .biceps, sets: 3, repsFrom: 10, repsTo: 10,
        startingWeight: nil)

    private func thursday(_ title: String, _ exercises: RoutineExercise...) -> [RoutineDay] {
        [RoutineDay(weekday: .thursday, title: title, exercises: exercises)]
    }

    private func openLog() throws -> WorkoutLog {
        try WorkoutLog(container: LogStore.open(at: folder.store), clock: clock.clock)
    }

    private func logWithBenchDone() throws -> WorkoutLog {
        let log = try openLog()
        try log.saveRoutine(thursday("Chest", bench, curl))
        try log.saveLog(sets, of: "Bench press", on: thursday)
        return log
    }

    @Test func aRoutinePastedAfterTodaysFirstLogStartsTomorrow() throws {
        let log = try logWithBenchDone()
        try log.saveRoutine(thursday("Legs", curl))
        #expect(log.routine?.startsOn == Day(number: 20_270_115))
        try log.saveRoutine(thursday("Arms", curl))

        for reader in [log, try openLog()] {
            let today = try #require(reader.trainingDay(on: thursday))
            #expect(today.title == "Chest")
            #expect(today.exercises.map(\.planned) == [bench, curl])
            #expect(today.exercises.map(\.saved) == [sets, []])
            #expect(reader.plan(on: nextThursday)?.title == "Arms")
        }
        let versions = try ModelContext(LogStore.open(at: folder.store)).fetch(FetchDescriptor<RoutineVersion>())
        #expect(versions.map(\.startsOn).sorted() == [20_270_114, 20_270_115], "the second paste replaced the first")
    }

    @Test func aRoutinePastedOnALaterDayWithoutLogsStartsThatDay() throws {
        let log = try logWithBenchDone()
        clock.set(day: 21)
        try log.saveRoutine(thursday("Arms", curl))
        #expect(log.routine?.startsOn == nextThursday)
        #expect(log.plan(on: thursday)?.title == "Chest", "the day with logs keeps its own plan")
    }

    /// "80 kg" on a barbell isn't 80 kg added to a pull-up, so the Log form must not start with it (R57).
    @Test func anotherWeightTypeForgetsTheOldStartingWeights() throws {
        var dip = curl
        dip.startingWeight = Weight(hundredths: 3000, unit: .kg)
        let log = try openLog()
        try log.saveRoutine(thursday("Chest", bench, dip))
        try log.saveLog(sets, of: "Bench press", on: thursday)

        dip.weightType = .bodyweight
        dip.startingWeight = Weight(hundredths: -2000, unit: .kg)
        try log.saveRoutine(thursday("Chest", bench, dip))

        for reader in [log, try openLog()] {
            #expect(reader.plan(on: thursday)?.exercises.map(\.startingWeight) == [bench.startingWeight, nil])
            #expect(
                reader.plan(on: nextThursday)?.exercises.map(\.startingWeight) == [
                    bench.startingWeight, dip.startingWeight,
                ])
        }
    }

    /// R11: a new routine never rewrites history.
    @Test func anEarlierDayKeepsItsStartingWeights() throws {
        var dip = curl
        dip.startingWeight = Weight(hundredths: 3000, unit: .kg)
        let log = try openLog()
        try log.saveRoutine(thursday("Chest", bench, dip))
        try log.saveLog(sets, of: "Bench press", on: thursday)

        clock.set(day: 21)
        var added = dip
        added.weightType = .bodyweight
        added.startingWeight = nil
        try log.saveRoutine(thursday("Chest", bench, added))

        for reader in [log, try openLog()] {
            #expect(reader.plan(on: thursday)?.exercises.map(\.startingWeight) == [bench, dip].map(\.startingWeight))
            #expect(reader.plan(on: nextThursday)?.exercises.map(\.startingWeight) == [bench.startingWeight, nil])
        }
    }

    /// The usual way to correct a type: paste again right away. It replaces the routine that was just saved.
    @Test func pastingAgainTheSameDayWithAnotherTypeKeepsTheNewWeights() throws {
        var dip = curl
        dip.startingWeight = Weight(hundredths: 3000, unit: .kg)
        let log = try openLog()
        try log.saveRoutine(thursday("Chest", bench, dip))
        dip.weightType = .bodyweight
        dip.startingWeight = Weight(hundredths: -2000, unit: .kg)
        try log.saveRoutine(thursday("Chest", bench, dip))

        for reader in [log, try openLog()] {
            #expect(reader.plan(on: thursday)?.exercises == [bench, dip])
        }
    }

    @Test func onlyAnExerciseWithLogsIsMarked() throws {
        for log in [try logWithBenchDone(), try openLog()] {
            #expect(log.exercises["bench press"]?.hasLogs == true)
            #expect(log.exercises["curl"]?.hasLogs == false)
        }
    }

    @Test func savingRefusesAnotherWeightTypeForALoggedExercise() throws {
        let log = try logWithBenchDone()
        var wrong = bench
        wrong.weightType = .bodyweight
        #expect {
            try log.saveRoutine(thursday("Chest", wrong))
        } throws: { error in
            if case LogError.invalid = error { true } else { false }
        }
        #expect(try openLog().exercises["bench press"]?.weightType == .barbellOrMachine)

        var muscle = bench
        muscle.mainMuscle = .triceps
        var unlogged = curl
        unlogged.weightType = .barbellOrMachine
        try log.saveRoutine(thursday("Chest", muscle, unlogged))
        #expect(log.exercises["bench press"]?.mainMuscle == .triceps)
        #expect(log.exercises["curl"]?.weightType == .barbellOrMachine)
    }

    // MARK: Check Routine

    private let logged = KnownExercise(
        name: "Bench press", weightType: .barbellOrMachine, mainMuscle: .chest, hasLogs: true)

    private func draft(_ text: String) -> RoutineDraft {
        RoutineDraft(RoutineReader.read(text, mainUnit: .kg), known: [logged.name.exerciseKey: logged])
    }

    @Test func aCheckedRoutineKeepsTheWeightType() {
        var draft = draft("Monday\nbench press 3x10\nCurl 3x10")
        #expect(draft.kind(of: "BENCH press").isWeightTypeFixed)
        #expect(!draft.kind(of: "Curl").isWeightTypeFixed)
        draft.setMainMuscle(.triceps, for: "Bench press")
        draft.setWeightType(.bodyweight, for: "bench press")
        draft.setWeightType(.bodyweight, for: "Curl")
        #expect(draft.settled?.first?.exercises.map(\.weightType) == [.barbellOrMachine, .bodyweight])
        #expect(draft.settled?.first?.exercises.first?.mainMuscle == .triceps, "its main muscle can still change")
    }

    /// A type that was picked by hand normally survives a new name. Not when that name has logs.
    @Test func renamingToALoggedExerciseTakesItsWeightType() throws {
        let draft = draft("Monday\nZorg 3x10")
        let line = try #require(draft.days.first?.lines.first)
        var form = LineCorrection(correcting: line, kind: draft.kind(of: line.name), mainUnit: .kg)
        form.weightType = .bodyweight
        form.name = "Bench press"
        form.nameChanged(
            existing: DraftKind(weightType: .barbellOrMachine, mainMuscle: .chest, isWeightTypeFixed: true))
        #expect((form.weightType, form.isWeightTypeFixed) == (.barbellOrMachine, true))

        form.name = "Bench press 2"
        form.nameChanged(existing: nil)
        #expect(!form.isWeightTypeFixed)
    }

    @Test func aLoggedExerciseOpensWithAFixedType() throws {
        let draft = draft("Monday\nBench press 3x10")
        let line = try #require(draft.days.first?.lines.first)
        let form = LineCorrection(correcting: line, kind: draft.kind(of: line.name), mainUnit: .kg)
        #expect(form.isWeightTypeFixed)
    }
}
