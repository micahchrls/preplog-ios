import SwiftUI

enum SaveFailure {
    case notSaved
    /// It was written, but reading it back failed. Saying that nothing was saved would be wrong.
    case cannotReadBack
    /// After that, nothing more is saved until the app is opened again.
    case needsReopening

    init(_ error: any Error) {
        self =
            switch error {
            case LogError.unreadable: .cannotReadBack
            case LogError.needsReopening: .needsReopening
            default: .notSaved
            }
    }

    /// `thing` is what was being saved, such as "Routine".
    func title(for thing: String) -> String {
        switch self {
        case .notSaved, .needsReopening: "Couldn’t Save Your \(thing)"
        case .cannotReadBack: "Couldn’t Show Your \(thing)"
        }
    }

    var message: String {
        switch self {
        case .notSaved: "Nothing was saved. Everything you entered is still here."
        case .needsReopening: "Nothing was saved this time. Close PrepLog and open it again."
        case .cannotReadBack: "It was saved, but PrepLog couldn’t read it back. Close PrepLog and open it again."
        }
    }
}

extension View {
    func alert(for failure: Binding<SaveFailure?>, saving thing: String) -> some View {
        alert(
            failure.wrappedValue?.title(for: thing) ?? "",
            isPresented: Binding(get: { failure.wrappedValue != nil }, set: { if !$0 { failure.wrappedValue = nil } }),
            presenting: failure.wrappedValue
        ) { _ in
            Button("OK") {}
        } message: {
            Text($0.message)
        }
    }
}
