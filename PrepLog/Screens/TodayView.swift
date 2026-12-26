import Combine
import SwiftUI

struct TodayView: View {
    let log: WorkoutLog
    let mainUnit: WeightUnit
    let paste: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var today: Day
    @State private var opened: OpenedExercise?

    /// The day too, because today can change while the form is open.
    private struct OpenedExercise: Identifiable {
        let day: Day
        let exercise: DayExercise
        var id: String { exercise.planned.name }
    }

    init(log: WorkoutLog, mainUnit: WeightUnit, paste: @escaping () -> Void) {
        self.log = log
        self.mainUnit = mainUnit
        self.paste = paste
        _today = State(initialValue: log.today)
    }

    var body: some View {
        NavigationStack {
            content
        }
        // Not on the list, which goes away when midnight makes today a rest day.
        .sheet(item: $opened) {
            LogFormView(log: log, day: $0.day, exercise: $0.exercise, mainUnit: mainUnit)
        }
        // The app can stay open past midnight.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            today = log.today
        }
        .onChange(of: scenePhase) { today = log.today }
    }

    @ViewBuilder private var content: some View {
        if let training = log.trainingDay(on: today) {
            List {
                ScreenTitle(training.title, detail: today.title, progress: training.progressText)
                Section {
                    ForEach(training.exercises, id: \.planned.name) { exercise in
                        ExerciseRow(exercise: exercise) {
                            opened = OpenedExercise(day: training.day, exercise: exercise)
                        }
                    }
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
    let progress: String?

    init(_ title: String, detail: String, progress: String? = nil) {
        self.title = title
        self.detail = detail
        self.progress = progress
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
                if let progress {
                    Text(progress)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.primary)
                        .padding(.top, 8)
                }
            }
            .textCase(nil)
            // Where iOS puts its own large titles.
            .listRowInsets(EdgeInsets(top: 12, leading: 4, bottom: 0, trailing: 4))
        }
    }
}

extension TrainingDay {
    /// Nil until the workout has started (R48).
    fileprivate var progressText: String? {
        guard hasLogs else { return nil }
        return "\(setsDone) of \(counted(setsPlanned, "set"))" + (isDone ? ", plan done" : "")
    }
}

private struct ExerciseRow: View {
    let exercise: DayExercise
    let open: () -> Void

    private var planned: RoutineExercise { exercise.planned }

    var body: some View {
        Button(action: open) {
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(planned.name)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.primary)
                    detail.font(.subheadline)
                }
            } trailing: {
                HStack(spacing: 8) {
                    BrickMarks(done: exercise.done, total: planned.sets)
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                        .foregroundStyle(.secondaryText)
                }
            }
            .multilineTextAlignment(.leading)
            .contentShape(.rect)
        }
        .accessibilityLabel(spoken)
    }

    @ViewBuilder private var detail: some View {
        if exercise.saved.isEmpty {
            Text(planned.planText).foregroundStyle(.secondaryText)
        } else {
            Text(setsText(exercise.saved, as: planned.weightType)).foregroundStyle(.secondaryText)
            if exercise.isDone {
                // Not a Label, which a list gives a wide gap and a shorter line under the row.
                HStack(spacing: 4) {
                    Image(systemName: "checkmark").imageScale(.small).accessibilityHidden(true)
                    Text("Done")
                }
                .fontWeight(.medium)
            } else {
                Text("\(exercise.done) of \(planned.sets) sets logged").foregroundStyle(.secondaryText)
            }
        }
    }

    private var spoken: String {
        let sets =
            exercise.saved.isEmpty
            ? planned.spokenPlan : spokenSetsText(exercise.saved, as: planned.weightType)
        let marks = BrickMarks.label(done: exercise.done, total: planned.sets)
        return "\(planned.name), \(exercise.isDone ? "done, " : "")\(sets), \(marks)"
    }
}
