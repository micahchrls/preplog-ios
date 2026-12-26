# Plan: don't drop a second training day

Issue: [micahchrls/preplog-ios#53](https://github.com/micahchrls/preplog-ios/issues/53)

Spec: R89 and R91 in `intent/workout-logging/spec.md`.

## Acceptance criteria

- A heading that names two days with full stops ("Mon. & Thu.: Upper") or with "to", "through" or "thru" ("Monday to Friday") is listed as unread: "Only Monday was read. Give each day its own lines."
- A full stop after a day name isn't part of the title: "Mon. Legs" is titled "Legs", "Mon." is titled "Monday", and "Tue. rest" is a rest day.
- A title that only starts with "to" ("Monday to failure") is still a title.

## Changes

1. `PrepLogTests/RoutineReaderDayHeadingTests.swift` (new): the criteria, failing first.
2. `PrepLog/RoutineReader/RoutineReader.swift`: the day pattern takes an optional full stop, and "to", "through" and "thru" join two days like "and".

No new text on screen: the warning is the one the app already has.

## Risk

Low. Only heading lines are affected, and `RoutineReaderTests` covers the other ways to write a day. A range such as "Monday to Friday" is still not expanded into five days: the lifter writes each day.
