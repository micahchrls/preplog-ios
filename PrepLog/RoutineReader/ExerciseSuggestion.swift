/// A first guess from a word list. The lifter checks it before anything is saved (R69, R91).
enum ExerciseSuggestion {
    static func suggest(_ name: String) -> (weightType: WeightType, mainMuscle: MainMuscle?) {
        let name = name.lowercased()
        let type: WeightType =
            if name.contains(dumbbellWords) {
                .dumbbell
            } else if name.contains(bodyweightWords) {
                .bodyweight
            } else {
                .barbellOrMachine
            }
        return (type, muscles.first { name.contains($0.words) }?.muscle)
    }

    // The patterns are built once: Check Routine asks for suggestions on every redraw, and building one is slow.
    private static let dumbbellWords = /dumbbell|\bdb\b|lateral raise|hammer/
    private static let bodyweightWords = /pull-?ups?\b|chin-?ups?\b|push-?ups?\b|sit-?ups?\b|\bdips?\b|plank|hanging/

    /// The first match counts, so the more exact names come first: a leg curl isn't a curl.
    private static let muscles: [(words: Regex<Substring>, muscle: MainMuscle)] = [
        (/crunch|plank|sit-?up|leg raise|\babs?\b/, .abs),
        (/calf|calves/, .calves),
        (/hip thrust|glute/, .glutes),
        (/romanian|leg curl|hamstring/, .hamstrings),
        (/squat|\bleg|lunge/, .quads),
        (/bench|chest|\bfly\b|flyes|incline|push-?up/, .chest),
        (/\brows?\b|pull-?up|chin-?up|pull-?down|deadlift|\bback\b/, .back),
        (/tricep|\bdips?\b|push-?down|skull/, .triceps),
        (/shoulder|lateral|overhead|delt|raise/, .shoulders),
        (/curl|bicep/, .biceps),
    ]
}
