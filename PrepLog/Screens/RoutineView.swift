import SwiftUI

struct RoutineView: View {
    let log: WorkoutLog
    let paste: () -> Void

    var body: some View {
        NavigationStack {
            if let routine = log.routine {
                List {
                    ScreenTitle("Routine", detail: detail(of: routine))
                    ForEach(Weekday.allCases, id: \.self) { weekday in
                        if let day = routine.days.first(where: { $0.weekday == weekday }) {
                            Section {
                                ForEach(day.exercises, id: \.name) { RoutineRow(exercise: $0) }
                            } header: {
                                DayHeader("\(weekday.name): \(day.title)")
                            }
                        } else {
                            Section {
                            } header: {
                                DayHeader("\(weekday.name): rest")
                            }
                        }
                    }
                }
                .toolbar { Button("Paste New", action: paste) }
            } else {
                MessageView(
                    symbol: "list.bullet", title: "No routine yet",
                    text: "Paste it from Notes or a message, the way you already write it."
                ) {
                    MainButton("Paste Routine", action: paste)
                }
                .navigationTitle("Routine")
            }
        }
    }

    /// Pasted after today's first log, it starts tomorrow (R93). A date, because "tomorrow" would be wrong a day later.
    private func detail(of routine: Routine) -> String {
        let repeats = "Repeats every week."
        return routine.startsOn > log.today ? "Starts \(routine.startsOn.title). \(repeats)" : repeats
    }
}

struct DayHeader: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.callout.weight(.semibold))
            .foregroundStyle(.secondaryText)
            .textCase(nil)
    }
}

private struct RoutineRow: View {
    let exercise: RoutineExercise

    var body: some View {
        SideBySide {
            name
        } trailing: {
            plan
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(exercise.name), \(kind), \(exercise.spokenSetsAndReps)")
    }

    private var kind: String { "\(exercise.weightType.name), \(exercise.mainMuscle.name.lowercased())" }

    private var name: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(exercise.name).fontWeight(.semibold)
            Text(kind)
                .font(.subheadline)
                .foregroundStyle(.secondaryText)
        }
    }

    private var plan: some View {
        Text(exercise.setsAndReps)
            .foregroundStyle(.secondaryText)
    }
}
