import SwiftUI

/// Fix Line for a line that couldn't be read, or Exercise for one that was read wrong.
struct LineCorrectionView: View {
    @State var correction: LineCorrection
    let existingKind: (String) -> DraftKind?
    let done: (LineCorrection, ReadLine) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Form {
            Section {
                SideBySide {
                    Text("Name").accessibilityHidden(true)
                } trailing: {
                    TextField("Name", text: $correction.name, axis: .vertical)
                        .accessibilityLabel("Name")
                        .autocorrectionDisabled()
                        .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .trailing)
                }
                SideBySide {
                    Text("Weight type").accessibilityHidden(true)
                } trailing: {
                    if correction.isWeightTypeFixed {
                        FixedWeightType(label: "Weight type", type: correction.weightType)
                    } else {
                        WeightTypePicker(label: "Weight type", selection: $correction.weightType)
                    }
                }
                SideBySide {
                    Text("Main muscle").accessibilityHidden(true)
                } trailing: {
                    MainMusclePicker(label: "Main muscle", selection: $correction.mainMuscle)
                }
            } header: {
                if let pasted = correction.pasted {
                    DayHeader("You pasted “\(pasted)”.")
                }
            } footer: {
                if correction.isWeightTypeFixed {
                    Text(
                        "The weight type is fixed once an exercise has logs, because changing it would change what those logs mean. To count it differently, add it as a new exercise."
                    )
                    .foregroundStyle(.secondaryText)
                }
            }
            Section {
                row("Sets") {
                    StepperField(label: "Sets", prompt: "sets", text: $correction.sets) {
                        correction.step(\.sets, by: $0)
                    }
                }
                row("Reps, from") {
                    StepperField(label: "Reps, from", prompt: "reps", text: $correction.repsFrom) {
                        correction.step(\.repsFrom, by: $0)
                    }
                }
                row("Reps, to") {
                    StepperField(label: "Reps, to", prompt: "same", text: $correction.repsTo) {
                        correction.step(\.repsTo, by: $0)
                    }
                }
            } header: {
                DayHeader("Plan")
            } footer: {
                if let problem = correction.planProblem {
                    Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(.warningText)
                } else {
                    Text("Leave “Reps, to” empty for fixed reps.").foregroundStyle(.secondaryText)
                }
            }
            Section {
                row(correction.weightType == .dumbbell ? "\(correction.unit.rawValue) each" : correction.unit.rawValue)
                {
                    // Assistance needs a minus, which the decimal keypad doesn't have.
                    StepperField(
                        label: "Starting weight", prompt: "none", text: $correction.startingWeight,
                        keyboard: correction.weightType == .bodyweight ? .numbersAndPunctuation : .decimalPad
                    ) { correction.stepWeight(by: $0) }
                }
                Picker("Unit", selection: $correction.unit) {
                    ForEach(WeightUnit.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
            } header: {
                DayHeader("Starting Weight")
            } footer: {
                if let problem = correction.weightProblem {
                    Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(.warningText)
                } else {
                    Text("Optional. Used until this exercise has a last time.").foregroundStyle(.secondaryText)
                }
            }
        }
        .onChange(of: correction.name) { correction.nameChanged(existing: existingKind(correction.name)) }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(correction.pasted == nil ? "Exercise" : "Fix Line")
        .navigationBarTitleDisplayMode(.inline)
        .keepsTopBar()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    guard let line = correction.line else { return }
                    done(correction, line)
                    dismiss()
                }
                .buttonStyle(.glassProminent)
                .tint(.buttonFill)
                .disabled(correction.line == nil)
            }
        }
    }

    private func row(_ label: String, @ViewBuilder field: () -> some View) -> some View {
        let field = field()
        return SideBySide {
            // The field says its own name.
            Text(label).accessibilityHidden(true)
        } trailing: {
            field.frame(idealWidth: 170, maxWidth: textSize.isAccessibilitySize ? .infinity : 170)
        }
    }
}
