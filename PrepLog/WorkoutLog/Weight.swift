import Foundation

/// The raw values are saved in the log: never rename them.
nonisolated enum WeightUnit: String, CaseIterable {
    case kg, lb

    static func main(for locale: Locale) -> WeightUnit {
        locale.measurementSystem == .us ? .lb : .kg
    }
}

/// A weight in the unit it was entered in. What the number means depends on the exercise's weight type.
///
/// Whole hundredths, like cents, so saving never changes a number (ADR 0005). Assistance is negative.
nonisolated struct Weight: Hashable {
    let hundredths: Int
    let unit: WeightUnit
}

nonisolated extension Weight {
    /// Reads "82.5" or "82,5", in the digits of any region. Returns nil for anything it can't keep exactly, instead of rounding.
    init?(_ text: String, unit: WeightUnit) {
        let pattern = /([+\-−])?(\d{1,5})(?:[.,](\d{1,2}))?/
        guard let match = text.latinDigits.trimmingCharacters(in: .whitespaces).wholeMatch(of: pattern),
            let whole = Int(match.2),
            let fraction = Int((match.3.map(String.init) ?? "").padding(toLength: 2, withPad: "0", startingAt: 0))
        else { return nil }
        let isNegative = match.1 == "-" || match.1 == "−"
        self.init(hundredths: (whole * 100 + fraction) * (isNegative ? -1 : 1), unit: unit)
    }

    /// An empty bar is 0, a dumbbell always weighs something, and only bodyweight can have assistance (R58).
    func isAllowed(for type: WeightType) -> Bool {
        switch type {
        case .barbellOrMachine: hundredths >= 0
        case .dumbbell: hundredths > 0
        case .bodyweight: true
        }
    }

    /// How much one tap on + or − changes, in hundredths (R60).
    static func step(for type: WeightType, unit: WeightUnit) -> Int {
        if unit == .lb { return 500 }
        return type == .dumbbell ? 200 : 250
    }

    /// "80 kg", "30 kg each", "bodyweight", "+5 kg" or "−20 kg".
    func text(as type: WeightType, locale: Locale = .current) -> String {
        let amount = "\(number(locale: locale)) \(unit.rawValue)"
        switch type {
        case .barbellOrMachine: return sign(plus: "") + amount
        case .dumbbell: return sign(plus: "") + amount + " each"
        case .bodyweight: return hundredths == 0 ? "bodyweight" : sign(plus: "+") + amount
        }
    }

    /// The number without its sign or unit, with the region's decimal mark.
    func number(locale: Locale = .current) -> String {
        let value = Decimal(abs(hundredths)) / 100
        return value.formatted(.number.grouping(.never).precision(.fractionLength(0...2)).locale(locale))
    }

    /// The number as it is typed: "82.5" or "−20".
    func typed(locale: Locale = .current) -> String { sign(plus: "") + number(locale: locale) }

    private func sign(plus: String) -> String { hundredths < 0 ? "−" : plus }
}

nonisolated extension String {
    /// "٨٢٫٥" as "82.5". Fields are filled in, and typed in, with the region's own digits, which `Int` doesn't read.
    var latinDigits: String {
        String(
            String.UnicodeScalarView(
                unicodeScalars.map { scalar in
                    if scalar == "٫" { return "." }
                    guard scalar.properties.numericType == .decimal, let value = scalar.properties.numericValue,
                        let digit = Unicode.Scalar(48 + UInt32(value))
                    else { return scalar }
                    return digit
                }))
    }
}
