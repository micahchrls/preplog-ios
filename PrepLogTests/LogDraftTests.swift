import Foundation
import Testing

@testable import PrepLog

@MainActor struct LogDraftTests {
    private let english = Locale(identifier: "en_US")

    private func kg(_ hundredths: Int) -> Weight { Weight(hundredths: hundredths, unit: .kg) }

    /// 3 × 8–12, with what is already saved that day.
    private func draft(
        _ type: WeightType = .barbellOrMachine, start: Weight? = nil, saved: [WorkoutSet] = [],
        locale: Locale = Locale(identifier: "en_US")
    ) -> LogDraft {
        let planned = RoutineExercise(
            name: "Row", weightType: type, mainMuscle: .back, sets: 3, repsFrom: 8, repsTo: 12, startingWeight: start)
        return LogDraft(DayExercise(planned: planned, saved: saved), mainUnit: .kg, locale: locale)
    }

    private func weights(_ draft: LogDraft) -> [String] { draft.rows.map(\.weight) }

    // MARK: What it opens with

    @Test func opensWithThePlan() {
        let draft = draft(start: kg(6000))
        #expect(weights(draft) == ["60", "60", "60"])
        #expect(draft.rows.map(\.reps) == ["8", "8", "8"], "the low end of the range")
        #expect(draft.sets == Array(repeating: WorkoutSet(reps: 8, weight: kg(6000)), count: 3))
    }

    @Test func anUnknownWeightStaysEmpty() {
        let draft = draft()
        #expect(weights(draft) == ["", "", ""])
        #expect(draft.sets == nil)
        #expect(draft.problem == nil, "nothing is wrong yet, it's only incomplete")
    }

    @Test func keepsTheUnitOfTheRoutine() {
        #expect(draft(start: Weight(hundredths: 10_000, unit: .lb)).sets?.first?.weight.unit == .lb)
        #expect(draft().unit == .kg)
    }

    @Test func aHalfDoneExerciseOpensWithTheMissingSets() {
        let saved = [WorkoutSet(reps: 10, weight: kg(8000)), WorkoutSet(reps: 9, weight: kg(8500))]
        var half = draft(start: kg(6000), saved: saved)
        #expect(half.sets == [WorkoutSet(reps: 8, weight: kg(8500))], "at the weight of the last set, only the new one")

        half = draft(start: kg(6000), saved: saved + [WorkoutSet(reps: 5, weight: kg(2000), isWarmUp: true)])
        #expect(half.sets?.first?.weight == kg(8500), "a warm-up is no guide")

        var done = draft(start: kg(6000), saved: saved + saved)
        #expect(done.rows.isEmpty)
        #expect(done.sets == nil)
        done.addSet()
        #expect(done.sets == [WorkoutSet(reps: 8, weight: kg(8500))])
    }

    // MARK: The first weight fills the rest (R57)

    @Test func theFirstWeightFillsTheEmptySets() {
        var draft = draft()
        draft.setWeight("8", of: draft.rows[0].id)
        draft.setWeight("80", of: draft.rows[0].id)
        #expect(weights(draft) == ["80", "80", "80"])
        #expect(draft.sets?.count == 3)
    }

    @Test func correctingOneSetLeavesTheOthersAlone() {
        var draft = draft()
        let ids = draft.rows.map(\.id)
        draft.setWeight("80", of: ids[0])
        draft.setWeight("75", of: ids[2])
        #expect(weights(draft) == ["80", "80", "75"])
        draft.setWeight("82.5", of: ids[0])
        #expect(weights(draft) == ["82.5", "80", "75"])
    }

    @Test func entryIsOverOnceSomethingElseChanges() {
        var draft = draft()
        let ids = draft.rows.map(\.id)
        draft.setWeight("80", of: ids[0])
        draft.setReps("10", of: ids[0])
        draft.setWeight("85", of: ids[0])
        #expect(weights(draft) == ["85", "80", "80"])
    }

    /// The others aren't empty any more once the first weight is in, so a correction must not change them (R57).
    @Test func correctingTheFirstWeightLaterLeavesTheOthersAlone() {
        var draft = draft()
        let first = draft.rows[0].id
        draft.setWeight("80", of: first)
        draft.endEntry()
        draft.setWeight("82.5", of: first)
        #expect(weights(draft) == ["82.5", "80", "80"])
    }

