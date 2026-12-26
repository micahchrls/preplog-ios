import Foundation
import SwiftData
import Testing

@testable import PrepLog

/// These use real files and reopen them, because a store in memory can't show what was really written.
@MainActor struct LogStoreTests {
    private let folder = TemporaryFolder()

    /// iOS 27.2 is reported to save children without their parent, which would lose sets without an error.
    @Test func everyRecordAndLinkSurvivesReopening() throws {
        let savedAt = Date(timeIntervalSince1970: 1_799_950_000)
        do {
            let context = ModelContext(try LogStore.open(at: folder.store))
            let row = Exercise(name: "Seated row", weightType: .barbellOrMachine, mainMuscle: .back)
            let machine = Exercise(name: "Machine row", weightType: .barbellOrMachine, mainMuscle: .back)
            let version = RoutineVersion(startsOn: Day(number: 20_270_111))
            let plannedDay = PlannedDay(weekday: .thursday, title: "Chest and back")
            let inRoutine = PlannedExercise(
                position: 0, sets: 3, repsFrom: 8, repsTo: 12, startingWeight: Weight(hundredths: 6000, unit: .kg))
            let plan = Plan(day: Day(number: 20_270_114), title: "Chest and back")
            plan.movedOrMerged = true
            plan.movedTo = 20_270_115
            let inPlan = PlannedExercise(position: 1, sets: 4, repsFrom: 10, repsTo: 10, startingWeight: nil)
            let workout = Workout(day: Day(number: 20_270_114), startsAt: savedAt)
            workout.cardHidden = true
            let log = Log(order: 0, savedAt: savedAt)
            let warmUp = LoggedSet(position: 0, reps: 12, weight: Weight(hundredths: 2000, unit: .kg), warmUp: true)
            let working = LoggedSet(position: 1, reps: 10, weight: Weight(hundredths: 11050, unit: .lb), warmUp: false)

            for model in [row, machine, version, plannedDay, inRoutine, plan, inPlan, workout, log, warmUp, working]
                as [any PersistentModel]
            {
                context.insert(model)
            }
            plannedDay.version = version
            inRoutine.plannedDay = plannedDay
            inRoutine.exercise = row
            inPlan.plan = plan
            inPlan.exercise = row
            workout.plan = plan
            log.workout = workout
            log.exercise = machine
            log.insteadOf = row
            warmUp.log = log
            working.log = log
            try context.save()
        }

        let context = ModelContext(try LogStore.open(at: folder.store))
        let version = try #require(try context.fetch(FetchDescriptor<RoutineVersion>()).only)
        #expect(version.startsOn == 20_270_111)
        let plannedDay = try #require(version.days.only)
        #expect(plannedDay.weekday == 4)
        #expect(plannedDay.title == "Chest and back")
        let inRoutine = try #require(plannedDay.exercises.only)
        #expect((inRoutine.position, inRoutine.sets, inRoutine.repsFrom, inRoutine.repsTo) == (0, 3, 8, 12))
        #expect((inRoutine.startingWeight, inRoutine.startingUnitRaw) == (6000, "kg"))
        #expect(inRoutine.plan == nil)

        let workout = try #require(try context.fetch(FetchDescriptor<Workout>()).only)
        #expect((workout.day, workout.startsAt, workout.cardHidden) == (20_270_114, savedAt, true))
        let plan = try #require(workout.plan)
        #expect(plan.workout === workout)
        #expect((plan.day, plan.title) == (20_270_114, "Chest and back"))
        #expect((plan.movedOrMerged, plan.movedTo) == (true, 20_270_115))
        let inPlan = try #require(plan.exercises.only)
        #expect((inPlan.position, inPlan.sets, inPlan.startingWeight, inPlan.startingUnitRaw) == (1, 4, nil, nil))
        #expect(inPlan.plannedDay == nil)

        let log = try #require(workout.logs.only)
        #expect((log.order, log.savedAt) == (0, savedAt))
        let done = try #require(log.exercise)
        let replaced = try #require(log.insteadOf)
        #expect((done.name, done.weightTypeRaw, done.mainMuscleRaw) == ("Machine row", "barbellOrMachine", "back"))
        #expect(replaced.name == "Seated row")
        #expect(done.logs.only === log && done.replacedIn.isEmpty)
        #expect(replaced.replacedIn.only === log && replaced.logs.isEmpty)
        #expect(replaced.plannedAs.count == 2)

        let sets = log.sets.sorted { $0.position < $1.position }
        #expect(sets.map(\.reps) == [12, 10])
        #expect(sets.map(\.weight) == [2000, 11050])
        #expect(sets.map(\.unitRaw) == ["kg", "lb"])
        #expect(sets.map(\.warmUp) == [true, false])
    }

    @Test func deletingAVersionKeepsItsExercises() throws {
        let context = ModelContext(try LogStore.open(at: folder.store))
        let version = RoutineVersion(startsOn: Day(number: 20_270_111))
        let day = PlannedDay(weekday: .monday, title: "Legs")
        let planned = PlannedExercise(position: 0, sets: 3, repsFrom: 5, repsTo: 5, startingWeight: nil)
        let squat = Exercise(name: "Squat", weightType: .barbellOrMachine, mainMuscle: .quads)
        for model in [version, day, planned, squat] as [any PersistentModel] { context.insert(model) }
        day.version = version
        planned.plannedDay = day
        planned.exercise = squat
        try context.save()

        context.delete(version)
        try context.save()

        let reopened = ModelContext(try LogStore.open(at: folder.store))
        #expect(try reopened.fetchCount(FetchDescriptor<PlannedDay>()) == 0)
        #expect(try reopened.fetchCount(FetchDescriptor<PlannedExercise>()) == 0)
        #expect(try reopened.fetch(FetchDescriptor<Exercise>()).map(\.name) == ["Squat"])
    }

    /// The one thing that must never happen is an empty log in place of one that can't be read.
    @Test func aFileThatCannotBeOpenedIsLeftAlone() throws {
        let junk = Data("this is not a database".utf8)
        try junk.write(to: folder.store)
        #expect(throws: (any Error).self) { try LogStore.open(at: folder.store) }
        #expect(try Data(contentsOf: folder.store) == junk)
    }

    @Test func createsItsFolderOnTheFirstLaunch() throws {
        let store = folder.url.appending(path: "New/log.store")
        _ = try LogStore.open(at: store)
        #expect(FileManager.default.fileExists(atPath: store.path()))
    }
}
