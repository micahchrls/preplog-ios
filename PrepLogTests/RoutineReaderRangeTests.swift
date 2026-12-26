import Testing

@testable import PrepLog

@MainActor struct RoutineReaderRangeTests {
    /// Doubling the first number to check the range overflowed, which stopped the app.
    @Test func aVeryLargeRangeDoesNotCrash() {
        let result = RoutineReader.read(
            "Monday: Legs\nSquat 3x5000000000000000000 - 6000000000000000000", mainUnit: .kg)
        #expect(result.lines.map(\.repsTo) == [6_000_000_000_000_000_000])
    }
}
