import Foundation

/// The form behind Fix Line and Exercise in Check Routine: what is typed, and the line it makes once it's complete.
nonisolated struct LineCorrection: Identifiable, Hashable {
    let id: Int
    let weekday: Weekday
    /// The pasted line, when there is one to fix.
    let pasted: String?

    var name: String
    var weightType: WeightType
    private(set) var isWeightTypeFixed = false
    var mainMuscle: MainMuscle?
    var sets = ""
    var repsFrom = ""
    /// Empty for fixed reps.
    var repsTo = ""
    var startingWeight = "" {
        // The pasted word "bodyweight" no longer counts once something else is entered.
        didSet { if startingWeight != oldValue { saysBodyweight = false } }
    }
    var unit: WeightUnit
    private var saysBodyweight = false
    /// The kind the form opened with, and the one it filled in last. A field that differs was picked by the lifter.
    private let firstKind: DraftKind
    private var filledIn: DraftKind

    /// Sets and reps start empty, because the app never fills in numbers it doesn't know.
    init?(fixing line: UnreadLine, kind: DraftKind, mainUnit: WeightUnit) {
        guard line.canFix, let weekday = line.weekday else { return nil }
        id = line.id
        self.weekday = weekday
        pasted = line.text
        name = line.name
        weightType = kind.weightType
        mainMuscle = kind.mainMuscle
        isWeightTypeFixed = kind.isWeightTypeFixed
        firstKind = kind
        filledIn = kind
        unit = mainUnit
    }

    init(correcting line: ReadLine, kind: DraftKind, mainUnit: WeightUnit, locale: Locale = .current) {
        id = line.id
        weekday = line.weekday
        pasted = nil
        name = line.name
        weightType = kind.weightType
        mainMuscle = kind.mainMuscle
        isWeightTypeFixed = kind.isWeightTypeFixed
        firstKind = kind
        filledIn = kind
        sets = String(line.sets)
        repsFrom = String(line.repsFrom)
        repsTo = line.repsTo == line.repsFrom ? "" : String(line.repsTo)
        startingWeight = line.startingWeight?.typed(locale: locale) ?? ""
        unit = line.startingWeight?.unit ?? mainUnit
        saysBodyweight = line.saysBodyweight
    }

    /// Nil while something is missing or wrong.
    var line: ReadLine? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, mainMuscle != nil, weightProblem == nil, let sets = count(sets),
            let from = count(repsFrom),
            sets <= RoutineReader.mostSets, let to = repsTo.isEmpty ? from : count(repsTo), to >= from
        else { return nil }
        return line(name: name, sets: sets, repsFrom: from, repsTo: to)
    }

    var weightProblem: String? {
        if startingWeight.isEmpty { return nil }
        if Weight(startingWeight, unit: unit) == nil { return "Use a number with at most two decimals." }
        return startingWeightProblem(line(name: name, sets: 1, repsFrom: 1, repsTo: 1), as: weightType)
    }

    /// What is wrong with the sets and reps. Nil while they are only incomplete.
    var planProblem: String? {
        if let sets = Int(sets), sets > RoutineReader.mostSets { return "More than \(RoutineReader.mostSets) sets." }
        if let from = count(repsFrom), let to = count(repsTo), to < from {
            return "“Reps, to” is below “Reps, from”."
        }
        return nil
    }

    /// An exercise that already exists keeps its own weight type and muscle, unless the lifter picks another here.
    /// With logs, its weight type wins over that pick too.
    mutating func nameChanged(existing: DraftKind?) {
        let kind = existing ?? firstKind
        isWeightTypeFixed = existing?.isWeightTypeFixed ?? false
        if isWeightTypeFixed || weightType == filledIn.weightType { weightType = kind.weightType }
        if mainMuscle == filledIn.mainMuscle { mainMuscle = kind.mainMuscle }
        filledIn = kind
    }

    /// One tap on + or − for sets or reps. An empty field starts at 1, and "Reps, to" at "Reps, from".
    mutating func step(_ field: WritableKeyPath<LineCorrection, String>, by step: Int) {
        let most = field == \.sets ? RoutineReader.mostSets : 999
        let lowest = field == \.repsTo ? count(repsFrom) ?? 1 : 1
        let now = count(self[keyPath: field]) ?? (field == \.repsTo ? count(repsFrom) ?? 0 : 0)
        self[keyPath: field] = String(min(max(now + step, lowest), most))
    }

    mutating func stepWeight(by step: Int, locale: Locale = .current) {
        let now = Weight(startingWeight, unit: unit)?.hundredths ?? 0
        let next = Weight(hundredths: now + step * Weight.step(for: weightType, unit: unit), unit: unit)
        guard next.isAllowed(for: weightType) else { return }
        startingWeight = next.typed(locale: locale)
    }

    private func count(_ text: String) -> Int? {
        guard let number = Int(text.trimmingCharacters(in: .whitespaces)), number > 0, number < 1000 else { return nil }
        return number
    }

    private func line(name: String, sets: Int, repsFrom: Int, repsTo: Int) -> ReadLine {
        ReadLine(
            id: id, weekday: weekday, name: name, sets: sets, repsFrom: repsFrom, repsTo: repsTo,
            startingWeight: Weight(startingWeight, unit: unit), saysBodyweight: saysBodyweight)
    }
}
