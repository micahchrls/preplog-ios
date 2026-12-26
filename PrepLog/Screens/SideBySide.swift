import SwiftUI

/// Two parts of a row next to each other, or below each other at the accessibility text sizes.
struct SideBySide<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                leading
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 12) {
                leading.frame(maxWidth: .infinity, alignment: .leading)
                trailing
            }
        }
    }
}
