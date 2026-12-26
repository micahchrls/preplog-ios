import Foundation
import SwiftData
import Testing

@testable import PrepLog

@MainActor struct SaveRoutineTests {
    private let folder = TemporaryFolder()
    private let clock = TestClock()

    private let bench = RoutineExercise(
        name: "Bench press", weightType: .barbellOrMachine, mainMuscle: .chest, sets: 3, repsFrom: 10, repsTo: 10,
        startingWeight: Weight(hundredths: 8000, unit: .kg))
    private let pullUp = RoutineExercise(
        name: "Pull-up", weightType: .bodyweight, mainMuscle: .back, sets: 3, repsFrom: 8, repsTo: 12,
        startingWeight: Weight(hundredths: -2000, unit: .kg))
    private let squat = RoutineExercise(
        name: "Squat", weightType: .barbellOrMachine, mainMuscle: .quads, sets: 3, repsFrom: 5, repsTo: 5,
        startingWeight: nil)

    private var week: [RoutineDay] {
        [
            RoutineDay(weekday: .monday, title: "Legs", exercises: [squat]),
            RoutineDay(weekday: .thursday, title: "Chest and back", exercises: [pullUp, bench]),
        ]
    }

    private func openLog() throws -> WorkoutLog {
        try WorkoutLog(container: LogStore.open(at: folder.store), clock: clock.clock)
    }

    private func count<T: PersistentModel>(_ type: T.Type) throws -> Int {
        try ModelContext(LogStore.open(at: folder.store)).fetchCount(FetchDescriptor<T>())
    }

    @Test func aNewLogHasNoRoutine() throws {
        let log = try openLog()
        #expect(log.routine == nil)
        #expect(log.plan(on: log.today) == nil)
        #expect(log.nextPlan(after: log.today) == nil)
    }

