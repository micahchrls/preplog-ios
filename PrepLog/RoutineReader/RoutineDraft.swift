import Foundation

nonisolated struct DraftKind: Hashable {
    var weightType: WeightType
    /// Nil until the lifter picks one, when the word list doesn't know the exercise.
    var mainMuscle: MainMuscle?
    /// The exercise has logs (R70).
    var isWeightTypeFixed = false
}

nonisolated struct DraftDay: Identifiable, Hashable {
    let weekday: Weekday
    let title: String
    let lines: [ReadLine]
    var id: Weekday { weekday }
}

/// What was read, while the lifter checks and corrects it (R91). `settled` is the only way from here to a routine.
struct RoutineDraft {
    private(set) var unread: [UnreadLine]
    private var lines: [ReadLine]
    private let titles: [Weekday: String]
    private let known: [String: KnownExercise]
    /// By exercise and not by line, so an exercise on two days can't have two kinds.
    private var kinds: [String: DraftKind] = [:]

    init(_ read: ReadRoutine, known: [String: KnownExercise]) {
        unread = read.unread
        lines = []
        titles = read.titles
        self.known = known
        for line in read.lines {
            if line.saysBodyweight && known[line.name.exerciseKey] == nil {
                setWeightType(.bodyweight, for: line.name)
            }
            put(line)
        }
    }

    var days: [DraftDay] {
        Weekday.allCases.compactMap { weekday in
            let lines = lines.filter { $0.weekday == weekday }
            guard !lines.isEmpty else { return nil }
            return DraftDay(weekday: weekday, title: titles[weekday] ?? weekday.name, lines: lines)
        }
    }

    /// What was chosen here, else what was saved before, else a suggestion.
    func kind(of name: String) -> DraftKind {
        if let chosen = kinds[name.exerciseKey] { return chosen }
        if let known = known[name.exerciseKey] {
            return DraftKind(
                weightType: known.weightType, mainMuscle: known.mainMuscle, isWeightTypeFixed: known.hasLogs)
        }
        let suggestion = ExerciseSuggestion.suggest(name)
        return DraftKind(weightType: suggestion.weightType, mainMuscle: suggestion.mainMuscle)
    }

    /// The kind of an exercise that is already in the log or in this routine, and nil for any other name.
    func existingKind(of name: String) -> DraftKind? {
        let key = name.exerciseKey
        guard known[key] != nil || lines.contains(where: { $0.name.exerciseKey == key }) else { return nil }
        return kind(of: name)
    }

    mutating func setWeightType(_ type: WeightType, for name: String) {
        var kind = kind(of: name)
        guard !kind.isWeightTypeFixed else { return }
        kind.weightType = type
        kinds[name.exerciseKey] = kind
    }

    mutating func setMainMuscle(_ muscle: MainMuscle, for name: String) {
        var kind = kind(of: name)
        kind.mainMuscle = muscle
        kinds[name.exerciseKey] = kind
    }

    mutating func leaveOut(_ id: Int) {
        unread.removeAll { $0.id == id }
        lines.removeAll { $0.id == id }
    }

    /// Adds a fixed line, or replaces a corrected one, at its own place in the text.
    mutating func put(_ line: ReadLine) {
        var line = line
        line.name = known[line.name.exerciseKey]?.name ?? line.name
        unread.removeAll { $0.id == line.id }
        lines.removeAll { $0.id == line.id }
        lines.append(line)
        lines.sort { $0.id < $1.id }
    }

    /// Why this line can't be saved yet, apart from a missing muscle.
    func problem(with line: ReadLine) -> String? {
        let isTwice = lines.contains {
            $0.id < line.id && $0.weekday == line.weekday && $0.name.exerciseKey == line.name.exerciseKey
        }
        if isTwice { return "Already in this day." }
        return startingWeightProblem(line, as: kind(of: line.name).weightType)
    }

    /// The routine to save, or nil while anything is still open. Save is on exactly when this isn't nil.
    var settled: [RoutineDay]? {
        let days = days
        guard unread.isEmpty, !days.isEmpty else { return nil }
        var result: [RoutineDay] = []
        for day in days {
            var exercises: [RoutineExercise] = []
            for line in day.lines {
                let kind = kind(of: line.name)
                guard problem(with: line) == nil, let muscle = kind.mainMuscle else { return nil }
                exercises.append(
                    RoutineExercise(
                        name: line.name, weightType: kind.weightType, mainMuscle: muscle, sets: line.sets,
                        repsFrom: line.repsFrom, repsTo: line.repsTo, startingWeight: line.startingWeight))
            }
            result.append(RoutineDay(weekday: day.weekday, title: day.title, exercises: exercises))
        }
        return result
    }
}

/// Why a line's starting weight can't belong to an exercise of this type.
nonisolated func startingWeightProblem(_ line: ReadLine, as type: WeightType) -> String? {
    guard let weight = line.startingWeight else { return nil }
    if line.saysBodyweight && weight.hundredths == 0 && type != .bodyweight {
        return "Only bodyweight exercises can start at “bodyweight”."
    }
    if weight.isAllowed(for: type) { return nil }
    return weight.hundredths < 0
        ? "Only bodyweight exercises can start below 0." : "A dumbbell’s weight must be above 0."
}
