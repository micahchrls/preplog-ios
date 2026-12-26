import SwiftUI

extension View {
    /// Keeps Save, Done and Next in sight. From iOS 27, a closed iPhone Duo slides the top bar away while scrolling.
    @ViewBuilder
    func keepsTopBar() -> some View {
        if #available(iOS 27.0, *) {
            toolbarMinimizationBehavior(.never, for: .navigationBar)
        } else {
            self
        }
    }
}
