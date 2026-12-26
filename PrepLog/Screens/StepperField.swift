import SwiftUI

/// A number with big − and + buttons, for sweaty hands. It can be typed too.
struct StepperField: View {
    let label: String
    let prompt: String
    @Binding var text: String
    var keyboard = UIKeyboardType.numberPad
    let step: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            button("minus", "Less \(label.lowercased())") { step(-1) }
            TextField(label, text: $text, prompt: Text(prompt).foregroundStyle(.secondaryText))
                .accessibilityLabel(label)
                .keyboardType(keyboard)
                .multilineTextAlignment(.center)
                .fontWeight(text.isEmpty ? .regular : .semibold)
                .frame(minWidth: 44, minHeight: 44)
            button("plus", "More \(label.lowercased())") { step(1) }
        }
        .background(Color(.quaternarySystemFill), in: .rect(cornerRadius: 14))
        // Each − and + is its own button. In a list, a plain one would react to a tap anywhere in the row.
        .buttonStyle(.borderless)
    }

    private func button(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .fontWeight(.medium)
                .foregroundStyle(Color.primary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel(label)
    }
}
