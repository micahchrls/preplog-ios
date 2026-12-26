import SwiftUI

/// A number with big − and + buttons, for sweaty hands. It can be typed too.
struct StepperField: View {
    let label: String
    let prompt: String
    @Binding var text: String
    var keyboard = UIKeyboardType.numberPad
    /// What the number counts, under it. VoiceOver reads it with the label, unless the label says it already.
    var caption: String?
    /// Runs when the field is left.
    var left: () -> Void = {}
    let step: (Int) -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 0) {
            button("minus", "Less \(label.lowercased())") { step(-1) }
            VStack(spacing: 0) {
                TextField(label, text: $text, prompt: Text(prompt).foregroundStyle(.secondaryText))
                    .accessibilityLabel(spokenLabel)
                    .keyboardType(keyboard)
                    .focused($isFocused)
                    .onChange(of: isFocused) { if !isFocused { left() } }
                    .multilineTextAlignment(.center)
                    .fontWeight(text.isEmpty ? .regular : .semibold)
                    .frame(minWidth: 44, minHeight: 44)
                if let caption {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondaryText)
                        .padding(.bottom, 6)
                        .accessibilityHidden(true)
                }
            }
            button("plus", "More \(label.lowercased())") { step(1) }
        }
        .background(Color(.quaternarySystemFill), in: .rect(cornerRadius: 14))
        // Each − and + is its own button. In a list, a plain one would react to a tap anywhere in the row.
        .buttonStyle(.borderless)
    }

    private var spokenLabel: String {
        guard let caption, !label.hasSuffix(caption) else { return label }
        return "\(label), \(caption)"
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
