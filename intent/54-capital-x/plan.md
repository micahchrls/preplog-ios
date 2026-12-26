# Plan: keep the capital X in exercise names

Issue: [micahchrls/preplog-ios#54](https://github.com/micahchrls/preplog-ios/issues/54)

Spec: R89 in `intent/workout-logging/spec.md`.

## Acceptance criteria

- "TRX row 3x10" is read as "TRX row", and "X-band walk 3x12" as "X-band walk".
- "3X5", "3 X 8" and "3×5" are still read as sets and reps.
- "[X]" and "[x]" checkboxes are still removed.

## Changes

1. `PrepLogTests/RoutineReaderNameTests.swift` (new): the criteria, failing first.
2. `PrepLog/RoutineReader/RoutineReader.swift`: "X" becomes "x" only between numbers, and the checkbox pattern takes a capital X, which until now was lowered before it got there.

## Risk

Low. An exercise already saved as "TRx row" keeps that spelling, because later pastes reuse the saved exercise. The saved log isn't changed.
