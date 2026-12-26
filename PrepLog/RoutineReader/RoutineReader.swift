import Foundation

/// An exercise line the rules understood completely.
nonisolated struct ReadLine: Identifiable, Hashable {
    /// The line's place in the pasted text.
    let id: Int
    var weekday: Weekday
    var name: String
    var sets: Int
    var repsFrom: Int
    var repsTo: Int
    var startingWeight: Weight?
    /// The text said "bodyweight", or a weight with + or −. Only a bodyweight exercise has those.
    var saysBodyweight = false
}

/// A line the lifter has to fix or leave out.
nonisolated struct UnreadLine: Identifiable, Hashable {
    let id: Int
    /// As it was pasted.
    let text: String
    /// The part that looks like the exercise's name, to start a correction with.
    let name: String
    let weekday: Weekday?
    let reason: String
    /// False for lines that can't become an exercise, such as a second heading for the same day.
    let canFix: Bool
}

nonisolated struct ReadRoutine: Hashable {
    var titles: [Weekday: String] = [:]
    var lines: [ReadLine] = []
    var unread: [UnreadLine] = []
}

/// Reads a pasted routine with plain rules: a day, then one exercise per line, like "Squat 3x5 100 kg" (R89).
///
/// Every part of a line has to be understood, or the whole line is listed as unread. Nothing is dropped or guessed,
/// because a misread line would become the plan. Saves nothing.
enum RoutineReader {
    /// More is nearly always a weight written first, like "100x5".
    nonisolated static let mostSets = 20
    static let noSets = "No sets and reps found."

    static func read(_ text: String, mainUnit: WeightUnit) -> ReadRoutine {
        var result = ReadRoutine()
        var weekday: Weekday?
        /// Headings that still have nothing below them.
        var emptyDays: [Weekday: UnreadLine] = [:]

        for (id, raw) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            let original = raw.trimmingCharacters(in: .whitespaces)
            let line = simplified(original)
            guard !line.isEmpty else { continue }

            func unread(_ reason: String, name: String? = nil, canFix: Bool) -> UnreadLine {
                UnreadLine(
                    id: id, text: original, name: name ?? line, weekday: weekday, reason: reason, canFix: canFix)
            }

            if let heading = heading(line) {
                if heading.isRest {
                    weekday = nil
                    continue
                }
                weekday = heading.weekday
                if heading.hasExercise || heading.hasSecondDay {
                    let reason =
                        heading.hasSecondDay
                        ? "Only \(heading.weekday.name) was read. Give each day its own lines."
                        : "Put the day on its own line."
                    result.unread.append(unread(reason, canFix: false))
                    result.titles[heading.weekday] = result.titles[heading.weekday] ?? heading.weekday.name
                } else if result.titles[heading.weekday] != nil {
                    result.unread.append(unread("\(heading.weekday.name) is already above.", canFix: false))
                } else {
                    result.titles[heading.weekday] = heading.title
                    emptyDays[heading.weekday] = unread("No exercises under this day.", canFix: false)
                }
                continue
            }

            if isMisspelledDay(line) {
                // The lines below must not join the day above.
                weekday = nil
                result.unread.append(unread("Is this a day? Check the spelling.", canFix: false))
                continue
            }

            guard let day = weekday else {
                result.unread.append(unread("No day above this line.", canFix: false))
                continue
            }
            emptyDays[day] = nil
            switch exercise(line, mainUnit: mainUnit) {
            case .failure(let problem):
                result.unread.append(unread(problem.reason, name: problem.name, canFix: true))
            case .success(let found):
                let isTwice = result.lines.contains {
                    $0.weekday == day && $0.name.exerciseKey == found.name.exerciseKey
                }
                if isTwice {
                    result.unread.append(unread("Already in this day.", name: found.name, canFix: true))
                } else {
                    result.lines.append(
                        ReadLine(
                            id: id, weekday: day, name: found.name, sets: found.sets, repsFrom: found.repsFrom,
                            repsTo: found.repsTo, startingWeight: found.weight?.weight,
                            saysBodyweight: found.weight?.saysBodyweight ?? false))
                }
            }
        }

