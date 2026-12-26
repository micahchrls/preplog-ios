import SwiftUI

/// Shown instead of the app when the saved log can't be opened. #33 designs the proper screen.
struct CannotOpenLogView: View {
    var body: some View {
        MessageView(
            symbol: "exclamationmark.triangle", title: "Couldn’t Open Your Log",
            text:
                "PrepLog couldn’t read the log saved on this iPhone. Nothing was changed or deleted. Close PrepLog and open it again."
        ) {}
    }
}

#Preview { CannotOpenLogView() }