    @Test func aStepAfterTypingCorrectsOneSet() {
        var draft = draft()
        let first = draft.rows[0].id
        draft.setWeight("80", of: first)
        draft.stepWeight(of: first, by: 1)
        draft.stepWeight(of: first, by: 1)
        #expect(weights(draft) == ["85", "80", "80"])
    }

    @Test func onlyEmptySetsAreFilled() {
        var draft = draft(start: kg(6000))
        let ids = draft.rows.map(\.id)
        draft.setWeight("", of: ids[1])
        draft.setWeight("", of: ids[2])
        draft.setWeight("70", of: ids[2])
        #expect(weights(draft) == ["60", "70", "70"])
    }

    @Test func theStepButtonsFillToo() {
        var draft = draft()
        for _ in 0..<2 { draft.stepWeight(of: draft.rows[0].id, by: 1) }
        #expect(weights(draft) == ["5", "5", "5"])
    }

    // MARK: Adding and deleting

    @Test func addSetCopiesTheRowAboveIt() {
        var draft = draft(start: kg(6000))
        draft.setWeight("70", of: draft.rows[2].id)
        draft.setReps("6", of: draft.rows[2].id)
        draft.addSet()
        #expect(draft.sets?.last == WorkoutSet(reps: 6, weight: kg(7000)))
        #expect(Set(draft.rows.map(\.id)).count == 4)
    }

    @Test func aSetCanBeDeleted() {
        var draft = draft(start: kg(6000))
        draft.setReps("10", of: draft.rows[1].id)
        draft.deleteSet(draft.rows[1].id)
        #expect(draft.sets?.map(\.reps) == [8, 8])
        for row in draft.rows { draft.deleteSet(row.id) }
        #expect(draft.sets == nil, "at least one set")
        draft.addSet()
        #expect(draft.sets == [WorkoutSet(reps: 8, weight: kg(6000))], "as the plan says")
    }

    // MARK: When it can be saved (R58)

    @Test(arguments: [
        (WeightType.barbellOrMachine, "0", 0), (.barbellOrMachine, "82,5", 8250), (.barbellOrMachine, "82.5", 8250),
        (.dumbbell, "12.25", 1225),
    ])
    func readsAWeight(type: WeightType, text: String, hundredths: Int) {
        var draft = draft(type)
        draft.setWeight(text, of: draft.rows[0].id)
        #expect(draft.sets?.first?.weight == kg(hundredths))
        #expect(draft.problem == nil)
    }

    @Test(arguments: [
        (WeightType.dumbbell, "0"), (.barbellOrMachine, "1.234"), (.barbellOrMachine, "abc"),
        (.barbellOrMachine, "-20"), (.dumbbell, "-20"),
    ])
    func refusesAWrongWeightAndSaysWhy(type: WeightType, text: String) {
        var draft = draft(type)
        draft.setWeight(text, of: draft.rows[0].id)
        #expect(draft.sets == nil)
        #expect(draft.problem != nil)
    }

    @Test func oneIncompleteSetBlocksAll() {
        var draft = draft(start: kg(6000))
        draft.setWeight("", of: draft.rows[1].id)
        #expect(draft.sets == nil)
    }

    @Test(arguments: ["", "0", "8.5", "1000", "x"])
    func refusesWrongReps(text: String) {
        var draft = draft(start: kg(6000))
        draft.setReps(text, of: draft.rows[1].id)
        #expect(draft.sets == nil)
        #expect((draft.problem == nil) == text.isEmpty)
    }

    // MARK: Bodyweight (R63)

    @Test(arguments: [
        (-2000, BodyweightKind.assisted, "20"), (0, .none, ""), (500, .added, "5"),
    ])
    func opensBodyweightWithItsKind(hundredths: Int, kind: BodyweightKind, text: String) {
        let draft = draft(.bodyweight, start: kg(hundredths))
        #expect(draft.kind == kind)
        #expect(draft.rows.first?.weight == text)
        #expect(draft.sets?.first?.weight == kg(hundredths), "saving it unchanged keeps the weight")
    }

