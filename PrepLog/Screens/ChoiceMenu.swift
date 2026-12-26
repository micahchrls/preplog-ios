import SwiftUI

/// A menu that shows its choice. SwiftUI's own menu picker keeps the height of one line, so at the largest text sizes
/// its text is drawn over the line above it.
struct ChoiceMenu<Choice: Hashable>: View {
    /// What is being chosen, for VoiceOver.
    let label: String
    /// The text of the current choice.
    let current: String
    @Binding var selection: Choice
    let choices: [(value: Choice, name: String)]

    var body: some View {
        Menu {
            Picker(label, selection: $selection) {
                ForEach(choices, id: \.value) { Text($0.name).tag($0.value) }
            }
        } label: {
            HStack(spacing: 4) {
                Text(current)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
        }
        .accessibilityLabel(label)
        .accessibilityValue(current)
    }
}

struct WeightTypePicker: View {
    let label: String
    @Binding var selection: WeightType

    var body: some View {
        ChoiceMenu(
            label: label, current: selection.name, selection: $selection,
            choices: WeightType.allCases.map { ($0, $0.name) })
    }
}

/// In place of the picker once the exercise has logs.
struct FixedWeightType: View {
    let label: String
    let type: WeightType

    var body: some View {
        Text(type.name)
            .foregroundStyle(.secondaryText)
            .frame(minHeight: 44)
            .accessibilityLabel("\(label), \(type.name), fixed")
    }
}

struct MainMusclePicker: View {
    let label: String
    /// Nothing until the person has chosen one, because the app doesn't guess it for an exercise it doesn't know.
    @Binding var selection: MainMuscle?

    var body: some View {
        ChoiceMenu(
            label: label, current: selection?.name ?? "Choose Muscle", selection: $selection,
            choices: MainMuscle.allCases.map { ($0, $0.name) })
    }
}
