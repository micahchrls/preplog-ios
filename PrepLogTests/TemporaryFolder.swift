import Foundation

/// A new folder for each test. It isn't removed afterwards: Swift can free an object right after its last use, which
/// would delete the file while a log still has it open. The simulator clears its temporary folder by itself.
struct TemporaryFolder {
    let url = FileManager.default.temporaryDirectory.appending(path: "PrepLogTests-\(UUID().uuidString)")
    var store: URL { url.appending(path: "log.store") }

    init() {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
}

extension Collection {
    /// The element, if there is exactly one.
    var only: Element? { count == 1 ? first : nil }
}
