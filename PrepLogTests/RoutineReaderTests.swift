import Testing

@testable import PrepLog

@MainActor struct RoutineReaderTests {
    private func read(_ text: String, unit: WeightUnit = .kg) -> ReadRoutine {
        RoutineReader.read(text, mainUnit: unit)
    }

    /// One line under a Monday heading.
    private func readLine(_ line: String, unit: WeightUnit = .kg) -> ReadRoutine {
        read("Monday: Legs\n\(line)", unit: unit)
    }

    private func short(_ line: ReadLine) -> String {
        let weight = line.startingWeight.map { " \($0.hundredths) \($0.unit.rawValue)" } ?? ""
        return "\(line.name) \(line.sets) \(line.repsFrom)-\(line.repsTo)\(weight)"
    }

    @Test func readsTheSampleRoutine() {
        let result = read(SampleRoutine.text)
        #expect(
            result.titles == [
                .monday: "Legs", .tuesday: "Shoulders and arms", .thursday: "Chest and back", .saturday: "Full body",
            ])
        #expect(
            result.lines.filter { $0.weekday == .monday }.map(short) == [
                "Squat 3 5-5 10000 kg", "Leg press 3 10-10", "Romanian deadlift 3 8-10", "Calf raise 4 12-12",
            ])
        #expect(
            result.lines.filter { $0.weekday == .tuesday }.map(short) == [
                "Dumbbell shoulder press 3 8-12", "Lateral raise 3 12-12", "Dumbbell curl 3 10-10",
                "Triceps pushdown 3 12-12", "Pull-up 2 8-8",
            ])
        #expect(
            result.lines.filter { $0.weekday == .thursday }.map(short) == [
                "Bench press 3 10-10 8000 kg", "Incline dumbbell press 3 8-12 3000 kg", "Lat pulldown 4 10-10",
                "Pull-up 3 8-8", "Cable fly 3 12-12",
            ])
        #expect(
            result.lines.filter { $0.weekday == .saturday }.map(short) == [
                "Deadlift 3 5-5", "Hip thrust 3 8-8", "Leg curl 3 12-12", "Dip 3 8-10",
            ])
        #expect(result.unread.map(\.text) == ["Seated row, three sets of ten", "Abs if there's time"])
        #expect(result.unread.map(\.reason) == ["No sets and reps found.", "No sets and reps found."])
        #expect(result.unread.map(\.weekday) == [.thursday, .saturday])
        #expect(result.unread.allSatisfy { $0.canFix })
    }

    @Test(arguments: [
        ("Squat 3x5 100", "Squat 3 5-5 10000 kg"),
        ("Squat 3x5 100 lb", "Squat 3 5-5 10000 lb"),
        ("Squat 3x5 100lbs", "Squat 3 5-5 10000 lb"),
        ("Squat 3x5 22,5 kg", "Squat 3 5-5 2250 kg"),
        ("Squat 3x5 100 kilos", "Squat 3 5-5 10000 kg"),
        ("Squat, 3x5, 100 kg", "Squat 3 5-5 10000 kg"),
        ("Squat: 3x5 at 100 kg", "Squat 3 5-5 10000 kg"),
        ("Squat 3x5 @ 100 kg", "Squat 3 5-5 10000 kg"),
        ("Pull-up 3x8 -20 kg", "Pull-up 3 8-8 -2000 kg"),
        ("Pull-up 3x8-12 −20 kg", "Pull-up 3 8-12 -2000 kg"),
        ("Dip 3x8 +5 kg", "Dip 3 8-8 500 kg"),
        ("Pull-up 3x8 bodyweight", "Pull-up 3 8-8 0 kg"),
        ("- Squat 3x5", "Squat 3 5-5"),
        ("• Squat 3x5", "Squat 3 5-5"),
        ("2. Squat 3x5", "Squat 3 5-5"),
        ("Squat 3 × 8–12", "Squat 3 8-12"),
        ("Squat 3X8 - 12", "Squat 3 8-12"),
        ("Squat\u{00A0}3x5\u{00A0}100\u{00A0}kg", "Squat 3 5-5 10000 kg"),
        ("  Squat   3x5  ", "Squat 3 5-5"),
        ("Squat\t3x5", "Squat 3 5-5"),
        ("21s curl 3x7", "21s curl 3 7-7"),
        ("Back-off squat 3x5", "Back-off squat 3 5-5"),
        ("- [ ] Squat 3x5", "Squat 3 5-5"),
        ("[x] Squat 3x5", "Squat 3 5-5"),
        ("☐ Squat 3x5", "Squat 3 5-5"),
    ])
    func readsTheUsualWaysToWriteALine(line: String, expected: String) {
        let result = readLine(line)
        #expect(result.lines.map(short) == [expected])
        #expect(result.unread.isEmpty)
    }

    @Test func usesTheMainUnitWithoutAUnit() {
        #expect(readLine("Squat 3x5 225", unit: .lb).lines.map(short) == ["Squat 3 5-5 22500 lb"])
    }

    /// Whatever isn't understood is shown to the lifter. Nothing is dropped or guessed.
    @Test(arguments: [
        ("Bench press 3x10 60 kg each side", "Couldn’t read “each side”."),
        ("Bench press 3x10 heavy", "Couldn’t read “heavy”."),
        ("Bench press 3x10 80 kg 90 kg", "Couldn’t read “90 kg”."),
        ("Bench press 3x10 80.125 kg", "Couldn’t read “80.125 kg”."),
        ("Pull-up 3x8 -20", "Couldn’t read “-20”."),
        ("Bench press 3x5x100", "Couldn’t read “x100”."),
        ("Bench press 80 kg 3x10", "Couldn’t read “80 kg”."),
        ("Bench press @ 82.5kg, 3x10", "Couldn’t read “82.5kg”."),
        ("Bench press 80 3x10", "Couldn’t read “80”."),
        ("Bench press 3x10 - 60", "Couldn’t read “- 60”."),
        ("Bench press 3x10 - 60 kg", "Couldn’t read “- 60 kg”."),
        ("Bench press 3x10- 60", "Couldn’t read “- 60”."),
        ("Squat 100x5", "More than 20 sets."),
        ("Squat 0x5", "No sets and reps found."),
        ("Squat 3x0", "No sets and reps found."),
        ("Squat 3x12-8", "No sets and reps found."),
        ("3x10", "No exercise name found."),
        ("Squat", "No sets and reps found."),
    ])
    func listsWhatItCannotRead(line: String, reason: String) {
        let result = readLine(line)
        #expect(result.lines.isEmpty)
        #expect(result.unread.map(\.reason) == [reason])
        #expect(result.unread.map(\.text) == [line])
        #expect(result.unread.first?.canFix == true)
    }

    @Test func aLineAboveEveryDayCanOnlyBeLeftOut() throws {
        let result = read("My new program\nMonday: Legs\nSquat 3x5")
        let unread = try #require(result.unread.only)
        #expect((unread.text, unread.reason, unread.canFix) == ("My new program", "No day above this line.", false))
        #expect(result.lines.map(short) == ["Squat 3 5-5"])
    }

    @Test func aDayAndAnExerciseOnOneLineIsNotATitle() throws {
        let result = read("Monday: Squat 3x5\nLeg press 3x10")
        let unread = try #require(result.unread.only)
        #expect((unread.text, unread.reason) == ("Monday: Squat 3x5", "Put the day on its own line."))
        #expect(!unread.canFix)
        #expect(result.lines.map(short) == ["Leg press 3 10-10"])
        #expect(result.lines.first?.weekday == .monday)
        #expect(result.titles == [.monday: "Monday"])
    }

    @Test func aWeightBeforeTheSetsIsNotPartOfTheName() {
        #expect(readLine("Bench press @ 80 kg 3x10").unread.map(\.name) == ["Bench press"])
    }

    /// Otherwise the second day would become a rest day without a word.
    @Test(arguments: [
        "Mon/Thu: Upper", "Monday & Thursday", "Mon, Thu: Upper", "Mon - Thu", "Monday and Thursday: Upper",
        "Mon + Thu Upper",
    ])
    func twoDaysInOneHeadingAreListed(heading: String) throws {
        let result = read("\(heading)\nBench press 3x10")
        let unread = try #require(result.unread.only)
        #expect((unread.text, unread.canFix) == (heading, false))
        #expect(unread.reason == "Only Monday was read. Give each day its own lines.")
        #expect(result.lines.map(\.weekday) == [.monday])
        #expect(result.titles == [.monday: "Monday"])
    }

    @Test func aDayThatAppearsTwiceKeepsBothParts() throws {
        let result = read("Monday: Legs\nSquat 3x5\nTuesday: Arms\nCurl 3x10\nMonday: More legs\nLeg press 3x10")
        #expect(result.lines.filter { $0.weekday == .monday }.map(\.name) == ["Squat", "Leg press"])
        #expect(result.titles[.monday] == "Legs")
        let unread = try #require(result.unread.only)
        #expect((unread.text, unread.reason) == ("Monday: More legs", "Monday is already above."))
        #expect(!unread.canFix)
    }

    @Test func anExerciseTwiceInADayIsListed() throws {
        let result = read("Monday: Push\nBench press 3x5\nbench Press 3x10\nTuesday: More\nBench press 3x8")
        #expect(result.lines.map(short) == ["Bench press 3 5-5", "Bench press 3 8-8"])
        let unread = try #require(result.unread.only)
        #expect((unread.text, unread.reason) == ("bench Press 3x10", "Already in this day."))
    }

    @Test func aDayWithNothingBelowItIsListed() throws {
        let result = read("Friday: Cardio\nSaturday: Legs\nSquat 3x5\nSunday")
        #expect(result.unread.map(\.text) == ["Friday: Cardio", "Sunday"])
        #expect(result.unread.allSatisfy { $0.reason == "No exercises under this day." && !$0.canFix })
        #expect(result.titles == [.saturday: "Legs"])
    }

    @Test func restDaysAreNotListed() {
        let result = read("Monday: Legs\nSquat 3x5\nTuesday: rest\nWednesday - Rest day\nThursday\nCurl 3x10")
        #expect(result.unread.isEmpty)
        #expect(result.titles == [.monday: "Legs", .thursday: "Thursday"])
    }

    @Test func aTitleThatStartsWithRestIsNotARestDay() {
        let result = read("Monday: Rest-pause chest\nBench press 3x10")
        #expect(result.titles == [.monday: "Rest-pause chest"])
        #expect(result.unread.isEmpty)
    }

    @Test(arguments: [
        "Mondays: Legs", "Mon: Legs", "mon Legs", "MONDAY - Legs", "Monday – Legs", "Monday, Legs", "- Monday: Legs",
    ])
    func readsTheUsualWaysToWriteADay(heading: String) {
        let result = read("\(heading)\nSquat 3x5")
        #expect(result.titles == [.monday: "Legs"])
        #expect(result.lines.count == 1)
        #expect(result.unread.isEmpty)
    }

    /// Otherwise its exercises would join the day above, and leaving out the heading would hide that.
    @Test(arguments: ["Wednsday: Arms", "Thrusday", "Tusday - Arms"])
    func aMisspelledDayDoesNotAddToTheDayAbove(heading: String) {
        let result = read("Monday: Legs\nSquat 3x5\n\(heading)\nCurl 3x10")
        #expect(result.lines.map(short) == ["Squat 3 5-5"])
        #expect(result.unread.map(\.text) == [heading, "Curl 3x10"])
        #expect(result.unread.map(\.reason) == ["Is this a day? Check the spelling.", "No day above this line."])
        #expect(result.unread.allSatisfy { !$0.canFix })
    }

    @Test func aWordThatStartsLikeADayIsNotADay() {
        #expect(readLine("Sunrise squat 3x5").lines.map(\.name) == ["Sunrise squat"])
        #expect(readLine("Monster walk 3x10").lines.map(\.name) == ["Monster walk"])
    }

    @Test func readsWindowsLineEnds() {
        let result = read("Monday: Legs\r\nSquat 3x5\r\n\r\nLeg press 3x10\r\n")
        #expect(result.lines.map(short) == ["Squat 3 5-5", "Leg press 3 10-10"])
        #expect(result.unread.isEmpty)
    }

    /// The place in the text is what puts a corrected line back where it was.
    @Test func everyLineRemembersItsPlace() {
        let result = read("Monday: Legs\nSquat 3x5\nsomething\nLeg press 3x10")
        #expect(result.lines.map(\.id) == [1, 3])
        #expect(result.unread.map(\.id) == [2])
    }
}

/// The mockup's sample, exactly (`SAMPLE` in mockup.html).
enum SampleRoutine {
    static let text = """
        Monday: Legs
        Squat 3x5 100 kg
        Leg press 3x10
        Romanian deadlift 3x8-10
        Calf raise 4x12

        Tuesday: Shoulders and arms
        Dumbbell shoulder press 3x8-12
        Lateral raise 3x12
        Dumbbell curl 3x10
        Triceps pushdown 3x12
        Pull-up 2x8

        Thursday: Chest and back
        Bench press 3x10 80 kg
        Seated row, three sets of ten
        Incline dumbbell press 3x8-12 30 kg
        Lat pulldown 4x10
        Pull-up 3x8
        Cable fly 3x12

        Saturday: Full body
        Deadlift 3x5
        Hip thrust 3x8
        Leg curl 3x12
        Dip 3x8-10
        Abs if there's time
        """
}
