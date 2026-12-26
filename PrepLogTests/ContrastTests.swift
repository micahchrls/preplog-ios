import Testing
import UIKit

@testable import PrepLog

/// Text needs 4.5:1 against what is behind it (ios-design.md), in light, in dark and in a sheet.
@MainActor
struct ContrastTests {
    private static let looks: [UITraitCollection] = [UIUserInterfaceStyle.light, .dark].flatMap { style in
        [UIUserInterfaceLevel.base, .elevated].map { level in
            UITraitCollection {
                $0.userInterfaceStyle = style
                $0.userInterfaceLevel = level
            }
        }
    }

    @Test(arguments: ["SecondaryText", "AccentColor"])
    func textOnAScreenOrARow(name: String) throws {
        let color = try #require(UIColor(named: name))
        for look in Self.looks {
            for background in [UIColor.systemGroupedBackground, .secondarySystemGroupedBackground] {
                #expect(contrast(color, on: background, look) >= 4.5, "\(name), \(look.userInterfaceStyle.rawValue)")
            }
        }
    }

    @Test func warnings() throws {
        let background = try #require(UIColor(named: "WarningBackground"))
        for name in ["WarningText", "AccentColor"] {
            let color = try #require(UIColor(named: name))
            for look in Self.looks {
                #expect(contrast(color, on: background, look) >= 4.5, "\(name), \(look.userInterfaceStyle.rawValue)")
            }
        }
    }

    @Test func theMainButton() throws {
        let fill = try #require(UIColor(named: "ButtonFill"))
        for look in Self.looks { #expect(contrast(.white, on: fill, look) >= 4.5) }
    }

    @Test func aHintInAField() throws {
        let color = try #require(UIColor(named: "SecondaryText"))
        for look in Self.looks {
            #expect(contrast(color, on: .quaternarySystemFill, over: .secondarySystemGroupedBackground, look) >= 4.5)
        }
    }

    /// WCAG's contrast ratio. A see-through background is first mixed with what is under it.
    private func contrast(
        _ text: UIColor, on background: UIColor, over base: UIColor = .black, _ look: UITraitCollection
    ) -> Double {
        let (front, alpha) = parts(background, look)
        let mixed = zip(front, parts(base, look).0).map { $0 * alpha + $1 * (1 - alpha) }
        let both = [luminance(parts(text, look).0), luminance(mixed)].sorted()
        return (both[1] + 0.05) / (both[0] + 0.05)
    }

    private func parts(_ color: UIColor, _ look: UITraitCollection) -> ([Double], Double) {
        var (red, green, blue, alpha) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        color.resolvedColor(with: look).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return ([red, green, blue].map(Double.init), Double(alpha))
    }

    private func luminance(_ parts: [Double]) -> Double {
        let linear = parts.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
