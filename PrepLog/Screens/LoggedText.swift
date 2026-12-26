import Foundation

/// "3 × 10 at 80 kg", or "10, 10, 8 at 80 kg" when the reps differ. Another weight starts a new part.
func setsText(_ sets: [WorkoutSet], as type: WeightType, locale: Locale = .current) -> String {
    parts(of: sets) { reps, weight in
        let count = Set(reps).count == 1 ? "\(reps.count) × \(reps[0])" : reps.map(String.init).joined(separator: ", ")
        return count + written(weight, as: type, locale: locale)
    }
}

/// " at 80 kg" or ", bodyweight"
private func written(_ weight: Weight, as type: WeightType, locale: Locale) -> String {
    let isAlone = type == .bodyweight && weight.hundredths == 0
    return (isAlone ? ", " : " at ") + weight.text(as: type, locale: locale)
}

/// "8 reps at −20 kg"
func setText(_ set: WorkoutSet, as type: WeightType, locale: Locale = .current) -> String {
    counted(set.reps, "rep") + written(set.weight, as: type, locale: locale)
}

/// "3 sets of 10, 10 and 8 at 80 kg"
func spokenSetsText(_ sets: [WorkoutSet], as type: WeightType, locale: Locale = .current) -> String {
    parts(of: sets) { reps, weight in
        let all = reps.map(String.init)
        let count =
            Set(reps).count == 1 ? all[0] : all.dropLast().joined(separator: ", ") + " and " + all[all.count - 1]
        return "\(counted(reps.count, "set")) of \(count) " + spokenWeight(weight, as: type, locale: locale)
    }
}

/// One text for each run of sets at the same weight, in the order they were done.
private func parts(of sets: [WorkoutSet], text: ([Int], Weight) -> String) -> String {
    var runs: [(reps: [Int], weight: Weight)] = []
    for set in sets {
        if runs.last?.weight == set.weight {
            runs[runs.count - 1].reps.append(set.reps)
        } else {
            runs.append(([set.reps], set.weight))
        }
    }
    return runs.map { text($0.reps, $0.weight) }.joined(separator: ", then ")
}
