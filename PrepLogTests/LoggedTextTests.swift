import Foundation
import Testing

@testable import PrepLog

@MainActor struct LoggedTextTests {
    private let english = Locale(identifier: "en_US")

    private func sets(_ parts: (reps: Int, hundredths: Int)...) -> [WorkoutSet] {
        parts.map { WorkoutSet(reps: $0.reps, weight: Weight(hundredths: $0.hundredths, unit: .kg)) }
    }

    private func check(
        _ sets: [WorkoutSet], as type: WeightType, reads text: String, spoken: String,
        at location: SourceLocation = #_sourceLocation
    ) {
        #expect(setsText(sets, as: type, locale: english) == text, sourceLocation: location)
        #expect(spokenSetsText(sets, as: type, locale: english) == spoken, sourceLocation: location)
    }

    @Test func readsAsInTheMockup() {
        check(
            sets((10, 8000), (10, 8000), (10, 8000)), as: .barbellOrMachine,
            reads: "3 × 10 at 80 kg", spoken: "3 sets of 10 at 80 kg")
        check(
            sets((10, 8000), (10, 8000), (8, 8000)), as: .barbellOrMachine,
            reads: "10, 10, 8 at 80 kg", spoken: "3 sets of 10, 10 and 8 at 80 kg")
        check(
            sets((10, 8000), (10, 8000), (8, 7500)), as: .barbellOrMachine,
            reads: "2 × 10 at 80 kg, then 1 × 8 at 75 kg", spoken: "2 sets of 10 at 80 kg, then 1 set of 8 at 75 kg")
        check(
            sets((12, 3000), (12, 3000)), as: .dumbbell,
            reads: "2 × 12 at 30 kg each", spoken: "2 sets of 12 at 30 kg each")
    }

    @Test func bodyweight() {
        check(sets((8, 0), (8, 0)), as: .bodyweight, reads: "2 × 8, bodyweight", spoken: "2 sets of 8 at bodyweight")
        check(
            sets((8, -2000)), as: .bodyweight, reads: "1 × 8 at −20 kg", spoken: "1 set of 8 with 20 kg of assistance")
        check(sets((8, 500)), as: .bodyweight, reads: "1 × 8 at +5 kg", spoken: "1 set of 8 with 5 kg added")
    }

    /// Written with a sign, and only spoken as "assistance" (R63).
    @Test(arguments: [
        (WeightType.bodyweight, 8, -2000, "8 reps at −20 kg"), (.bodyweight, 1, 500, "1 rep at +5 kg"),
        (.bodyweight, 8, 0, "8 reps, bodyweight"), (.barbellOrMachine, 8, 0, "8 reps at 0 kg"),
        (.dumbbell, 12, 3000, "12 reps at 30 kg each"),
    ])
    func oneSet(type: WeightType, reps: Int, hundredths: Int, text: String) {
        let set = WorkoutSet(reps: reps, weight: Weight(hundredths: hundredths, unit: .kg))
        #expect(setText(set, as: type, locale: Locale(identifier: "en_US")) == text)
    }

    @Test func anEmptyBarIsNotBodyweight() {
        check(sets((8, 0)), as: .barbellOrMachine, reads: "1 × 8 at 0 kg", spoken: "1 set of 8 at 0 kg")
    }

    @Test func differentUnitsStayApart() {
        let mixed = [
            WorkoutSet(reps: 10, weight: Weight(hundredths: 5000, unit: .kg)),
            WorkoutSet(reps: 10, weight: Weight(hundredths: 5000, unit: .lb)),
        ]
        check(
            mixed, as: .barbellOrMachine, reads: "1 × 10 at 50 kg, then 1 × 10 at 50 lb",
            spoken: "1 set of 10 at 50 kg, then 1 set of 10 at 50 lb")
    }
}
