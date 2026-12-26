//
//  PrepLogApp.swift
//  PrepLog
//
//  Created by Micah Mustaham on 12/25/26.
//

import OSLog
import SwiftUI

@main
struct PrepLogApp: App {
    /// Nil if the saved log can't be opened. The app then says so, and never starts an empty log in its place.
    private let log: WorkoutLog?
    private let settings = AppSettings(defaults: .standard, locale: .current)

    /// The log opens with the app and not with a screen, because a tap on the card will start the app without one.
    init() {
        let options = LaunchOptions.current
        do {
            let log = try WorkoutLog(
                container: LogStore.open(at: options.store), clock: options.clock, save: options.save)
            try options.prepare(log)
            self.log = log
        } catch {
            Logger().error("Couldn't open the saved log: \(error)")
            log = nil
        }
    }

    var body: some Scene {
        WindowGroup {
            if let log {
                RootView(log: log, settings: settings)
            } else {
                CannotOpenLogView()
            }
        }
    }
}
