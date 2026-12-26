import Testing

@testable import PrepLog

@MainActor struct ExerciseSuggestionTests {
    /// The mockup's exercises, with the weight type and muscle a lifter would expect.
    @Test(arguments: [
        ("Squat", WeightType.barbellOrMachine, MainMuscle.quads),
        ("Leg press", .barbellOrMachine, .quads),
        ("Romanian deadlift", .barbellOrMachine, .hamstrings),
        ("Calf raise", .barbellOrMachine, .calves),
        ("Dumbbell shoulder press", .dumbbell, .shoulders),
        ("Lateral raise", .dumbbell, .shoulders),
        ("Dumbbell curl", .dumbbell, .biceps),
        ("Triceps pushdown", .barbellOrMachine, .triceps),
        ("Pull-up", .bodyweight, .back),
        ("Bench press", .barbellOrMachine, .chest),
        ("Seated row", .barbellOrMachine, .back),
        ("Incline dumbbell press", .dumbbell, .chest),
        ("Lat pulldown", .barbellOrMachine, .back),
        ("Cable fly", .barbellOrMachine, .chest),
        ("Deadlift", .barbellOrMachine, .back),
        ("Leg curl", .barbellOrMachine, .hamstrings),
        ("Hip thrust", .barbellOrMachine, .glutes),
        ("Dip", .bodyweight, .triceps),
        ("Hanging leg raise", .bodyweight, .abs),
        ("Cable crunch", .barbellOrMachine, .abs),
    ])
    func suggestsTheUsualKind(name: String, type: WeightType, muscle: MainMuscle) {
        let suggestion = ExerciseSuggestion.suggest(name)
        #expect(suggestion.weightType == type)
        #expect(suggestion.mainMuscle == muscle)
    }

    /// "Cable" contains "ab", which isn't a reason to call it an abs exercise.
    @Test(arguments: ["Cable woodchop", "Farmer's walk", "Zorg"])
    func leavesTheMuscleOpenWhenItDoesNotKnow(name: String) {
        #expect(ExerciseSuggestion.suggest(name).mainMuscle == nil)
    }
}
