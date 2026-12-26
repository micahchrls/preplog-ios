import Foundation

/// Choices that aren't part of the saved log.
final class AppSettings {
    private static let mainUnitKey = "mainUnit"

    /// The unit for exercises without a weight yet. Taken from the region once, so moving abroad never changes it.
    let mainUnit: WeightUnit

    init(defaults: UserDefaults, locale: Locale) {
        if let saved = defaults.string(forKey: Self.mainUnitKey).flatMap(WeightUnit.init(rawValue:)) {
            mainUnit = saved
        } else {
            mainUnit = WeightUnit.main(for: locale)
            defaults.set(mainUnit.rawValue, forKey: Self.mainUnitKey)
        }
    }
}
