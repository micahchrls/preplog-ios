# Plan: don't crash on a very large rep range

Issue: [micahchrls/preplog-ios#55](https://github.com/micahchrls/preplog-ios/issues/55)

Spec: R89 in `intent/workout-logging/spec.md`.

## Acceptance criteria

- Reading "Squat 3x5000000000000000000 - 6000000000000000000" doesn't crash.
- "3x8 - 12" is still a range, and "3x10 - 60" is still listed as unread.

## Changes

1. `PrepLogTests/RoutineReaderRangeTests.swift` (new): the line above, failing first. It fails by crashing the test process.
2. `PrepLog/RoutineReader/RoutineReader.swift`: compare `repsTo - repsFrom > repsFrom` instead of `repsTo > 2 * repsFrom`. It means the same and can't overflow, because `repsTo >= repsFrom > 0` is checked just before.

## Risk

Low. The absurd line is now accepted as written and shows on Check Routine, where tapping it opens the correction form. The form takes numbers below 1000, so both rep fields have to be retyped there, as for a plain "3x5000" today. No limit on reps and no new text: the spec sets none.
