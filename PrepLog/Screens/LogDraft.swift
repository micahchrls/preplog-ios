import Foundation

/// How a bodyweight exercise is loaded (R63), so nobody has to type a minus.
nonisolated enum BodyweightKind: CaseIterable {
    case none, added, assisted

    var name: String {
        switch self {
        case .none: "No Weight"
        case .added: "Added"
        case .assisted: "Assisted"
        }
    }
}

/// The form behind the Log form: what is typed, and the sets it makes once every one is complete.
///
/// Holds only new sets. The ones already saved that day stay as they are.
nonisolated struct LogDraft {
    struct Row: Identifiable, Hashable {
        let id: Int
        /// Without a sign, because `kind` says what the number means.
        var weight: String
        var reps: String
    }

    let unit: WeightUnit
    private(set) var rows: [Row] = []
    /// One for all sets. Nil while it isn't known yet, and for exercises that aren't bodyweight.
    var kind: BodyweightKind? {
        didSet { filling = nil }
    }

    private let type: WeightType
    private let locale: Locale
    /// The row Add Set starts with when there is no other to copy.
    private let first: Row
    private var nextID = 0
    /// While a weight is being entered, the empty rows that get it too (R57). "80" is first an "8", so they follow along
    /// until something else changes.
    private var filling: (source: Int, followers: Set<Int>, isTyped: Bool)?

    /// Starts with the sets that are still missing: the planned reps, at today's last weight or else the starting weight.
    /// What isn't known stays empty.
    init(_ exercise: DayExercise, mainUnit: WeightUnit, locale: Locale = .current) {
        let planned = exercise.planned
        let weight = exercise.saved.last { !$0.isWarmUp }?.weight ?? planned.startingWeight
        type = planned.weightType
        self.locale = locale
        unit = weight?.unit ?? mainUnit
        var text = weight.map { $0.number(locale: locale) } ?? ""
        if planned.weightType == .bodyweight, let weight {
            kind = weight.hundredths == 0 ? BodyweightKind.none : weight.hundredths > 0 ? .added : .assisted
            if weight.hundredths == 0 { text = "" }
        }
        first = Row(id: 0, weight: text, reps: String(planned.repsFrom))
        for _ in exercise.done..<planned.sets { append(first) }
    }

    // MARK: Changing it

    mutating func setWeight(_ text: String, of id: Int) { changeWeight(text, of: id, isTyped: true) }

    /// Typing and tapping + or − are separate entries: a tap after "80" corrects one set.
    private mutating func changeWeight(_ text: String, of id: Int, isTyped: Bool) {
        guard let row = rows.first(where: { $0.id == id }), row.weight != text else { return }
        if filling?.source != id || filling?.isTyped != isTyped {
            filling = (id, Set(rows.filter { $0.id != id && $0.weight.isEmpty }.map(\.id)), isTyped)
        }
        for index in rows.indices where rows[index].id == id || filling?.followers.contains(rows[index].id) == true {
            rows[index].weight = text
        }
    }

    /// The field was left, so what is typed there next corrects that set only.
    mutating func endEntry() { filling = nil }

    mutating func setReps(_ text: String, of id: Int) {
        guard let index = rows.firstIndex(where: { $0.id == id }), rows[index].reps != text else { return }
        filling = nil
        rows[index].reps = text
    }

    /// One tap on + or −. An empty field counts as 0. With text that can't be read, or to something that can't be saved,
    /// it does nothing.
    mutating func stepWeight(of id: Int, by step: Int) {
        guard let row = rows.first(where: { $0.id == id }),
            let now = row.weight.isEmpty ? 0 : amount(row.weight)
        else { return }
        let next = Weight(
            hundredths: now + step * Weight.step(for: type, unit: unit), unit: unit)
        guard isAllowed(next.hundredths) else { return }
        changeWeight(next.number(locale: locale), of: id, isTyped: false)
    }

    mutating func stepReps(of id: Int, by step: Int) {
        guard let row = rows.first(where: { $0.id == id }),
            let now = row.reps.isEmpty ? 0 : wholeNumber(row.reps)
        else { return }
        setReps(String(min(max(min(now, Self.mostReps) + step, 1), Self.mostReps)), of: id)
    }

    mutating func addSet() {
        filling = nil
        append(rows.last ?? first)
    }

    mutating func deleteSet(_ id: Int) {
        filling = nil
        rows.removeAll { $0.id == id }
    }

    private mutating func append(_ row: Row) {
        rows.append(Row(id: nextID, weight: row.weight, reps: row.reps))
        nextID += 1
    }

    // MARK: Reading it

    /// The sets to save, or nil while anything is missing or wrong. Save is on exactly when this isn't nil (R58).
    var sets: [WorkoutSet]? {
        guard !rows.isEmpty else { return nil }
        var sets: [WorkoutSet] = []
        for row in rows {
            guard let reps = count(row.reps), let weight = weight(of: row) else { return nil }
            sets.append(WorkoutSet(reps: reps, weight: weight))
        }
        return sets
    }

    /// Bodyweight without anything added or taken off has no weight to enter.
    var hasWeights: Bool { type != .bodyweight || kind == .added || kind == .assisted }

    /// What is wrong with something that was entered. Nil while the form is only incomplete.
    var problem: String? {
        for row in rows {
            if hasWeights, !row.weight.isEmpty {
                guard let amount = amount(row.weight) else { return "Use a number with at most two decimals." }
                if !isAllowed(amount) { return tooLow }
            }
            if !row.reps.isEmpty, count(row.reps) == nil { return "Use whole reps, 1 or more." }
        }
        return nil
    }

    private var tooLow: String {
        switch kind {
        case .assisted: "Assistance must be above 0."
        case .added: "Added weight must be above 0."
        default: "A dumbbell’s weight must be above 0."
        }
    }

    private func weight(of row: Row) -> Weight? {
        guard type != .bodyweight || kind != nil else { return nil }
        guard hasWeights else { return Weight(hundredths: 0, unit: unit) }
        guard let amount = amount(row.weight), isAllowed(amount) else { return nil }
        return Weight(hundredths: kind == .assisted ? -amount : amount, unit: unit)
    }

    /// An empty bar can be 0 if that was entered. Nothing else can.
    private func isAllowed(_ amount: Int) -> Bool { type == .barbellOrMachine ? amount >= 0 : amount > 0 }

    /// Hundredths. A sign is refused, because `kind` already says which way it counts.
    private func amount(_ text: String) -> Int? {
        guard text.trimmingCharacters(in: .whitespaces).first?.isNumber == true else { return nil }
        return Weight(text, unit: unit)?.hundredths
    }

    private static let mostReps = 999

    private func count(_ text: String) -> Int? {
        guard let number = wholeNumber(text), (1...Self.mostReps).contains(number) else { return nil }
        return number
    }

    private func wholeNumber(_ text: String) -> Int? { Int(text.latinDigits.trimmingCharacters(in: .whitespaces)) }
}
