---
status: accepted
---

# Guard the log against silent changes by SwiftData

SwiftData has a few habits that can change or lose data without an error. We work around four of them, so that a mistake shows up as a failed save or a failed test instead of a wrong number in the log.

- **Weights are whole hundredths.** 82.5 kg is stored as 8250, with its unit. Developers report that a `Decimal` comes back slightly different after saving. More than two decimals is refused, never rounded.
- **No unique constraints.** In SwiftData a duplicate isn't an error: the new record overwrites the old one. A second workout on a day would replace the first. `WorkoutLog` looks for an existing exercise, version, plan or workout itself. That's safe because it is the only writer and runs on one thread.
- **A fresh context for every action, thrown away if saving fails.** Same result as the rollback in ADR 0003, but `rollback()` is reported to crash after deleting a record that has children, which pasting a new routine does.
- **Every record is inserted and linked to its parent explicitly.** On iOS 27.2, children that are only added to their parent's list are reportedly saved without a parent. A test reopens the file and checks every link.

Hard to undo: changing how weights are stored means migrating every logged set.

## Considered options

- **`Decimal`, as first planned:** reads more naturally, but we can't rely on it coming back unchanged.
- **`Double`:** the usual weights survive, but equal weights could compare as different after a calculation.
- **`@Attribute(.unique)`:** the database would guard the rule, but by overwriting instead of refusing.

## Consequences

- Code that reads the file directly has to divide weights by 100.
- Uniqueness is a rule in code, so each new action that creates such a record needs a test for it.
- Adding a constraint later needs a new schema version.

Sources. Read on 2026-12-26: [rollback()](https://developer.apple.com/documentation/swiftdata/modelcontext/rollback()), [Unique](https://developer.apple.com/documentation/swiftdata/unique(_:)). Search results only, not confirmed by us: [Decimal loses precision](https://developer.apple.com/forums/thread/838122), [prevent upserts](https://developer.apple.com/forums/thread/835763), [crash on rollback](https://developer.apple.com/forums/thread/820173), [missing parents on iOS 27.2](https://developer.apple.com/forums/thread/854184).