        for (day, heading) in emptyDays {
            result.titles[day] = nil
            result.unread.append(heading)
        }
        result.unread.sort { $0.id < $1.id }
        return result
    }

    // MARK: One line

    /// One kind of space, dash and times sign, and no bullet, number or checkbox in front.
    private static func simplified(_ line: String) -> String {
        line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .replacing(/[–—−‐‑]/, with: "-")
            .replacing("×", with: "x")
            // Only between numbers, so that "TRX row" keeps its capital.
            .replacing(/(\d ?)X(?= ?\d)/) { "\($0.output.1)x" }
            .replacing(/^(?:[-•*·◦]|\d{1,2}[.)])\s/, with: "")
            .replacing(/^(?:\[[ xX]?\]|[☐☑✓✔]) ?/, with: "")
    }

    private struct Heading {
        let weekday: Weekday
        let title: String
        let isRest: Bool
        let hasSecondDay: Bool
        let hasExercise: Bool
    }

    private static func heading(_ line: String) -> Heading? {
        guard let (weekday, rest) = day(atStartOf: line) else { return nil }
        let title = rest.replacing(/^ *[:,\-]? */, with: "")
        let afterJoin = rest.replacing(/^ *(?:[\/&+,\-]|and\b|to\b|through\b|thru\b)? */.ignoresCase(), with: "")
        return Heading(
            weekday: weekday, title: title.isEmpty ? weekday.name : title,
            isRest: title.wholeMatch(of: /\(?rest(?: ?day)?\)?[.!]?/.ignoresCase()) != nil,
            hasSecondDay: day(atStartOf: afterJoin) != nil, hasExercise: title.contains(/\d ?x ?\d/))
    }

    /// "Monday", "Mon.", "Tues" and so on, with whatever comes after it.
    private static func day(atStartOf text: String) -> (weekday: Weekday, rest: String)? {
        let pattern = /(mon|tue|wed|thu|fri|sat|sun)(?:s|nes|rs?|ur)?(?:days?)?\b\.?(.*)/.ignoresCase()
        guard let match = text.wholeMatch(of: pattern),
            let weekday = Weekday.allCases.first(where: { $0.name.lowercased().hasPrefix(match.1.lowercased()) })
        else { return nil }
        return (weekday, String(match.2))
    }

    /// "Wednsday" or "Thrusday": at most two letters away from a day's name.
    private static func isMisspelledDay(_ line: String) -> Bool {
        guard !line.contains(/\d ?x ?\d/) else { return false }
        let word = line.lowercased().prefix { $0.isLetter }
        return Weekday.allCases.contains { word.difference(from: $0.name.lowercased()).count <= 2 }
    }

    private struct Found {
        let name: String
        let sets: Int
        let repsFrom: Int
        let repsTo: Int
        let weight: FoundWeight?
    }

    private struct FoundWeight {
        let weight: Weight
        let saysBodyweight: Bool
    }

    private struct Problem: Error {
        let reason: String
        var name: String?
    }

    private static func exercise(_ line: String, mainUnit: WeightUnit) -> Result<Found, Problem> {
        // A dash between two numbers is a range, unless only its left side has a space: "3x8 -20 kg" is assistance.
        let pattern = /(.*?)[ ,:\-]*(\d+) ?x ?(\d+)(?:(- ?| - )(\d+))?(.*)/

        guard let match = line.wholeMatch(of: pattern) else { return .failure(Problem(reason: noSets)) }
        var name = String(match.1)
        guard !name.isEmpty else { return .failure(Problem(reason: "No exercise name found.")) }
        if let weight = weightInName(name) {
            name.removeSubrange(weight.range)
            name = name.trimmingCharacters(in: .whitespaces)
            return .failure(Problem(reason: "Couldn’t read “\(weight.text)”.", name: name.isEmpty ? nil : name))
        }
        guard let sets = Int(match.2), let repsFrom = Int(match.3), let repsTo = Int(match.5 ?? match.3),
            sets > 0, repsFrom > 0, repsTo >= repsFrom
        else { return .failure(Problem(reason: noSets, name: name)) }
        guard sets <= mostSets else { return .failure(Problem(reason: "More than \(mostSets) sets.", name: name)) }

        // "3x8 - 12" is a range, but "3x10 - 60" is more likely a weight. Subtracts, because doubling can overflow.
        if let dash = match.4, dash != "-", repsTo - repsFrom > repsFrom {
            return .failure(Problem(reason: "Couldn’t read “- \(repsTo)\(match.6)”.", name: name))
        }

        switch weight(String(match.6), mainUnit: mainUnit) {
        case .failure(let problem):
            return .failure(Problem(reason: problem.reason, name: name))
        case .success(let weight):
            return .success(Found(name: name, sets: sets, repsFrom: repsFrom, repsTo: repsTo, weight: weight))
        }
    }

    /// "80 kg" in "Bench press 80 kg 3x10", which would otherwise become part of the name.
    private static func weightInName(_ name: String) -> (range: Range<String.Index>, text: Substring)? {
        let pattern =
            /[ ,:\-]*(?:\bat |@ ?)?\b(\d+(?:[.,]\d+)?(?: ?(?:kgs?|kilos?|lbs?|pounds?)\b|$))/.ignoresCase()
        return name.firstMatch(of: pattern).map { ($0.range, $0.1) }
    }

    /// Everything after the reps: nothing, "bodyweight", or a weight with or without a unit.
    private static func weight(_ text: String, mainUnit: WeightUnit) -> Result<FoundWeight?, Problem> {
        let text = text.replacing(/^[ ,]*(?:(?:at|@) ?)?/.ignoresCase(), with: "")
        func unreadable(_ part: String) -> Result<FoundWeight?, Problem> {
            .failure(Problem(reason: "Couldn’t read “\(part)”."))
        }
        if text.isEmpty { return .success(nil) }
        if text.wholeMatch(of: /bodyweight|bw/.ignoresCase()) != nil {
            return .success(FoundWeight(weight: Weight(hundredths: 0, unit: mainUnit), saysBodyweight: true))
        }

        let pattern = /([+\-]?)(\d+(?:[.,]\d+)?)(?: ?(kg|kgs|kilos?|lbs?|pounds?)\b)?(.*)/.ignoresCase()
        guard let match = text.wholeMatch(of: pattern) else { return unreadable(text) }
        let leftOver = match.4.trimmingCharacters(in: .whitespaces)
        guard leftOver.isEmpty else { return unreadable(leftOver) }
        // "-20" without a unit could also be a range written loosely.
        guard match.1.isEmpty || match.3 != nil else { return unreadable(text) }

        let unit = match.3.map { $0.lowercased().hasPrefix("k") ? WeightUnit.kg : .lb } ?? mainUnit
        guard let weight = Weight(String(match.1 + match.2), unit: unit) else { return unreadable(text) }
        return .success(FoundWeight(weight: weight, saysBodyweight: !match.1.isEmpty))
    }
}
