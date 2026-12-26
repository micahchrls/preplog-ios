---
status: accepted
---

# Copy MuscleMap's shapes in, instead of adding the package

The muscle figure uses the male front and back shapes from [MuscleMap](https://github.com/melihcolpan/MuscleMap), copied unchanged from version 1.9.0 (commit `3aa662b`) with the small code that turns them into drawable paths. The rest of the figure is our own. We need two drawings that fill from the bottom as sets are logged. The package adds heatmaps, gestures, a female body and ten translations, and keeps the shapes themselves private.

## Considered options

- **MuscleMap as a package:** less code here, and fixes arrive by updating. But it would be the app's only outside dependency, it has one main author and is under a year old, and an update could change the approved drawing. Its fills are evenly spread gradients, with no direct way to fill a muscle partly.

## Consequences

- The app shows two MIT notices under Licenses: MuscleMap's, and react-native-body-highlighter's, where the shapes first appeared. MuscleMap's own README doesn't name the second, so taking its license file alone isn't enough.
- The copied files keep their headers and sit in one folder that notes the version. They aren't edited, so a newer version can replace them.
- Fixes to the shapes have to be copied by hand.

Source, read on 2026-12-26: MuscleMap's repository at version 1.9.0.