    @Test func aSavedRoutineIsTheSameAfterReopening() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        let expected = Routine(startsOn: Day(number: 20_270_114), days: week)
        #expect(log.routine == expected)
        #expect(try openLog().routine == expected)
    }

    @Test func eachDayGetsThePlanOfItsWeekday() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        #expect(log.plan(on: Day(number: 20_270_114))?.title == "Chest and back")
        #expect(log.plan(on: Day(number: 20_270_115)) == nil)
        #expect(log.plan(on: Day(number: 20_270_118))?.title == "Legs")
        #expect(log.plan(on: Day(number: 20_270_107)) == nil, "a day before the first routine has no plan")
    }

    @Test func findsTheNextPlannedDay() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        let next = try #require(log.nextPlan(after: Day(number: 20_270_114)))
        #expect(next.day.number == 20_270_118)
        #expect(next.plan.title == "Legs")

        try log.saveRoutine([week[1]])
        #expect(log.nextPlan(after: Day(number: 20_270_114))?.day.number == 20_270_121, "the same day next week")
    }

    @Test func savingAgainOnTheSameDayReplacesTheRoutine() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        try log.saveRoutine([week[0]])
        #expect(try openLog().routine?.days == [week[0]])
        #expect(try count(RoutineVersion.self) == 1)
        #expect(try count(PlannedExercise.self) == 1)
        #expect(try count(Exercise.self) == 3, "exercises are never deleted")
    }

    /// The date can go back: a flight over the date line, or a wrong date that was put right.
    @Test func aRoutineSavedOnAnEarlierDayReplacesALaterOne() throws {
        let log = try openLog()
        clock.set(day: 15)
        try log.saveRoutine(week)
        clock.set(day: 14)
        try log.saveRoutine([RoutineDay(weekday: .thursday, title: "Arms", exercises: [squat])])
        for reader in [log, try openLog()] {
            #expect(reader.routine?.days.map(\.title) == ["Arms"])
            #expect(reader.plan(on: Day(number: 20_270_121))?.title == "Arms")
        }
        #expect(try count(RoutineVersion.self) == 1)
    }

    /// R11: a new routine never rewrites a day that has passed.
    @Test func aNewRoutineLeavesEarlierDaysAlone() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        clock.set(day: 21)
        try log.saveRoutine([RoutineDay(weekday: .thursday, title: "Arms", exercises: [squat])])
        for reader in [log, try openLog()] {
            #expect(reader.plan(on: Day(number: 20_270_114))?.title == "Chest and back")
            #expect(reader.plan(on: Day(number: 20_270_121))?.title == "Arms")
        }
    }

    @Test func anExerciseThatDiffersOnlyInCapitalsIsTheSame() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        var lower = bench
        lower.name = "BENCH press"
        lower.mainMuscle = .triceps
        try log.saveRoutine([RoutineDay(weekday: .friday, title: "Push", exercises: [lower])])

        let saved = try #require(log.routine?.days.first?.exercises.first)
        #expect(saved.name == "Bench press")
        #expect(saved.mainMuscle == .triceps, "the choice made in Check Routine counts")
        #expect(try count(Exercise.self) == 3)
        #expect(log.exercises["bench press"]?.mainMuscle == .triceps)
    }

    @Test func aFailedSaveChangesNothing() throws {
        try openLog().saveRoutine(week)
        let log = try WorkoutLog(
            container: LogStore.open(at: folder.store), clock: clock.clock,
            save: { _ in throw CocoaError(.fileWriteOutOfSpace) })

        #expect {
            try log.saveRoutine([week[0]])
        } throws: { error in
            if case LogError.couldNotSave = error { true } else { false }
        }
        #expect(log.routine?.days == week)
        #expect(try openLog().routine?.days == week)
    }

    @Test func refusesARoutineThatCannotBeRight() throws {
        let log = try openLog()
        var again = bench
        again.name = "bench PRESS"
        var noSets = bench
        noSets.sets = 0
        var backwards = bench
        backwards.repsTo = 8
        var assistedBench = bench
        assistedBench.startingWeight = Weight(hundredths: -2000, unit: .kg)
        let wrong: [[RoutineDay]] = [
            [],
            [RoutineDay(weekday: .monday, title: "Empty", exercises: [])],
            [RoutineDay(weekday: .monday, title: "Twice", exercises: [bench, again])],
            [week[0], week[0]],
            [RoutineDay(weekday: .monday, title: "No sets", exercises: [noSets])],
            [RoutineDay(weekday: .monday, title: "Backwards", exercises: [backwards])],
            [RoutineDay(weekday: .monday, title: "Assisted barbell", exercises: [assistedBench])],
        ]
        for days in wrong {
            #expect {
                try log.saveRoutine(days)
            } throws: { error in
                if case LogError.invalid = error { true } else { false }
            }
        }
        #expect(log.routine == nil)
        #expect(try count(RoutineVersion.self) == 0)
    }

    /// The app can stay open past midnight, so today can't be remembered from the launch.
    @Test func todayMovesOnAtMidnight() throws {
        let log = try openLog()
        try log.saveRoutine(week)
        clock.set(day: 14, hour: 23, minute: 59)
        #expect(log.plan(on: log.today)?.title == "Chest and back")
        clock.set(day: 15, hour: 0, minute: 0)
        #expect(log.today == Day(number: 20_270_115))
        #expect(log.plan(on: log.today) == nil)
    }
}

/// A clock that stands still at 17:42 on Thursday 14 January 2027, the mockup's today, until a test moves it.
@MainActor final class TestClock {
    private var now = Date.distantPast
    private let zone = TimeZone(identifier: "Europe/Amsterdam") ?? .gmt

    init() { set(day: 14, hour: 17, minute: 42) }

    var clock: AppClock { AppClock(now: { self.now }, timeZone: { self.zone }) }

    func set(day: Int, hour: Int = 12, minute: Int = 0) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute)
        now = calendar.date(from: parts) ?? .distantPast
    }
}
