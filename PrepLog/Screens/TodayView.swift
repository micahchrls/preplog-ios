import Combine
import SwiftUI

struct TodayView: View {
    let log: WorkoutLog
    let paste: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var today: Day

    init(log: WorkoutLog, paste: @escaping () -> Void) {
        self.log = log
        self.paste = paste
        _today = State(initialValue: log.today)
    }

    var body: some View {
        NavigationStack {
            content
        }
        // The app can stay open past midnight.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            today = log.today
        }
        .onChange(of: scenePhase) { today = log.today }
    }

    @ViewBuilder private var content: some View {
        if let plan = log.plan(on: today) {
            List {
                ScreenTitle(plan.title, detail: today.title)
                Section {
                    ForEach(plan.exercises, id: \.name) { PlannedRow(exercise: $0) }
                }
            }
        } else if log.routine != nil {
            List {
                ScreenTitle("Rest day", detail: today.title)
                if let next = log.nextPlan(after: today) {
                    Section {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(next.plan.title).fontWeight(.semibold)
                            Text("\(next.day.weekday.name), \(counted(next.plan.exercises.count, "exercise"))")
                                .font(.subheadline)
                                .foregroundStyle(.secondaryText)
                        }
                        .accessibilityElement(children: .combine)
                    } header: {
                        DayHeader("Next")
                    }
                }
            }
        } else {
            MessageView(
                symbol: "doc.on.clipboard", title: "No routine yet",
                text: "Paste your weekly routine to see each day’s plan here."
            ) {
                MainButton("Paste Routine", action: paste)
            }
            .navigationTitle("Today")
        }
    }
}

/// A large title that wraps, because iOS cuts long ones off at large text sizes.
struct ScreenTitle: View {
    let title: String
    let detail: String

    init(_ title: String, detail: String) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        Section {
        } header: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondaryText)
            }
            .textCase(nil)
            // Where iOS puts its own large titles.
            .listRowInsets(EdgeInsets(top: 12, leading: 4, bottom: 0, trailing: 4))
        }
    }
}

private struct PlannedRow: View {
    let exercise: RoutineExercise

    var body: some View {
        SideBySide {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).fontWeight(.semibold)
                Text(exercise.planText)
                    .font(.subheadline)
                    .foregroundStyle(.secondaryText)
            }
        } trailing: {
            BrickMarks(done: 0, total: exercise.sets)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(exercise.name), \(exercise.spokenPlan), \(BrickMarks.label(done: 0, total: exercise.sets))")
    }
}
