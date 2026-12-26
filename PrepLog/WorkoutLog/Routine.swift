import Foundation

// What the workout log hands to the screens: plain copies. Changing one never changes the saved log.

nonisolated struct RoutineExercise: Hashable {
    var name: String
    var weightType: WeightType
    var mainMuscle: MainMuscle
    var sets: Int
    var repsFrom: Int
    /// The same as `repsFrom` for fixed reps.
    var repsTo: Int
    var startingWeight: Weight?
}

nonisolated struct RoutineDay: Hashable {
    var weekday: Weekday
    var title: String
    var exercises: [RoutineExercise]
}

nonisolated struct Routine: Hashable {
    let startsOn: Day
    /// From Monday to Sunday, without the rest days.
    let days: [RoutineDay]
}

/// An exercise that is already in the log.
nonisolated struct KnownExercise: Hashable {
    let name: String
    let weightType: WeightType
    let mainMuscle: MainMuscle
    /// Its weight type is then fixed, because another one would change what the logs mean (R70).
    var hasLogs = false
}

nonisolated extension String {
    /// Two exercise names with the same key are the same exercise.
    var exerciseKey: String { trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
}
