import Foundation
import Testing

@testable import PrepLog

@MainActor struct WeightTests {
    private let english = Locale(identifier: "en_US")

    @Test(arguments: [
        ("82.5", 8250), ("82,5", 8250), ("80", 8000), ("0", 0), ("22.25", 2225), ("0.5", 50), ("+5", 500),
    ])
    func readsWhatPeopleType(text: String, hundredths: Int) {
        #expect(Weight(text, unit: .kg)?.hundredths == hundredths)
    }

    /// A hyphen and a real minus sign both mean assistance.
    @Test(arguments: ["-20", "−20"])
    func readsAssistanceAsNegative(text: String) {
        #expect(Weight(text, unit: .kg)?.hundredths == -2000)
    }

    /// "1,000" could be a thousand or one, and rounding "1.234" would save a number nobody entered.
    @Test(arguments: ["", " ", "abc", "1.234", "1,000", "8 0", ".", "5.", "--5", "12345678901234567890"])
    func refusesWhatItCannotKeepExactly(text: String) {
        #expect(Weight(text, unit: .kg) == nil)
    }

    @Test(arguments: [
        (8000, WeightUnit.kg, WeightType.barbellOrMachine, "80 kg"),
        (8250, .kg, .barbellOrMachine, "82.5 kg"),
        (0, .kg, .barbellOrMachine, "0 kg"),
        (10000, .lb, .barbellOrMachine, "100 lb"),
        (3000, .kg, .dumbbell, "30 kg each"),
        (0, .kg, .bodyweight, "bodyweight"),
        (500, .kg, .bodyweight, "+5 kg"),
        (-2000, .kg, .bodyweight, "−20 kg"),
    ])
    func showsWeightAsItsTypeSays(hundredths: Int, unit: WeightUnit, type: WeightType, text: String) {
        #expect(Weight(hundredths: hundredths, unit: unit).text(as: type, locale: english) == text)
    }

    @Test func usesTheRegionsDecimalMark() {
        let weight = Weight(hundredths: 8250, unit: .kg)
        #expect(weight.text(as: .barbellOrMachine, locale: Locale(identifier: "de_DE")) == "82,5 kg")
    }

    @Test(arguments: [("en_US", WeightUnit.lb), ("en_GB", .kg), ("nl_NL", .kg), ("en_AU", .kg)])
    func takesTheMainUnitFromTheRegion(region: String, unit: WeightUnit) {
        #expect(WeightUnit.main(for: Locale(identifier: region)) == unit)
    }

    @Test func keepsTheMainUnitOfTheFirstLaunch() throws {
        let name = "WeightTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        #expect(AppSettings(defaults: defaults, locale: Locale(identifier: "en_US")).mainUnit == .lb)
        #expect(AppSettings(defaults: defaults, locale: Locale(identifier: "nl_NL")).mainUnit == .lb)
    }
}

extension WeightTests {
    /// R58: an empty bar is 0, a dumbbell is never 0, and only bodyweight has assistance.
    @Test(arguments: [
        (0, WeightType.barbellOrMachine, true), (-500, .barbellOrMachine, false), (8000, .barbellOrMachine, true),
        (0, .dumbbell, false), (200, .dumbbell, true), (-200, .dumbbell, false),
        (0, .bodyweight, true), (500, .bodyweight, true), (-2000, .bodyweight, true),
    ])
    func knowsWhichWeightsATypeCanHave(hundredths: Int, type: WeightType, allowed: Bool) {
        #expect(Weight(hundredths: hundredths, unit: .kg).isAllowed(for: type) == allowed)
    }
}
