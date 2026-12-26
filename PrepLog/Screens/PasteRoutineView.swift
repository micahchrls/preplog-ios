import SwiftUI

/// Paste, then check, then save. Nothing is saved before the last step.
struct PasteRoutineView: View {
    let log: WorkoutLog
    let mainUnit: WeightUnit
    let saved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    /// The text the draft was read from, so going back and on again keeps corrections unless the text changed.
    @State private var readText: String?
    @State private var draft = RoutineDraft(ReadRoutine(), known: [:])
    @State private var isChecking = false
    @State private var isAskingToDiscard = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        "Your routine", text: $text,
                        prompt: Text("Monday: Legs\nSquat 3x5 100 kg\nLeg press 3x10").foregroundStyle(.secondaryText),
                        axis: .vertical
                    )
                    .lineLimit(8...)
                    .accessibilityLabel("Your routine")
                    .autocorrectionDisabled()
                } footer: {
                    Text(
                        "Write the day first, then one exercise per line, like “Squat 3x5 100 kg”. You check the result before it’s saved."
                    )
                    .foregroundStyle(.secondaryText)
                }
                Section {
                    // The system's own button, so iOS doesn't ask for permission to paste.
                    PasteButton(payloadType: String.self) { strings in add(strings.joined(separator: "\n")) }
                        .buttonBorderShape(.capsule)
                        .tint(.buttonFill)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Paste Routine")
            .navigationBarTitleDisplayMode(.inline)
            .keepsTopBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { if isEmpty { dismiss() } else { isAskingToDiscard = true } }
                        .confirmationDialog(
                            "Your changes haven’t been saved.", isPresented: $isAskingToDiscard,
                            titleVisibility: .visible
                        ) {
                            Button("Discard Changes", role: .destructive) { dismiss() }
                            Button("Keep Editing", role: .cancel) {}
                        }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Next", action: read)
                        .buttonStyle(.glassProminent)
                        .tint(.buttonFill)
                        .disabled(isEmpty)
                }
            }
            .navigationDestination(isPresented: $isChecking) {
                CheckRoutineView(draft: $draft, mainUnit: mainUnit) {
                    try log.saveRoutine($0)
                } saved: {
                    saved()
                }
            }
        }
        // iOS has no way to ask after a swipe has started, so with changes only Cancel leaves.
        .interactiveDismissDisabled(!isEmpty)
    }

    private var isEmpty: Bool { text.allSatisfy(\.isWhitespace) }

    private func add(_ pasted: String) {
        text = isEmpty ? pasted : text + "\n" + pasted
    }

    private func read() {
        if readText != text {
            draft = RoutineDraft(RoutineReader.read(text, mainUnit: mainUnit), known: log.exercises)
            readText = text
        }
        isChecking = true
    }
}
