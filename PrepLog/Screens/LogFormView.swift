import SwiftUI

/// Enters an exercise's missing sets. The sets that are saved already are shown, and #14 makes them editable.
struct LogFormView: View {
    let log: WorkoutLog
    /// The day it was opened for, also when midnight passes meanwhile.
    let day: Day
    let exercise: DayExercise

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var draft: LogDraft
    /// The sheet takes a moment to close, and a second tap on Save would add every set again.
    @State private var isSaved = false
    @State private var failure: SaveFailure?

    init(log: WorkoutLog, day: Day, exercise: DayExercise, mainUnit: WeightUnit) {
        self.log = log
        self.day = day
        self.exercise = exercise
        _draft = State(initialValue: LogDraft(exercise, mainUnit: mainUnit))
    }

    private var type: WeightType { exercise.planned.weightType }

    var body: some View {
        NavigationStack {
            List {
                ScreenTitle(exercise.planned.name, detail: exercise.planned.planText)
                if type == .bodyweight { kindPicker }
                if !exercise.saved.isEmpty { savedSets }
                newSets
                Section {
                    Button {
                        withAnimation { draft.addSet() }
                    } label: {
                        Label("Add Set", systemImage: "plus")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(.rect)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationBarTitleDisplayMode(.inline)
            .keepsTopBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .buttonStyle(.glassProminent)
                        .tint(.buttonFill)
                        .disabled(draft.sets == nil || isSaved)
                }
            }
            .alert(for: $failure, saving: "Log")
        }
    }

    // MARK: Parts

    private var kindPicker: some View {
        Section {
            let picker = Picker("Weight", selection: $draft.kind) {
                ForEach(BodyweightKind.allCases, id: \.self) { Text($0.name).tag(Optional($0)) }
            }
            // A segmented control keeps its text small, whatever the text size.
            if textSize.isAccessibilitySize {
                picker.pickerStyle(.inline).labelsHidden()
            } else {
                picker.pickerStyle(.segmented).controlSize(.large).frame(minHeight: 44)
            }
        } footer: {
            if draft.kind == nil {
                Text("Choose No Weight, Added or Assisted.").foregroundStyle(.secondaryText)
            }
        }
    }

    private var savedSets: some View {
        Section {
            ForEach(Array(exercise.saved.enumerated()), id: \.offset) { index, set in
                SideBySide {
                    Text("Set \(index + 1)")
                } trailing: {
                    Text(setText(set, as: type)).foregroundStyle(.secondaryText)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "Set \(index + 1), \(counted(set.reps, "rep")) \(spokenWeight(set.weight, as: type))")
            }
        } header: {
            DayHeader("Saved")
        }
    }

    private var newSets: some View {
        Section {
            ForEach(draft.rows) { row in
                NewSetRow(
                    number: exercise.saved.count + (draft.rows.firstIndex { $0.id == row.id } ?? 0) + 1,
                    weightCaption: draft.hasWeights ? draft.unit.rawValue + (type == .dumbbell ? " each" : "") : nil,
                    weight: Binding(get: { row.weight }, set: { draft.setWeight($0, of: row.id) }),
                    reps: Binding(get: { row.reps }, set: { draft.setReps($0, of: row.id) }),
                    leftWeight: { draft.endEntry() },
                    stepWeight: { draft.stepWeight(of: row.id, by: $0) },
                    stepReps: { draft.stepReps(of: row.id, by: $0) },
                    delete: { withAnimation { draft.deleteSet(row.id) } })
            }
        } header: {
            if !draft.rows.isEmpty { DayHeader("Working Sets") }
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                if let problem = draft.problem {
                    Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(.warningText)
                }
                Text(explanation).foregroundStyle(.secondaryText)
            }
        }
    }

    /// What the number means (R1), and that nothing is saved yet.
    private var explanation: String {
        let meaning =
            switch type {
            case .barbellOrMachine: "Total weight, plates only. 40 on each side is 80."
            case .dumbbell: "The weight of one dumbbell."
            case .bodyweight: "Never includes what you weigh."
            }
        // With saved sets, the weight comes from the last of them and not from the plan.
        return meaning + (exercise.saved.isEmpty ? " Filled in from your plan." : "")
            + " Nothing is saved until you tap Save."
    }

    private func save() {
        guard !isSaved, let sets = draft.sets else { return }
        do {
            try log.saveLog(sets, of: exercise.planned.name, on: day)
            isSaved = true
            dismiss()
        } catch {
            let failure = SaveFailure(error)
            isSaved = failure == .cannotReadBack
            self.failure = failure
        }
    }
}

/// One set: its number with a menu, its weight and its reps. On one line where that fits.
private struct NewSetRow: View {
    let number: Int
    /// Nil when there is no weight to enter.
    let weightCaption: String?
    @Binding var weight: String
    @Binding var reps: String
    let leftWeight: () -> Void
    let stepWeight: (Int) -> Void
    let stepReps: (Int) -> Void
    let delete: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                // Just fits an iPhone that is 390 pt wide.
                HStack(spacing: 4) {
                    menu("\(number)")
                    fields
                }
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 8) {
            menu("Set \(number)")
            fields
        }
    }

    @ViewBuilder private var fields: some View {
        if let weightCaption {
            StepperField(
                label: "Set \(number) weight", prompt: "–", text: $weight, keyboard: .decimalPad,
                caption: weightCaption, left: leftWeight, step: stepWeight
            )
            // Fixed, so that what is typed can't change the layout.
            .frame(idealWidth: 132, maxWidth: .infinity)
        }
        StepperField(label: "Set \(number) reps", prompt: "–", text: $reps, caption: "reps", step: stepReps)
            .frame(idealWidth: 132, maxWidth: .infinity)
    }

    private func menu(_ title: String) -> some View {
        Menu {
            Button("Delete Set", systemImage: "trash", role: .destructive, action: delete)
        } label: {
            HStack(spacing: 2) {
                Text(title).fontWeight(.medium)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
        }
        .accessibilityLabel("Set \(number), options")
    }
}
