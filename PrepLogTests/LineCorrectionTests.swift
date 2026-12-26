import Foundation
import Testing

@testable import PrepLog

/// Fix Line and the exercise form in Check Routine.
@MainActor struct LineCorrectionTests {
    private let english = Locale(identifier: "en_US")
    private let unread = UnreadLine(
        id: 4, text: "Seated row, three sets of ten", name: "Seated row, three sets of ten", weekday: .thursday,
        reason: "No sets and reps found.", canFix: true)

    private func fixing() throws -> LineCorrection {
        try #require(
            LineCorrection(
                fixing: unread, kind: DraftKind(weightType: .barbellOrMachine, mainMuscle: .back), mainUnit: .kg))
    }

    /// Numbers nobody entered must never end up in the plan.
    @Test func startsWithoutInventedNumbers() throws {
        let form = try fixing()
        #expect((form.name, form.sets, form.repsFrom, form.repsTo) == (unread.text, "", "", ""))
        #expect(form.startingWeight == "")
        #expect(form.line == nil)
    }

    @Test func becomesALineOnceItIsComplete() throws {
        var form = try fixing()
        form.name = " Seated row "
        form.sets = "3"
        form.repsFrom = "10"
        #expect(form.line == ReadLine(id: 4, weekday: .thursday, name: "Seated row", sets: 3, repsFrom: 10, repsTo: 10))
        form.repsTo = "12"
        form.startingWeight = "22,5"
        #expect(form.line?.repsTo == 12)
        #expect(form.line?.startingWeight == Weight(hundredths: 2250, unit: .kg))
        form.unit = .lb
        #expect(form.line?.startingWeight == Weight(hundredths: 2250, unit: .lb), "only the unit changes")
    }

    @Test(arguments: [
        ("", "3", "10", "10", ""), ("  ", "3", "10", "10", ""), ("Row", "0", "10", "10", ""),
        ("Row", "21", "10", "10", ""), ("Row", "3", "0", "10", ""), ("Row", "3", "10", "8", ""),
        ("Row", "3.5", "10", "10", ""), ("Row", "3", "10", "10", "heavy"), ("Row", "3", "10", "10", "1.234"),
        ("Row", "3", "10", "10", "-20"),
    ])
    func staysOpenWhileSomethingIsWrong(name: String, sets: String, from: String, to: String, weight: String) throws {
        var form = try fixing()
        (form.name, form.sets, form.repsFrom, form.repsTo, form.startingWeight) = (name, sets, from, to, weight)
        #expect(form.line == nil)
    }

    @Test func needsAMuscle() throws {
        var form = try fixing()
        (form.name, form.sets, form.repsFrom, form.mainMuscle) = ("Zorg", "3", "10", nil)
        #expect(form.line == nil)
        form.mainMuscle = .abs
        #expect(form.line != nil)
    }

    /// Done writes the form's kind over the exercise's own, on every day.
    @Test func aNameThatAlreadyExistsBringsItsOwnKind() throws {
        let pullUp = DraftKind(weightType: .bodyweight, mainMuscle: .abs)
        var form = try fixing()
        form.nameChanged(existing: pullUp)
        #expect((form.weightType, form.mainMuscle) == (.bodyweight, .abs))
        form.nameChanged(existing: nil)
        #expect((form.weightType, form.mainMuscle) == (.barbellOrMachine, .back), "typing on goes back")

        form.weightType = .dumbbell
        form.nameChanged(existing: pullUp)
        #expect((form.weightType, form.mainMuscle) == (.dumbbell, .abs), "what the lifter picked stays")
    }

    /// Otherwise changing 10 to 8 would quietly make a range of 8 to 10.
    @Test func fixedRepsStayFixedWhenTheyChange() {
        let line = ReadLine(id: 1, weekday: .monday, name: "Row", sets: 3, repsFrom: 10, repsTo: 10)
        let kind = DraftKind(weightType: .barbellOrMachine, mainMuscle: .back)
        var form = LineCorrection(correcting: line, kind: kind, mainUnit: .kg)
        #expect(form.line == line)
        form.repsFrom = "8"
        #expect((form.line?.repsFrom, form.line?.repsTo) == (8, 8))
    }

    @Test func aRangeStartsFromTheLowestReps() throws {
        var form = try fixing()
        form.repsFrom = "8"
        form.step(\.repsTo, by: 1)
        #expect(form.repsTo == "9")
        form.step(\.repsTo, by: -1)
        form.step(\.repsTo, by: -1)
        #expect(form.repsTo == "8")
    }

    @Test func saysWhyThePlanIsNotRight() throws {
        var form = try fixing()
        #expect(form.planProblem == nil, "an empty form isn't wrong yet")
        (form.sets, form.repsFrom, form.repsTo) = ("3", "10", "8")
        #expect(form.planProblem == "“Reps, to” is below “Reps, from”.")
        form.repsTo = ""
        #expect(form.planProblem == nil)
        form.sets = "21"
        #expect(form.planProblem == "More than 20 sets.")
    }

    /// 0 is an empty bar once the lifter types it. Only the pasted word "bodyweight" was something else.
    @Test func aTypedZeroIsAnEmptyBar() {
        let line = ReadLine(
            id: 1, weekday: .monday, name: "Squat", sets: 3, repsFrom: 8, repsTo: 8,
            startingWeight: Weight(hundredths: 0, unit: .kg), saysBodyweight: true)
        let kind = DraftKind(weightType: .barbellOrMachine, mainMuscle: .quads)
        var form = LineCorrection(correcting: line, kind: kind, mainUnit: .kg)
        #expect(form.weightProblem == "Only bodyweight exercises can start at “bodyweight”.")
        form.startingWeight = ""
        form.startingWeight = "0"
        #expect(form.weightProblem == nil)
        #expect(form.line?.startingWeight == Weight(hundredths: 0, unit: .kg))
    }

    @Test func opensAReadLineAsItIs() {
        let line = ReadLine(
            id: 1, weekday: .monday, name: "Pull-up", sets: 3, repsFrom: 8, repsTo: 12,
            startingWeight: Weight(hundredths: -2050, unit: .lb), saysBodyweight: true)
        let kind = DraftKind(weightType: .bodyweight, mainMuscle: .back)
        let form = LineCorrection(correcting: line, kind: kind, mainUnit: .kg, locale: english)
        #expect((form.sets, form.repsFrom, form.repsTo, form.startingWeight) == ("3", "8", "12", "−20.5"))
        #expect(form.line == line)
    }

    @Test func stepsFromEmptyAndStopsAtTheSmallestNumber() throws {
        var form = try fixing()
        form.step(\.sets, by: 1)
        #expect(form.sets == "1")
        form.step(\.sets, by: -1)
        #expect(form.sets == "1")
        form.sets = "20"
        form.step(\.sets, by: 1)
        #expect(form.sets == "20")
    }

    @Test(arguments: [
        (WeightType.barbellOrMachine, WeightUnit.kg, "80", 1, "82.5"), (.dumbbell, .kg, "30", 1, "32"),
        (.barbellOrMachine, .lb, "100", 1, "105"), (.barbellOrMachine, .kg, "", 1, "2.5"),
        (.barbellOrMachine, .kg, "0", -1, "0"), (.dumbbell, .kg, "2", -1, "2"), (.bodyweight, .kg, "0", -1, "−2.5"),
    ])
    func stepsWeightByWhatThePlatesAllow(type: WeightType, unit: WeightUnit, start: String, step: Int, end: String)
        throws
    {
        var form = try fixing()
        (form.weightType, form.unit, form.startingWeight) = (type, unit, start)
        form.stepWeight(by: step, locale: english)
        #expect(form.startingWeight == end)
    }
}

