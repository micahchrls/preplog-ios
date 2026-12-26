import Foundation
import SwiftData
import Testing

@testable import PrepLog

@MainActor struct SaveLogTests {
    private let folder = TemporaryFolder()
    private let clock = TestClock()
    private let thursday = Day(number: 20_270_114)

    private let bench = RoutineExercise(
        name: "Bench press", weightType: .barbellOrMachine, mainMuscle: .chest, sets: 3, repsFrom: 10, repsTo: 10,
        startingWeight: Weight(hundredths: 8000, unit: .kg))
    private let press = RoutineExercise(
        name: "Incline dumbbell press", weightType: .dumbbell, mainMuscle: .chest, sets: 3, repsFrom: 8, repsTo: 12,
        startingWeight: nil)
    private let pullUp = RoutineExercise(
        name: "Pull-up", weightType: .bodyweight, mainMuscle: .back, sets: 4, repsFrom: 8, repsTo: 8,
        startingWeight: Weight(hundredths: -2000, unit: .kg))

    private var week: [RoutineDay] {
        [RoutineDay(weekday: .thursday, title: "Chest and back", exercises: [pullUp, bench, press])]
    }

    private func openLog(save: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws -> WorkoutLog {
        try WorkoutLog(container: LogStore.open(at: folder.store), clock: clock.clock, save: save)
    }

    private func logWithRoutine() throws -> WorkoutLog {
        let log = try openLog()
        try log.saveRoutine(week)
        return log
    }

    /// What is in the file, read by a store of its own.
    private func fetch<T: PersistentModel>(_ type: T.Type) throws -> [T] {
        try ModelContext(LogStore.open(at: folder.store)).fetch(FetchDescriptor<T>())
    }

    private func set(_ reps: Int, _ hundredths: Int, _ unit: WeightUnit = .kg, warmUp: Bool = false) -> WorkoutSet {
        WorkoutSet(reps: reps, weight: Weight(hundredths: hundredths, unit: unit), isWarmUp: warmUp)
    }

    private func exercise(_ name: String, in log: WorkoutLog, on day: Day? = nil) throws -> DayExercise {
        let training = try #require(log.trainingDay(on: day ?? thursday))
        return try #require(training.exercises.first { $0.planned.name == name })
    }

    @Test func aDayWithoutLogsShowsItsPlan() throws {
        let log = try logWithRoutine()
        let day = try #require(log.trainingDay(on: thursday))
        #expect((day.day, day.title, day.hasLogs, day.isDone) == (thursday, "Chest and back", false, false))
        #expect((day.setsDone, day.setsPlanned) == (0, 10))
        #expect(day.exercises.map(\.planned) == [pullUp, bench, press])
        #expect(log.trainingDay(on: Day(number: 20_270_115)) == nil, "a rest day has no plan")
    }

    @Test func theFirstLogCreatesTheWorkoutAndItsOwnPlan() throws {
        try logWithRoutine().saveLog([set(10, 8000), set(8, 8250)], of: "Bench press", on: thursday)

        let workout = try #require(try fetch(Workout.self).only)
        #expect((workout.day, workout.startsAt) == (20_270_114, clock.clock.now()))
        let plan = try #require(workout.plan)
        #expect((plan.day, plan.title, plan.movedOrMerged, plan.movedTo) == (20_270_114, "Chest and back", false, nil))
        let copies = plan.exercises.sorted { $0.position < $1.position }
        #expect(copies.map { $0.exercise?.name } == ["Pull-up", "Bench press", "Incline dumbbell press"])
        #expect(copies.map(\.sets) == [4, 3, 3])
        #expect(copies.map(\.repsFrom) == [8, 10, 8])
        #expect(copies.map(\.repsTo) == [8, 10, 12])
        #expect(copies.map(\.startingWeight) == [-2000, 8000, nil])
        #expect(copies.map(\.startingUnitRaw) == ["kg", "kg", nil])
        #expect(copies.allSatisfy { $0.plannedDay == nil })

        let log = try #require(workout.logs.only)
        #expect((log.order, log.savedAt) == (0, clock.clock.now()))
        #expect(log.exercise?.name == "Bench press")
        #expect(log.insteadOf == nil)
        let sets = log.sets.sorted { $0.position < $1.position }
        #expect(sets.map(\.reps) == [10, 8])
        #expect(sets.map(\.weight) == [8000, 8250])
        #expect(sets.map(\.unitRaw) == ["kg", "kg"])
        #expect(sets.map(\.warmUp) == [false, false])

        let inRoutine = try #require(try fetch(PlannedDay.self).only).exercises
        #expect(inRoutine.count == 3, "the routine keeps its own")
        #expect(try fetch(Exercise.self).count == 3)
    }

    @Test func aSecondLogJoinsTheSameWorkout() throws {
        let log = try logWithRoutine()
        let start = clock.clock.now()
        try log.saveLog([set(10, 8000)], of: "Bench press", on: thursday)
        clock.set(day: 14, hour: 18, minute: 5)
        try openLog().saveLog([set(10, 3000)], of: "Incline dumbbell press", on: thursday)

        let workout = try #require(try fetch(Workout.self).only)
        #expect(workout.startsAt == start)
        #expect(try fetch(Plan.self).count == 1)
        let logs = workout.logs.sorted { $0.order < $1.order }
        #expect(logs.map(\.order) == [0, 1])
        #expect(logs.map(\.savedAt) == [start, clock.clock.now()])
    }

    /// R16
    @Test func anExerciseIsDoneOnlyWhenItsPlannedSetsAreIn() throws {
        let log = try logWithRoutine()
        try log.saveLog([set(10, 8000), set(9, 8000)], of: "Bench press", on: thursday)
        var bench = try exercise("Bench press", in: log)
        #expect((bench.done, bench.isDone) == (2, false))

        try log.saveLog([set(8, 7500)], of: "Bench press", on: thursday)
        bench = try exercise("Bench press", in: log)
        #expect((bench.done, bench.isDone) == (3, true))

        try log.saveLog([set(12, 6000)], of: "Bench press", on: thursday)
        for reader in [log, try openLog()] {
            let bench = try exercise("Bench press", in: reader)
            #expect((bench.done, bench.isDone) == (3, true), "an extra set never counts as more than the plan")
            #expect(bench.saved == [set(10, 8000), set(9, 8000), set(8, 7500), set(12, 6000)])
            let day = try #require(reader.trainingDay(on: thursday))
            #expect((day.setsDone, day.setsPlanned, day.hasLogs, day.isDone) == (3, 10, true, false))
        }
    }

    @Test func theDayIsDoneWhenEveryExerciseIs() throws {
        let log = try logWithRoutine()
        for exercise in week[0].exercises {
            try log.saveLog(Array(repeating: set(8, 2000), count: exercise.sets), of: exercise.name, on: thursday)
        }
        let day = try #require(log.trainingDay(on: thursday))
        #expect((day.setsDone, day.isDone) == (10, true))
    }

    @Test func warmUpsDoNotCount() throws {
        let log = try logWithRoutine()
        try log.saveLog([set(12, 2000, warmUp: true), set(10, 8000)], of: "Bench press", on: thursday)
        let bench = try exercise("Bench press", in: try openLog())
        #expect(bench.saved == [set(12, 2000, warmUp: true), set(10, 8000)])
        #expect(bench.done == 1)
    }

    /// R2 and R63
    @Test func weightsKeepTheirUnitAndSign() throws {
        let log = try logWithRoutine()
        let bars = [set(5, 10_000, .lb), set(5, 0), set(5, 8250)]
        let pullUps = [set(8, -2000), set(8, 0), set(8, 500)]
        try log.saveLog(bars, of: "Bench press", on: thursday)
        try log.saveLog(pullUps, of: "pull-up", on: thursday)
        for reader in [log, try openLog()] {
            #expect(try exercise("Bench press", in: reader).saved == bars)
            #expect(try exercise("Pull-up", in: reader).saved == pullUps)
        }
    }

    /// The form can be open while midnight passes. The sets belong to the plan it showed.
    @Test func aLogGoesToTheDayItWasOpenedFor() throws {
        let log = try logWithRoutine()
        clock.set(day: 15, hour: 0, minute: 5)
        try log.saveLog([set(10, 8000)], of: "Bench press", on: thursday)

        let workout = try #require(try fetch(Workout.self).only)
        #expect((workout.day, workout.startsAt) == (20_270_114, nil), "the day was over, so it isn't a start time")
        #expect(try exercise("Bench press", in: log).done == 1)
        #expect(log.trainingDay(on: log.today) == nil)
    }

    @Test func aFailedSaveWritesNothing() throws {
        _ = try logWithRoutine()
        let log = try openLog(save: { _ in throw CocoaError(.fileWriteOutOfSpace) })
        let before = log.trainingDay(on: thursday)

        #expect {
            try log.saveLog([set(10, 8000)], of: "Bench press", on: thursday)
        } throws: { error in
            if case LogError.couldNotSave = error { true } else { false }
        }
        #expect(log.trainingDay(on: thursday) == before)
        #expect(try fetch(Workout.self).isEmpty)
        #expect(try fetch(Plan.self).isEmpty)
        #expect(try fetch(LoggedSet.self).isEmpty)
    }

