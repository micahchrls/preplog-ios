import Testing

@testable import PrepLog

/// Day headings written short, as in "Mon. & Thu.", or as a range (R89).
@MainActor struct RoutineReaderDayHeadingTests {
    private func read(_ heading: String) -> ReadRoutine {
        RoutineReader.read("\(heading)\nBench press 3x10", mainUnit: .kg)
    }

    /// Otherwise the second day would become a rest day without a warning.
    @Test(arguments: [
        "Mon. & Thu.: Upper", "Mon.-Thu.", "Monday to Friday", "Monday through Friday", "Mon thru Thu",
    ])
    func aSecondDayIsListed(heading: String) {
        let result = read(heading)
        #expect(result.unread.map(\.text) == [heading])
        #expect(result.unread.map(\.reason) == ["Only Monday was read. Give each day its own lines."])
        #expect(result.titles == [.monday: "Monday"])
    }

    @Test(arguments: [
        ("Mon. Legs", "Legs"), ("Mon.: Legs", "Legs"), ("Mon.", "Monday"), ("Mon to failure", "to failure"),
    ])
    func theTitleStartsAfterTheDay(heading: String, title: String) {
        let result = read(heading)
        #expect(result.titles == [.monday: title])
        #expect(result.unread.isEmpty)
    }

    @Test func aShortDayCanBeARestDay() {
        let result = RoutineReader.read("Monday: Legs\nSquat 3x5\nTue. rest", mainUnit: .kg)
        #expect(result.unread.isEmpty)
        #expect(result.titles == [.monday: "Legs"])
    }
}