    @Test func anUnknownKindHasToBeChosen() {
        var draft = draft(.bodyweight)
        #expect(draft.kind == nil)
        #expect(draft.sets == nil)
        draft.kind = BodyweightKind.none
        #expect(draft.sets?.map(\.weight) == [kg(0), kg(0), kg(0)])
        draft.kind = .assisted
        #expect(draft.sets == nil, "assistance needs a number")
        draft.setWeight("20", of: draft.rows[0].id)
        #expect(draft.sets?.map(\.weight) == [kg(-2000), kg(-2000), kg(-2000)])
        draft.kind = .added
        #expect(draft.sets?.first?.weight == kg(2000))
    }

    @Test(arguments: [BodyweightKind.added, .assisted], ["0", "-5", "+5", "−5"])
    func addedAndAssistedAreAboveZeroWithoutASign(kind: BodyweightKind, text: String) {
        var draft = draft(.bodyweight)
        draft.kind = kind
        draft.setWeight(text, of: draft.rows[0].id)
        #expect(draft.sets == nil)
        #expect(draft.problem != nil)
    }

    // MARK: Step buttons

    @Test func stepsStayWithinWhatCanBeSaved() {
        var bar = draft(start: kg(250))
        let first = bar.rows[0].id
        bar.stepWeight(of: first, by: -1)
        #expect(bar.rows[0].weight == "0")
        bar.stepWeight(of: first, by: -1)
        #expect(bar.rows[0].weight == "0")
        for _ in 0..<9 { bar.stepReps(of: first, by: -1) }
        #expect(bar.rows[0].reps == "1")

        var dumbbell = draft(.dumbbell, start: kg(200))
        dumbbell.stepWeight(of: dumbbell.rows[0].id, by: -1)
        #expect(dumbbell.rows[0].weight == "2")

        var pullUp = draft(.bodyweight, start: kg(-250))
        pullUp.stepWeight(of: pullUp.rows[0].id, by: -1)
        #expect(pullUp.rows[0].weight == "2.5", "less than no assistance is a choice of its own")
        pullUp.stepWeight(of: pullUp.rows[0].id, by: 1)
        #expect(pullUp.sets?.first?.weight == kg(-500))
    }

    /// Half a number isn't 0: "82," and a tap on + would otherwise give 2,5 in every set.
    @Test(arguments: ["82,", "82.555", "x"])
    func aStepLeavesAWeightItCannotReadAlone(text: String) {
        var draft = draft()
        let first = draft.rows[0].id
        draft.setWeight(text, of: first)
        draft.stepWeight(of: first, by: 1)
        #expect(weights(draft) == [text, text, text])
    }

    @Test func aStepOnRepsLeavesTextItCannotReadAlone() {
        var draft = draft()
        let first = draft.rows[0].id
        for (text, after) in [("8x", "8x"), ("0", "1"), ("", "1"), ("1000", "999")] {
            draft.setReps(text, of: first)
            draft.stepReps(of: first, by: 1)
            #expect(draft.rows[0].reps == after)
        }
    }

    /// Some regions write other digits, and the form has to read what it filled in itself and what their keyboard types.
    @Test(arguments: ["ar_EG", "fa_IR", "ne_NP", "en_US@numbers=arab"])
    func readsTheDigitsOfTheRegion(region: String) throws {
        let locale = Locale(identifier: region)
        var draft = draft(start: kg(8250), locale: locale)
        #expect(draft.sets?.map(\.weight) == [kg(8250), kg(8250), kg(8250)])
        draft.stepWeight(of: draft.rows[0].id, by: 1)
        draft.setReps(12.formatted(.number.locale(locale)), of: draft.rows[0].id)
        #expect(draft.sets?.first == WorkoutSet(reps: 12, weight: kg(8500)))
    }

    @Test func writesNumbersTheWayTheRegionDoes() {
        var draft = draft(start: kg(8250), locale: Locale(identifier: "nl_NL"))
        #expect(draft.rows[0].weight == "82,5")
        draft.stepWeight(of: draft.rows[0].id, by: 2)
        #expect(draft.rows[0].weight == "87,5")
    }
}
