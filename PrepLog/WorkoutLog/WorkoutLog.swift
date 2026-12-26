import Foundation
import SwiftData

/// Where the time comes from, so tests can set it.
struct AppClock {
    var now: () -> Date
    var timeZone: () -> TimeZone

    static let system = AppClock(now: { Date() }, timeZone: { .current })
}

enum LogError: Error {
    /// Something that must never be saved. The screens prevent it, so this is a mistake in the app.
    case invalid
    /// Nothing was written.
    case couldNotSave(any Error)
    /// The file holds something this version of the app doesn't understand.
    case unreadable
}

/// The saved log and every rule about it. The only code that reads or writes the store.
///
/// Each action checks, writes everything in one save, and only then changes what the screens see.
@Observable final class WorkoutLog {
    /// Known exercises, by `exerciseKey`.
    private(set) var exercises: [String: KnownExercise] = [:]
    /// Every routine version, oldest first.
    private var routines: [Routine] = []

    @ObservationIgnored private let container: ModelContainer
    @ObservationIgnored private let clock: AppClock
    @ObservationIgnored private let save: (ModelContext) throws -> Void

    init(
        container: ModelContainer, clock: AppClock = .system,
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        self.container = container
        self.clock = clock
        self.save = save
        try load(from: newContext())
    }

    var today: Day { Day(clock.now(), in: clock.timeZone()) }

    /// The newest routine.
    var routine: Routine? { routines.last }

    /// What the routine that applied on that day planned for it, or nil for a rest day.
    func plan(on day: Day) -> RoutineDay? {
        routines.last { $0.startsOn <= day }?.days.first { $0.weekday == day.weekday }
    }

    /// The first planned day in the week after `day`.
    func nextPlan(after day: Day) -> (day: Day, plan: RoutineDay)? {
        for offset in 1...7 {
            let next = day.adding(days: offset)
            if let plan = plan(on: next) { return (next, plan) }
        }
        return nil
    }

    /// Saves a routine that starts today. An earlier one stays, so earlier days keep their plan.
    @discardableResult
    func saveRoutine(_ days: [RoutineDay]) throws -> Routine {
        guard Self.isValid(days) else { throw LogError.invalid }
        let today = today
        let context = newContext()
        do {
            try write(days, startingOn: today, in: context)
            try save(context)
        } catch {
            // The context goes away with everything in it, so there is nothing to undo.
            throw LogError.couldNotSave(error)
        }
        // Read back from the file, so the screens show what was really written.
        do {
            try load(from: newContext())
        } catch {
            // Never the error itself, because the screen would then say that nothing was saved.
            throw LogError.unreadable
        }
        guard let saved = routine else { throw LogError.unreadable }
        return saved
    }

    // MARK: Writing

    private func write(_ days: [RoutineDay], startingOn day: Day, in context: ModelContext) throws {
        let number = day.number
        // Later ones too: after a flight or a corrected date, one can start "tomorrow" and would win from then on.
        let replaced = FetchDescriptor<RoutineVersion>(predicate: #Predicate { $0.startsOn >= number })
        for version in try context.fetch(replaced) { context.delete(version) }

        var known = Dictionary(
            try context.fetch(FetchDescriptor<Exercise>()).map { ($0.name.exerciseKey, $0) },
            uniquingKeysWith: { a, _ in a }
        )
        let version = RoutineVersion(startsOn: day)
        context.insert(version)
        for day in days {
            let plannedDay = PlannedDay(weekday: day.weekday, title: day.title)
            context.insert(plannedDay)
            plannedDay.version = version
            for (position, item) in day.exercises.enumerated() {
                let exercise = known[item.name.exerciseKey] ?? newExercise(item, in: context)
                known[item.name.exerciseKey] = exercise
                exercise.weightTypeRaw = item.weightType.rawValue
                exercise.mainMuscleRaw = item.mainMuscle.rawValue

                let planned = PlannedExercise(
                    position: position, sets: item.sets, repsFrom: item.repsFrom, repsTo: item.repsTo,
                    startingWeight: item.startingWeight)
                context.insert(planned)
                planned.plannedDay = plannedDay
                planned.exercise = exercise
            }
        }
    }

    private func newExercise(_ item: RoutineExercise, in context: ModelContext) -> Exercise {
        let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let exercise = Exercise(name: name, weightType: item.weightType, mainMuscle: item.mainMuscle)
        context.insert(exercise)
        return exercise
    }

    private static func isValid(_ days: [RoutineDay]) -> Bool {
        guard !days.isEmpty, Set(days.map(\.weekday)).count == days.count else { return false }
        return days.allSatisfy { day in
            !day.exercises.isEmpty
                && Set(day.exercises.map(\.name.exerciseKey)).count == day.exercises.count
                && day.exercises.allSatisfy { item in
                    !item.name.exerciseKey.isEmpty && item.sets >= 1 && item.repsFrom >= 1
                        && item.repsTo >= item.repsFrom
                        && item.startingWeight?.isAllowed(for: item.weightType) != false
                }
        }
    }

    // MARK: Reading

    /// A fresh one for every action. It never saves by itself.
    private func newContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    /// Reads everything before changing anything, so a failure leaves the screens as they were.
    private func load(from context: ModelContext) throws {
        let exercises = try context.fetch(FetchDescriptor<Exercise>()).map { try Self.known($0) }
        let versions = try context.fetch(FetchDescriptor<RoutineVersion>(sortBy: [SortDescriptor(\.startsOn)]))
        let routines = try versions.map { try Self.routine($0) }
        self.exercises = Dictionary(exercises.map { ($0.name.exerciseKey, $0) }, uniquingKeysWith: { a, _ in a })
        self.routines = routines
    }

    private static func known(_ exercise: Exercise) throws -> KnownExercise {
        guard let weightType = WeightType(rawValue: exercise.weightTypeRaw),
            let mainMuscle = MainMuscle(rawValue: exercise.mainMuscleRaw)
        else { throw LogError.unreadable }
        return KnownExercise(name: exercise.name, weightType: weightType, mainMuscle: mainMuscle)
    }

    /// A routine without days, or a day without exercises, was never saved like that. Something is missing.
    private static func routine(_ version: RoutineVersion) throws -> Routine {
        let days = try version.days.sorted { $0.weekday < $1.weekday }.map { day in
            let exercises = try day.exercises.sorted { $0.position < $1.position }.map { try planned($0) }
            guard let weekday = Weekday(rawValue: day.weekday), !exercises.isEmpty else { throw LogError.unreadable }
            return RoutineDay(weekday: weekday, title: day.title, exercises: exercises)
        }
        guard !days.isEmpty else { throw LogError.unreadable }
        return Routine(startsOn: Day(number: version.startsOn), days: days)
    }

    private static func planned(_ planned: PlannedExercise) throws -> RoutineExercise {
        guard let exercise = planned.exercise else { throw LogError.unreadable }
        let known = try known(exercise)
        var startingWeight: Weight?
        if let hundredths = planned.startingWeight {
            guard let unit = planned.startingUnitRaw.flatMap(WeightUnit.init(rawValue:)) else {
                throw LogError.unreadable
            }
            startingWeight = Weight(hundredths: hundredths, unit: unit)
        }
        return RoutineExercise(
            name: known.name, weightType: known.weightType, mainMuscle: known.mainMuscle, sets: planned.sets,
            repsFrom: planned.repsFrom, repsTo: planned.repsTo, startingWeight: startingWeight)
    }
}
