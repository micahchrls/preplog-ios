import Foundation

/// How a planned exercise reads on every screen, and how VoiceOver says it.
extension RoutineExercise {
    /// "3 × 8–12"
    var setsAndReps: String { setsAndRepsText(sets: sets, repsFrom: repsFrom, repsTo: repsTo) }

    /// "3 × 10 at 80 kg"
    var planText: String {
        guard let weight = startingWeight else { return "\(setsAndReps), no weight yet" }
        return setsAndReps + (isBodyweightAlone(weight) ? ", " : " at ") + weight.text(as: weightType)
    }

    /// "3 sets of 8 to 12"
    var spokenSetsAndReps: String { spokenSetsText(sets: sets, repsFrom: repsFrom, repsTo: repsTo) }

    /// "3 sets of 10 at 80 kg"
    var spokenPlan: String {
        spokenPlanText(sets: sets, repsFrom: repsFrom, repsTo: repsTo, weight: startingWeight, type: weightType)
    }

    private func isBodyweightAlone(_ weight: Weight) -> Bool { weightType == .bodyweight && weight.hundredths == 0 }
}

func setsAndRepsText(sets: Int, repsFrom: Int, repsTo: Int) -> String {
    "\(sets) × \(repsFrom)" + (repsFrom == repsTo ? "" : "–\(repsTo)")
}

func counted(_ number: Int, _ word: String) -> String { "\(number) \(word)\(number == 1 ? "" : "s")" }

func spokenSetsText(sets: Int, repsFrom: Int, repsTo: Int) -> String {
    "\(counted(sets, "set")) of \(repsFrom)" + (repsFrom == repsTo ? "" : " to \(repsTo)")
}

func spokenPlanText(sets: Int, repsFrom: Int, repsTo: Int, weight: Weight?, type: WeightType) -> String {
    let start = spokenSetsText(sets: sets, repsFrom: repsFrom, repsTo: repsTo)
    guard let weight else { return "\(start), no weight yet" }
    return "\(start) \(spokenWeight(weight, as: type))"
}

/// "at 80 kg", "at bodyweight" or "with 20 kg of assistance"
func spokenWeight(_ weight: Weight, as type: WeightType, locale: Locale = .current) -> String {
    guard type == .bodyweight else { return "at \(weight.text(as: type, locale: locale))" }
    if weight.hundredths == 0 { return "at bodyweight" }
    return "with \(weight.number(locale: locale)) \(weight.unit.rawValue) "
        + (weight.hundredths > 0 ? "added" : "of assistance")
}