    /// Today still shows the exercise without its sets then, so entering them again would save them twice.
    @Test func nothingMoreIsSavedOnceAReadBackFailed() throws {
        _ = try logWithRoutine()
        let log = try openLog { context in
            try context.save()
            for set in try context.fetch(FetchDescriptor<LoggedSet>()) { set.unitRaw = "stone" }
            try context.save()
        }
        #expect {
            try log.saveLog([set(10, 8000)], of: "Bench press", on: thursday)
        } throws: { error in
            if case LogError.unreadable = error { true } else { false }
        }
        #expect {
            try log.saveLog([set(10, 8000)], of: "Bench press", on: thursday)
        } throws: { error in
            if case LogError.needsReopening = error { true } else { false }
        }
        #expect(try fetch(Log.self).count == 1)
    }

    /// R10 and R58. The form prevents all of these.
    @Test func refusesWhatMustNeverBeSaved() throws {
        let log = try logWithRoutine()
        let wrong: [(sets: [WorkoutSet], name: String)] = [
            ([], "Bench press"),
            ([set(10, 8000), set(0, 8000)], "Bench press"),
            ([set(10, -2000)], "Bench press"),
            ([set(10, 0)], "Incline dumbbell press"),
            ([set(10, 8000)], "Squat"),
        ]
        for (sets, name) in wrong {
            #expect {
                try log.saveLog(sets, of: name, on: thursday)
            } throws: { error in
                if case LogError.invalid = error { true } else { false }
            }
        }
        #expect(throws: LogError.self, "a rest day has no plan yet to log against") {
            try log.saveLog([set(10, 8000)], of: "Bench press", on: Day(number: 20_270_115))
        }
        #expect(try fetch(Workout.self).isEmpty)
    }
}
