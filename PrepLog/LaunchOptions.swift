import Foundation
import SwiftData

/// What the app starts with. Tests can change it through the environment, in debug builds only.
struct LaunchOptions {
    var store = LogStore.defaultURL
    var clock = AppClock.system
    var save: (ModelContext) throws -> Void = { try $0.save() }
    /// Saved at the start if there is no routine yet, so that a test needn't type one.
    var routine: String?

    static var current: LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
            let environment = ProcessInfo.processInfo.environment
            if let name = environment["PREPLOG_STORE"] {
                options.store = URL.temporaryDirectory.appending(path: "\(name)/log.store")
            }
            if let now = environment["PREPLOG_NOW"].flatMap({ try? Date($0, strategy: .iso8601) }) {
                options.clock.now = { now }
            }
            options.routine = environment["PREPLOG_ROUTINE"]
            if environment["PREPLOG_FAIL_SAVES"] != nil {
                options.save = { _ in throw CocoaError(.fileWriteOutOfSpace) }
            }
        #endif
        return options
    }

    func prepare(_ log: WorkoutLog) throws {
        guard let routine, log.routine == nil else { return }
        let draft = RoutineDraft(RoutineReader.read(routine, mainUnit: .kg), known: [:])
        if let days = draft.settled { try log.saveRoutine(days) }
    }
}
