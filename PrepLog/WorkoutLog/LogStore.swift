import Foundation
import SwiftData

/// Opens the saved log. Only `WorkoutLog` reads and writes it.
enum LogStore {
    /// In the app's own folder, which the iPhone backup includes (R107).
    static var defaultURL: URL { URL.applicationSupportDirectory.appending(path: "PrepLog/log.store") }

    /// Throws if the file can't be opened. Never falls back to an empty log, and never replaces the file.
    static func open(at url: URL) throws -> ModelContainer {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: LogSchemaV1.self)
        // A fixed place means no App Group (ADR 0003), and `.none` means no iCloud sync.
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: LogMigrationPlan.self, configurations: configuration)
    }
}
