---
status: accepted
---

# Log by voice in two steps, not one sentence

Version 1 logs by voice in two steps through an App Shortcut: "Log a set in PrepLog", then "What did you do?". Apple's Siri AI Developer Preview (iOS 27.3 or later) would allow one sentence, and without the app's name while the card is active, but App Store and external TestFlight builds ignore it. We chose the route that can ship.

Since 2026-12-26 version 1 is card first and voice is built last. This ADR still holds for how voice works. The gym test (`intent/workout-logging/gym-test.md`) decides whether voice stays, changes or goes; if it changes or goes, update this ADR.

## Considered options

- **One sentence only:** better to use, but voice logging would not work in an App Store release until Apple opens the preview up.
- **Both in one build:** not possible. Adding any tool intent makes the app's App Shortcuts unavailable to Siri wherever the preview is active.

## Consequences

- One-sentence logging lives in a separate test build until it can ship.
- The four-week trial before release runs on the two-step build, so it tests what App Store users get.

Sources, read on 2026-12-25: [Siri AI Developer Preview](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview), [Bringing custom actions and content to Siri](https://developer.apple.com/documentation/appintents/bringing-custom-actions-and-content-to-siri).
