---
paths:
  - "**/*.swift"
---

# iOS design rules

What Apple's Human Interface Guidelines (HIG) ask of this app, in our own words. Checked on 2026-12-25. Before designing a new screen, card, notification or Siri reply, open the linked page: add `.md` to its address to read it as text. If a rule here and the live page disagree, follow the page and update this file. If the page and `intent/` disagree, stop and ask.

Don't paste Apple's text into this repo: it is copyrighted and the repo is public.

## Every screen

- Use standard SwiftUI components, system colors, system text styles and SF Symbols before anything custom. [Design principles](https://developer.apple.com/design/human-interface-guidelines/design-principles)
- Text follows Dynamic Type and still works at 200% or more. Default 17 pt, never below 11 pt. [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- Tap areas are at least 44x44 pt. [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons)
- Contrast is at least 4.5:1 for text up to 17 pt, in light and dark mode. No in-app appearance setting. [Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)
- Color is never the only sign of anything: add text, a shape or a symbol. [Color](https://developer.apple.com/design/human-interface-guidelines/color)
- Controls and images that carry meaning have a VoiceOver label. Decorative images are hidden from it. [VoiceOver](https://developer.apple.com/design/human-interface-guidelines/voiceover)
- Lay out with size classes and safe areas, never fixed widths, so it also works on iPhone Duo. [Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- Liquid Glass is for controls and navigation, not content. [Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- An empty screen says what to do next. An error sits next to the problem and says how to fix it. [Writing](https://developer.apple.com/design/human-interface-guidelines/writing)

## Lock Screen card

- One button at most. Tapping anywhere else opens the app at that exercise. [Live Activities](https://developer.apple.com/design/human-interface-guidelines/live-activities)
- Text is large and medium weight or heavier, readable mid-workout. Check it dimmed on an Always-On display. [Workouts](https://developer.apple.com/design/human-interface-guidelines/workouts)
- Design all four forms: compact, minimal, expanded and Lock Screen.
- Update it only when something changed. Alert only when it can't wait.
- When the plan is done, end the card at once with a short summary, dismissed after 15 to 30 minutes. After the 2-hour limit iOS may not run the app in time, so end the card the next time it does.

## Siri

- The spoken reply stands on its own, because people wear AirPods: exercise, sets, reps, weight and unit. [App Shortcuts](https://developer.apple.com/design/human-interface-guidelines/app-shortcuts)
- Keep replies short, leave out the app's name, and ask specific questions ("What weight?"). Say what went wrong, not just that it failed. [Siri](https://developer.apple.com/design/human-interface-guidelines/siri)
- Phrases are short and easy to remember, with natural variants. Shortcut labels are at most three words and start with a verb ("Log Sets"). [Action button](https://developer.apple.com/design/human-interface-guidelines/action-button)
- Undo says what it removed. [Undo and redo](https://developer.apple.com/design/human-interface-guidelines/undo-and-redo)

## Notifications and permissions

- The nudge states a fact and never tells people to do something in the app. Send it once, with no private details. [Notifications](https://developer.apple.com/design/human-interface-guidelines/notifications)
- Ask for a permission when the feature that needs it is first used, not at launch. [Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy)
- People can turn the nudge off inside the app. [Managing notifications](https://developer.apple.com/design/human-interface-guidelines/managing-notifications)

## Entering and showing data

- Take what the system already knows, such as kilos or pounds, before asking. Offer choices before typing. Check values as they are entered. [Entering data](https://developer.apple.com/design/human-interface-guidelines/entering-data)
- Say where on-device AI reads a sentence or a routine, make its result easy to correct, and keep a way without AI. [Generative AI](https://developer.apple.com/design/human-interface-guidelines/generative-ai)
- Charts and the workout grid have a one-line summary in words and a VoiceOver label per value. [Charts](https://developer.apple.com/design/human-interface-guidelines/charts)
- Never use Apple's Activity rings, or anything that looks like them, for our own progress. [Activity rings](https://developer.apple.com/design/human-interface-guidelines/activity-rings)
