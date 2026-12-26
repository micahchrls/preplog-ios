import Foundation

// What a day's plan and logs look like to the screens: plain copies, like those in Routine.swift.

nonisolated struct WorkoutSet: Hashable {
    var reps: Int
    var weight: Weight
    var isWarmUp = false
}

/// A planned exercise and what is logged for it that day.
nonisolated struct DayExercise: Hashable {
    let planned: RoutineExercise
    /// In the order they were saved.
    let saved: [WorkoutSet]

    /// Working sets, and never more than the plan asks for (R16).
    var done: Int { min(planned.sets, saved.count { !$0.isWarmUp }) }
    var isDone: Bool { done == planned.sets }
}

nonisolated struct TrainingDay: Hashable {
    let day: Day
    let title: String
    let exercises: [DayExercise]

    var hasLogs: Bool { exercises.contains { !$0.saved.isEmpty } }
    var setsDone: Int { exercises.reduce(0) { $0 + $1.done } }
    var setsPlanned: Int { exercises.reduce(0) { $0 + $1.planned.sets } }
    var isDone: Bool { exercises.allSatisfy(\.isDone) }
}
