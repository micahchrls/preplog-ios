import Foundation

/// How an exercise's weight is counted (ADR 0002). The raw values are saved in the log: never rename them.
nonisolated enum WeightType: String, CaseIterable {
    case barbellOrMachine, dumbbell, bodyweight

    var name: String {
        switch self {
        case .barbellOrMachine: "Barbell/machine"
        case .dumbbell: "Dumbbell"
        case .bodyweight: "Bodyweight"
        }
    }
}

/// The one muscle group an exercise counts towards. The raw values are saved in the log: never rename them.
nonisolated enum MainMuscle: String, CaseIterable {
    case chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, abs

    var name: String { rawValue.capitalized }
}
