import SwiftUI

struct RootView: View {
    let log: WorkoutLog
    let settings: AppSettings

    private enum Screen { case today, routine }
    @State private var screen = Screen.today
    @State private var isPasting = false

    var body: some View {
        TabView(selection: $screen) {
            Tab("Today", systemImage: "figure.strengthtraining.traditional", value: Screen.today) {
                TodayView(log: log, mainUnit: settings.mainUnit) { isPasting = true }
            }
            Tab("Routine", systemImage: "list.bullet", value: Screen.routine) {
                RoutineView(log: log) { isPasting = true }
            }
        }
        .sheet(isPresented: $isPasting) {
            PasteRoutineView(log: log, mainUnit: settings.mainUnit) {
                isPasting = false
                screen = .routine
            }
        }
    }
}
