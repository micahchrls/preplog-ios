import SwiftUI

struct CheckRoutineView: View {
    @Binding var draft: RoutineDraft
    let mainUnit: WeightUnit
    let save: ([RoutineDay]) throws -> Void
    let saved: () -> Void

    @State private var correction: LineCorrection?
    @State private var failure: SaveFailure?

    var body: some View {
        List {
            Section {
            } footer: {
                Text(summary).font(.callout).foregroundStyle(.secondaryText)
            }
            if !draft.unread.isEmpty {
                Section {
                    ForEach(draft.unread) { line in
                        UnreadRow(line: line) {
                            correction = LineCorrection(
                                fixing: line, kind: draft.kind(of: line.name), mainUnit: mainUnit)
                        } leaveOut: {
                            withAnimation { draft.leaveOut(line.id) }
                        }
                    }
                } header: {
                    DayHeader("Fix Before Saving")
                }
                .listRowBackground(Color.warningBackground)
            }
            ForEach(draft.days) { day in
                Section {
                    ForEach(day.lines) { line in
                        CheckRow(
                            line: line, problem: draft.problem(with: line), weightType: weightType(of: line),
                            isWeightTypeFixed: draft.kind(of: line.name).isWeightTypeFixed,
                            mainMuscle: mainMuscle(of: line)
                        ) {
                            correction = LineCorrection(
                                correcting: line, kind: draft.kind(of: line.name), mainUnit: mainUnit)
                        } leaveOut: {
                            withAnimation { draft.leaveOut(line.id) }
                        }
                    }
                } header: {
                    DayHeader("\(day.weekday.name): \(day.title)")
                }
            }
        }
        .navigationTitle("Check Routine")
        .navigationBarTitleDisplayMode(.inline)
        .keepsTopBar()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: trySaving)
                    .buttonStyle(.glassProminent)
                    .tint(.buttonFill)
                    .disabled(draft.settled == nil)
            }
        }
        .navigationDestination(item: $correction) { correction in
            LineCorrectionView(correction: correction, existingKind: draft.existingKind) { corrected, line in
                draft.setWeightType(corrected.weightType, for: line.name)
                if let muscle = corrected.mainMuscle { draft.setMainMuscle(muscle, for: line.name) }
                draft.put(line)
            }
        }
        .alert(failure?.title ?? "", isPresented: isShowingFailure, presenting: failure) { _ in
            Button("OK") {}
        } message: {
            Text($0.message)
        }
    }

    private var summary: String {
        let exercises = draft.days.reduce(0) { $0 + $1.lines.count }
        let hasFixed = draft.days.contains { $0.lines.contains { draft.kind(of: $0.name).isWeightTypeFixed } }
        return
            "\(counted(draft.days.count, "day")), \(counted(exercises, "exercise")). Check each weight type and main muscle."
            + (hasFixed ? " Exercises with logs keep their weight type." : "")
    }

    private func weightType(of line: ReadLine) -> Binding<WeightType> {
        Binding(get: { draft.kind(of: line.name).weightType }, set: { draft.setWeightType($0, for: line.name) })
    }

    private func mainMuscle(of line: ReadLine) -> Binding<MainMuscle?> {
        Binding(
            get: { draft.kind(of: line.name).mainMuscle },
            set: { if let muscle = $0 { draft.setMainMuscle(muscle, for: line.name) } })
    }

    private func trySaving() {
        guard let days = draft.settled else { return }
        do {
            try save(days)
            saved()
        } catch LogError.unreadable {
            failure = .cannotReadBack
        } catch {
            failure = .notSaved
        }
    }

    private var isShowingFailure: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }
}

private enum SaveFailure {
    case notSaved
    /// It was written, but reading it back failed. Saying that nothing was saved would be wrong.
    case cannotReadBack

    var title: String {
        switch self {
        case .notSaved: "Couldn’t Save Your Routine"
        case .cannotReadBack: "Couldn’t Show Your Routine"
        }
    }

    var message: String {
        switch self {
        case .notSaved: "Nothing was saved. Everything you entered is still here."
        case .cannotReadBack: "It was saved, but PrepLog couldn’t read it back. Close PrepLog and open it again."
        }
    }
}

private struct UnreadRow: View {
    let line: UnreadLine
    let fix: () -> Void
    let leaveOut: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(line.text).fontWeight(.semibold)
            Text(line.reason)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.warningText)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 20) { buttons }
                VStack(alignment: .leading, spacing: 0) { buttons }
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        if line.canFix {
            RowButton(
                title: line.reason == RoutineReader.noSets ? "Add Sets and Reps" : "Fix Line", line: line.text,
                action: fix)
        }
        RowButton(title: "Leave Out", line: line.text, action: leaveOut)
    }
}

/// A text button in a list row, with a full tap area.
private struct RowButton: View {
    let title: String
    /// Which line it's about, for VoiceOver.
    let line: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.semibold)
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("\(title), \(line)")
    }
}

private struct CheckRow: View {
    let line: ReadLine
    let problem: String?
    @Binding var weightType: WeightType
    let isWeightTypeFixed: Bool
    @Binding var mainMuscle: MainMuscle?
    let correct: () -> Void
    let leaveOut: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: correct) {
                SideBySide {
                    name
                } trailing: {
                    plan
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .accessibilityLabel("\(line.name), \(spokenPlan)")
            .accessibilityHint("Corrects this line.")
            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.warningText)
                RowButton(title: "Leave Out", line: line.name, action: leaveOut)
            }
            SideBySide {
                typePicker
            } trailing: {
                musclePicker
            }
        }
        .buttonStyle(.borderless)
    }

    private var name: some View {
        Text(line.name).fontWeight(.semibold).foregroundStyle(Color.primary)
    }

    private var plan: some View {
        let sets = setsAndRepsText(sets: line.sets, repsFrom: line.repsFrom, repsTo: line.repsTo)
        let weight = line.startingWeight.map { ", \($0.text(as: weightType))" } ?? ""
        return Text(sets + weight).foregroundStyle(.secondaryText)
    }

    private var spokenPlan: String {
        spokenPlanText(
            sets: line.sets, repsFrom: line.repsFrom, repsTo: line.repsTo, weight: line.startingWeight, type: weightType
        )
    }

    @ViewBuilder private var typePicker: some View {
        let label = "Weight type of \(line.name)"
        if isWeightTypeFixed {
            FixedWeightType(label: label, type: weightType)
        } else {
            WeightTypePicker(label: label, selection: $weightType)
        }
    }

    private var musclePicker: some View {
        MainMusclePicker(label: "Main muscle of \(line.name)", selection: $mainMuscle)
    }
}
