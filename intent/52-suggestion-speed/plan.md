# Plan: speed up Check Routine and test that Next keeps corrections

Issue: [micahchrls/preplog-ios#52](https://github.com/micahchrls/preplog-ios/issues/52)

Spec: R69 and R91 in `intent/workout-logging/spec.md`.

## Acceptance criteria

- Going back from Check Routine and tapping Next keeps corrections. Changing the text first reads it again. A UI test covers both.
- The search patterns behind the suggestions are built once. Every suggested weight type and muscle is as before.
- No change to behaviour, screen text, layout or VoiceOver labels.

## Changes, one commit each

1. `PrepLogUITests/PasteRoutineUITests.swift` (new): the test for the first criterion. It passes before any app code changes, and fails if `PasteRoutineView.read()` always reads again, or never does.
2. `PrepLog/RoutineReader/ExerciseSuggestion.swift`: the muscle list and the two weight-type patterns become `static let`.

## Why

`suggest` built all 12 patterns on every call, and Check Routine calls it on each redraw for every exercise not saved before. With 19 exercises, one Save-button check took 28.5 ms, and 0.8 ms with the patterns built once. Measured on a Mac in an optimised build outside the app, not on an iPhone.

## Tests

`ExerciseSuggestionTests` (23 names) protects the results. Nothing guards the speed: a timing test would be unreliable on CI.

## Risk

A `Regex` isn't `Sendable`, so keeping one in a `static let` relies on this type running on the main actor, which is the project's default.
