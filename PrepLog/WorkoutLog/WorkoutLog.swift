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
    /// Nothing was written, because an earlier save couldn't be read back. Opening the app again reads it.
    case needsReopening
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
    /// Days with their own copy of the plan, by date.
    private var begunDays: [Day: TrainingDay] = [:]
    /// Something was written but couldn't be read back, so what the screens show is out of date.
    @ObservationIgnored private var isOutOfDate = false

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

    /// The day's own plan once it has begun. Before that, what the routine that applied then planned, or nil for a
    /// rest day.
    func plan(on day: Day) -> RoutineDay? {
        if let begun = begunDays[day] {
            return RoutineDay(weekday: day.weekday, title: begun.title, exercises: begun.exercises.map(\.planned))
        }
        return routines.last { $0.startsOn <= day }?.days.first { $0.weekday == day.weekday }
    }

    /// The day's plan with what is logged against it, or nil without a plan.
    func trainingDay(on day: Day) -> TrainingDay? {
        begunDays[day]
            ?? plan(on: day).map { plan in
                TrainingDay(
                    day: day, title: plan.title, exercises: plan.exercises.map { DayExercise(planned: $0, saved: []) })
            }
    }

    /// The first planned day in the week after `day`.
    func nextPlan(after day: Day) -> (day: Day, plan: RoutineDay)? {
        for offset in 1...7 {
            let next = day.adding(days: offset)
            if let plan = plan(on: next) { return (next, plan) }
        }
        return nil
    }

    /// Saves a routine that starts today, or tomorrow if today already has a log (R93). An earlier one stays, so
    /// earlier days keep their plan.
    @discardableResult
    func saveRoutine(_ days: [RoutineDay]) throws -> Routine {
        guard Self.isValid(days), keepsWeightTypes(days) else { throw LogError.invalid }
        let today = today
        let start = trainingDay(on: today)?.hasLogs == true ? today.adding(days: 1) : today
        try saveOnce {
            try write(days, startingOn: start, in: $0)
        } thenRead: {
            try load(from: $0)
        }
        guard let saved = routine else { throw LogError.unreadable }
        return saved
    }

    /// Adds sets to an exercise in that day's plan, as a new log. The day's first log creates its workout.
    ///
    /// `day` is the day the sets were entered for, which is no longer today if midnight passed meanwhile.
    func saveLog(_ sets: [WorkoutSet], of name: String, on day: Day) throws {
        guard let plan = plan(on: day),
            let planned = plan.exercises.first(where: { $0.name.exerciseKey == name.exerciseKey }),
            !sets.isEmpty,
            sets.allSatisfy({ $0.reps >= 1 && $0.weight.isAllowed(for: planned.weightType) })
        else { throw LogError.invalid }
        try saveOnce { context in
            let exercises = try exercisesByKey(in: context)
            let workout = try workout(on: day, plan: plan, exercises: exercises, in: context)
            let log = Log(order: (workout.logs.map(\.order).max() ?? -1) + 1, savedAt: clock.now())
            context.insert(log)
            log.workout = workout
            log.exercise = try Self.found(planned.name, in: exercises)
            for (position, item) in sets.enumerated() {
                let set = LoggedSet(position: position, reps: item.reps, weight: item.weight, warmUp: item.isWarmUp)
                context.insert(set)
                set.log = log
            }
        } thenRead: { context in
            let number = day.number
            let plans = try context.fetch(FetchDescriptor<Plan>(predicate: #Predicate { $0.day == number }))
            guard let plan = plans.first else { throw LogError.unreadable }
            begunDays[day] = try Self.trainingDay(
                plan, planned: plan.exercises, logs: plan.workout?.logs ?? [], setsOf: { $0.sets })
            exercises[name.exerciseKey]?.hasLogs = true
        }
    }

    // MARK: Writing

    /// Everything one action writes goes into one save, and the screens then show what is really in the file.
    private func saveOnce(_ write: (ModelContext) throws -> Void, thenRead read: (ModelContext) throws -> Void) throws {
        // The screens still ask for what was just saved, so it would be entered and saved twice.
        guard !isOutOfDate else { throw LogError.needsReopening }
        let context = newContext()
        do {
            try write(context)
            try save(context)
        } catch {
            // The context goes away with everything in it, so there is nothing to undo.
            throw LogError.couldNotSave(error)
        }
        do {
            try read(newContext())
        } catch {
            isOutOfDate = true
            // Never the error itself, because the screen would then say that nothing was saved.
            throw LogError.unreadable
        }
    }

    /// The day's workout, or a new one with its own copy of the plan (R11, R12).
    private func workout(
        on day: Day, plan: RoutineDay, exercises: [String: Exercise], in context: ModelContext
    ) throws -> Workout {
        let number = day.number
        if let workout = try context.fetch(FetchDescriptor<Workout>(predicate: #Predicate { $0.day == number })).first {
            return workout
        }
        let workout = Workout(day: day, startsAt: day == today ? clock.now() : nil)
        context.insert(workout)
        let copy = Plan(day: day, title: plan.title)
        context.insert(copy)
        workout.plan = copy
        for (position, item) in plan.exercises.enumerated() {
            let planned = insertPlanned(item, at: position, in: context)
            planned.plan = copy
            planned.exercise = try Self.found(item.name, in: exercises)
        }
        return workout
    }

    private func insertPlanned(_ item: RoutineExercise, at position: Int, in context: ModelContext) -> PlannedExercise {
        let planned = PlannedExercise(
            position: position, sets: item.sets, repsFrom: item.repsFrom, repsTo: item.repsTo,
            startingWeight: item.startingWeight)
        context.insert(planned)
        return planned
    }

    private func exercisesByKey(in context: ModelContext) throws -> [String: Exercise] {
        Dictionary(
            try context.fetch(FetchDescriptor<Exercise>()).map { ($0.name.exerciseKey, $0) },
            uniquingKeysWith: { a, _ in a })
    }

    private static func found(_ name: String, in exercises: [String: Exercise]) throws -> Exercise {
        guard let exercise = exercises[name.exerciseKey] else { throw LogError.unreadable }
        return exercise
    }

    private func write(_ days: [RoutineDay], startingOn day: Day, in context: ModelContext) throws {
        let number = day.number
        // Later ones too: after a flight or a corrected date, one can start "tomorrow" and would win from then on.
        let replaced = FetchDescriptor<RoutineVersion>(predicate: #Predicate { $0.startsOn >= number })
        for version in try context.fetch(replaced) { context.delete(version) }

        var known = try exercisesByKey(in: context)
        let version = RoutineVersion(startsOn: day)
        context.insert(version)
        for day in days {
            let plannedDay = PlannedDay(weekday: day.weekday, title: day.title)
            context.insert(plannedDay)
            plannedDay.version = version
            for (position, item) in day.exercises.enumerated() {
                let exercise = known[item.name.exerciseKey] ?? newExercise(item, in: context)
                known[item.name.exerciseKey] = exercise
                if exercise.weightTypeRaw != item.weightType.rawValue {
                    forgetStartingWeights(of: exercise, from: today)
                }
                exercise.weightTypeRaw = item.weightType.rawValue
                exercise.mainMuscleRaw = item.mainMuscle.rawValue

                let planned = insertPlanned(item, at: position, in: context)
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

    /// Today's own plan would otherwise start the Log form with a number that meant something else: 80 kg on a barbell
    /// isn't 80 kg added to a pull-up. Earlier days keep their plan (R11).
    private func forgetStartingWeights(of exercise: Exercise, from today: Day) {
        for planned in exercise.plannedAs {
            guard let plan = planned.plan, plan.day >= today.number else { continue }
            planned.startingWeight = nil
            planned.startingUnitRaw = nil
        }
    }

    /// An exercise with logs keeps its weight type, because another one would change what those logs mean (R70).
    private func keepsWeightTypes(_ days: [RoutineDay]) -> Bool {
        days.flatMap(\.exercises).allSatisfy { item in
            guard let known = exercises[item.name.exerciseKey], known.hasLogs else { return true }
            return known.weightType == item.weightType
        }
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
        let logged = Set(try context.fetch(FetchDescriptor<Log>()).compactMap { $0.exercise?.persistentModelID })
        let exercises = try context.fetch(FetchDescriptor<Exercise>()).map {
            try Self.known($0, hasLogs: logged.contains($0.persistentModelID))
        }
        let versions = try context.fetch(FetchDescriptor<RoutineVersion>(sortBy: [SortDescriptor(\.startsOn)]))
        let routines = try versions.map { try Self.routine($0) }
        let begunDays = try begunDays(in: context)
        self.exercises = Dictionary(exercises.map { ($0.name.exerciseKey, $0) }, uniquingKeysWith: { a, _ in a })
        self.routines = routines
        self.begunDays = Dictionary(begunDays.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
    }

    private static func known(_ exercise: Exercise, hasLogs: Bool = false) throws -> KnownExercise {
        guard let weightType = WeightType(rawValue: exercise.weightTypeRaw),
            let mainMuscle = MainMuscle(rawValue: exercise.mainMuscleRaw)
        else { throw LogError.unreadable }
        return KnownExercise(
            name: exercise.name, weightType: weightType, mainMuscle: mainMuscle, hasLogs: hasLogs)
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

    /// Reads each table once and groups it here. Following every link instead takes four times as long.
    private func begunDays(in context: ModelContext) throws -> [TrainingDay] {
        let sets = Dictionary(grouping: try context.fetch(FetchDescriptor<LoggedSet>())) { $0.log?.persistentModelID }
        let logs = Dictionary(grouping: try context.fetch(FetchDescriptor<Log>())) { $0.workout?.persistentModelID }
        let planned = Dictionary(grouping: try context.fetch(FetchDescriptor<PlannedExercise>())) {
            $0.plan?.persistentModelID
        }
        return try context.fetch(FetchDescriptor<Plan>()).map { plan in
            try Self.trainingDay(
                plan, planned: planned[plan.persistentModelID] ?? [],
                logs: plan.workout.flatMap { logs[$0.persistentModelID] } ?? [],
                setsOf: { sets[$0.persistentModelID] ?? [] })
        }
    }

    private static func trainingDay(
        _ plan: Plan, planned: [PlannedExercise], logs: [Log], setsOf: (Log) -> [LoggedSet]
    ) throws -> TrainingDay {
        var saved: [String: [WorkoutSet]] = [:]
        for log in logs.sorted(by: { $0.order < $1.order }) {
            let sets = setsOf(log)
            guard let exercise = log.exercise, !sets.isEmpty else { throw LogError.unreadable }
            saved[exercise.name.exerciseKey, default: []] += try sets.sorted { $0.position < $1.position }
                .map { try workoutSet($0) }
        }
        let exercises = try planned.sorted { $0.position < $1.position }.map {
            let planned = try Self.planned($0)
            return DayExercise(planned: planned, saved: saved[planned.name.exerciseKey] ?? [])
        }
        guard !exercises.isEmpty else { throw LogError.unreadable }
        return TrainingDay(day: Day(number: plan.day), title: plan.title, exercises: exercises)
    }

    private static func workoutSet(_ set: LoggedSet) throws -> WorkoutSet {
        guard let unit = WeightUnit(rawValue: set.unitRaw) else { throw LogError.unreadable }
        return WorkoutSet(reps: set.reps, weight: Weight(hundredths: set.weight, unit: unit), isWarmUp: set.warmUp)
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
