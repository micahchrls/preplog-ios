---
status: accepted
---

# Store the log with SwiftData, opened only by the app

The log is stored with SwiftData in the app's own folder, and the card extension never opens it. The card gets its content through ActivityKit, and its button is a `LiveActivityIntent`, which iOS runs in the app's process. A shared folder (App Group) would let two processes write to the same log and bring no benefit in version 1.

Hard to undo: once people have logs, changing the store or moving the file means migrating data that must not be lost.

## Considered options

- **SwiftData in an App Group:** the usual advice for widgets. It is needed when an extension reads the data itself, and this card doesn't.
- **Core Data:** more control over migrations, but more code. SwiftData builds on it, so many of the same faults can appear in both.
- **SQLite through a package such as GRDB:** full control, but an outside dependency for the most important part of the app. Not researched further.
- **One JSON file:** simplest, but every save rewrites the whole log, and we'd have to build migrations ourselves.

## Consequences

- The app saves explicitly after every action, with autosave off. It confirms only after the save worked and rolls back if it didn't.
- The store is set to use no App Group. SwiftData's automatic setting would look in one if it were ever added.
- iCloud sync is set to none. SwiftData's automatic setting would start syncing if the iCloud entitlement were ever added, and Apple doesn't allow personal health information in iCloud.
- The log stays readable while the iPhone is locked, from the first unlock after a restart. Apple recommends stricter protection for personal data, but then a log couldn't be saved while the phone is locked.
- The first release already has a numbered schema version, so later changes have a starting point.
- Developers reported SwiftData apps failing after the iOS 26.1 update, some involving lists stored inside one field. We saw these reports only as search results. As a precaution, sets and planned exercises are their own records, never a list in a field, and each iOS update is tested with a filled log before release.
- A Home Screen widget that reads the log would need an App Group, and the file would have to move.

Sources, read on 2026-12-26: [LiveActivityIntent](https://developer.apple.com/documentation/appintents/liveactivityintent), [Adding interactivity to widgets and Live Activities](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities), [ModelConfiguration.GroupContainer](https://developer.apple.com/documentation/swiftdata/modelconfiguration/groupcontainer-swift.struct), [ModelConfiguration.CloudKitDatabase](https://developer.apple.com/documentation/swiftdata/modelconfiguration/cloudkitdatabase-swift.struct), [App Review Guidelines, 5.1.3](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research), [autosaveEnabled](https://developer.apple.com/documentation/swiftdata/modelcontext/autosaveenabled), [Encrypting your app's files](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files). Search results only: [forum thread 808020](https://developer.apple.com/forums/thread/808020), [forum thread 808530](https://developer.apple.com/forums/thread/808530).
