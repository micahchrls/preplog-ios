import SwiftUI

enum SaveFailure {
    case notSaved
    /// It was written, but reading it back failed. Saying that nothing was saved would be wrong.
    case cannotReadBack

    init(_ error: any Error) {
        if case LogError.unreadable = error { self = .cannotReadBack } else { self = .notSaved }
    }

    /// `thing` is what was being saved, such as "Routine".
    func title(for thing: String) -> String {
        switch self {
        case .notSaved: "Couldn’t Save Your \(thing)"
        case .cannotReadBack: "Couldn’t Show Your \(thing)"
        }
    }

    var message: String {
        switch self {
        case .notSaved: "Nothing was saved. Everything you entered is still here."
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
