import Foundation

/// A folder of its own for each test, removed afterwards.
final class TemporaryFolder {
    let url = FileManager.default.temporaryDirectory.appending(path: "PrepLogTests-\(UUID().uuidString)")
    var store: URL { url.appending(path: "log.store") }

    init() {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}

extension Collection {
    /// The element, if there is exactly one.
    var only: Element? { count == 1 ? first : nil }
}
