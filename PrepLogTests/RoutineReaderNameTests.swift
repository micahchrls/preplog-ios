import Testing

@testable import PrepLog

/// A name is saved as it was written, even where it holds the letter that means "times" (R89).
@MainActor struct RoutineReaderNameTests {
    @Test(arguments: [
        ("TRX row 3x10", "TRX row"), ("X-band walk 3x12", "X-band walk"), ("GHD X raise 3X10", "GHD X raise"),
        ("[X] TRX row 3 X 10", "TRX row"), ("[x] Squat 3X5", "Squat"), ("Squat 3×5", "Squat"),
    ])
    func keepsTheNameAsWritten(line: String, name: String) {
        let result = RoutineReader.read("Monday: Legs\n\(line)", mainUnit: .kg)
        #expect(result.lines.map(\.name) == [name])
        #expect(result.unread.isEmpty)
    }
}
