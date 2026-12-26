import CoreData
import Foundation
import SwiftData
import Testing

@testable import PrepLog

/// Real logs start with this version of the saved log, so a file from it has to open in every later one.
///
/// `Fixtures/first-version.store` was written once, by this app on iOS 27.3, with made-up logs. If this test fails after a
/// change to `LogSchemaV1`, undo that change and add a new version with a migration. Never replace the file.
@MainActor struct FirstVersionTests {
    private final class InThisBundle {}
    private let folder = TemporaryFolder()

    private func set(_ reps: Int, _ hundredths: Int, _ unit: WeightUnit = .kg) -> WorkoutSet {
        WorkoutSet(reps: reps, weight: Weight(hundredths: hundredths, unit: unit))
    }

    private func original() throws -> URL {
        try #require(Bundle(for: InThisBundle.self).url(forResource: "first-version", withExtension: "store"))
    }

    /// SwiftData silently accepts some edits, such as a new optional field. A later migration would then start from a
    /// version that no saved file has.
    @Test func theFirstVersionWasNeverEdited() throws {
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: try original())
        let model = try #require(NSManagedObjectModel.makeManagedObjectModel(for: LogSchemaV1.models))
        #expect(model.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata))
    }

    @Test func aFileFromTheFirstVersionStillOpens() throws {
        try FileManager.default.copyItem(at: try original(), to: folder.store)

        let log = try WorkoutLog(container: LogStore.open(at: folder.store), clock: TestClock().clock)
        let routine = try #require(log.routine)
        #expect(routine.startsOn == Day(number: 20_270_114))
        #expect(routine.days.map(\.title) == ["Legs", "Chest and back"])
        #expect(
            routine.days[1].exercises == [
                RoutineExercise(
                    name: "Bench press", weightType: .barbellOrMachine, mainMuscle: .chest, sets: 3, repsFrom: 10,
                    repsTo: 10, startingWeight: Weight(hundredths: 8000, unit: .kg)),
                RoutineExercise(
                    name: "Seated row", weightType: .barbellOrMachine, mainMuscle: .back, sets: 3, repsFrom: 8,
                    repsTo: 12, startingWeight: nil),
                RoutineExercise(
                    name: "Pull-up", weightType: .bodyweight, mainMuscle: .back, sets: 2, repsFrom: 8, repsTo: 8,
                    startingWeight: Weight(hundredths: -2000, unit: .kg)),
            ])
        let day = try #require(log.trainingDay(on: Day(number: 20_270_114)))
        #expect(day.exercises.map(\.planned) == routine.days[1].exercises)
        #expect(day.exercises.map(\.saved) == [[set(10, 8000), set(8, 8250)], [], [set(8, -2000), set(6, 0)]])
        #expect(log.exercises["pull-up"]?.hasLogs == true)

        let savedAt = TestClock().clock.now()
        let context = ModelContext(try LogStore.open(at: folder.store))
        let workout = try #require(try context.fetch(FetchDescriptor<Workout>()).only)
        #expect((workout.startsAt, workout.cardHidden) == (savedAt, true))
        let plan = try #require(workout.plan)
        #expect((plan.movedOrMerged, plan.movedTo) == (true, nil))
        let swap = try #require(workout.logs.first { $0.insteadOf != nil })
        #expect((swap.order, swap.savedAt) == (1, savedAt))
        #expect((swap.exercise?.name, swap.insteadOf?.name) == ("Machine row", "Seated row"))
        let sets = swap.sets.sorted { $0.position < $1.position }
        #expect(sets.map(\.reps) == [12, 10])
        #expect(sets.map(\.weight) == [2000, 11_050])
        #expect(sets.map(\.unitRaw) == ["kg", "lb"])
        #expect(sets.map(\.warmUp) == [true, false])
        let moved = try #require(try context.fetch(FetchDescriptor<Plan>()).first { $0.movedTo != nil })
        #expect((moved.day, moved.movedTo, moved.exercises.count) == (20_270_111, 20_270_114, 1))
    }
}