@MainActor struct PlannedTextTests {
    private func exercise(_ type: WeightType, _ from: Int, _ to: Int, _ hundredths: Int?) -> RoutineExercise {
        RoutineExercise(
            name: "Any", weightType: type, mainMuscle: .back, sets: 3, repsFrom: from, repsTo: to,
            startingWeight: hundredths.map { Weight(hundredths: $0, unit: .kg) })
    }

    @Test func readsLikeTheMockup() {
        #expect(exercise(.barbellOrMachine, 10, 10, 8000).planText == "3 × 10 at 80 kg")
        #expect(exercise(.dumbbell, 8, 12, 3000).planText == "3 × 8–12 at 30 kg each")
        #expect(exercise(.barbellOrMachine, 10, 10, nil).planText == "3 × 10, no weight yet")
        #expect(exercise(.bodyweight, 8, 8, 0).planText == "3 × 8, bodyweight")
        #expect(exercise(.bodyweight, 8, 8, -2000).planText == "3 × 8 at −20 kg")
    }

    /// VoiceOver would read "×" and "–" as symbols.
    @Test func isSpokenInWords() {
        #expect(exercise(.dumbbell, 8, 12, 3000).spokenPlan == "3 sets of 8 to 12 at 30 kg each")
        #expect(exercise(.bodyweight, 8, 8, -2000).spokenPlan == "3 sets of 8 with 20 kg of assistance")
        #expect(exercise(.bodyweight, 8, 8, 500).spokenPlan == "3 sets of 8 with 5 kg added")
        #expect(exercise(.barbellOrMachine, 10, 10, nil).spokenPlan == "3 sets of 10, no weight yet")
    }
}
