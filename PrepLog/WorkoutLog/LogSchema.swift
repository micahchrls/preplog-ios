import Foundation
import SwiftData

// The saved log. Read ADR 0003 and 0005 before changing anything here.
//
// People have logs in version 1, so never edit it: add LogSchemaV2 and a migration stage, and move the typealiases.
// FirstVersionTests fails if version 1 changes, or if a file from it no longer opens.
// Every record is inserted and linked to its parent explicitly, never by filling the parent's list.

typealias Exercise = LogSchemaV1.Exercise
typealias RoutineVersion = LogSchemaV1.RoutineVersion
typealias PlannedDay = LogSchemaV1.PlannedDay
typealias PlannedExercise = LogSchemaV1.PlannedExercise
typealias Plan = LogSchemaV1.Plan
typealias Workout = LogSchemaV1.Workout
typealias Log = LogSchemaV1.Log
typealias LoggedSet = LogSchemaV1.LoggedSet

nonisolated enum LogMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [LogSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

nonisolated enum LogSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            Exercise.self, RoutineVersion.self, PlannedDay.self, PlannedExercise.self, Plan.self, Workout.self,
            Log.self, LoggedSet.self,
        ]
    }

    /// Never deleted. Names are unique ignoring capitals, which `WorkoutLog` checks, not the database.
    @Model final class Exercise {
        var name: String
        var weightTypeRaw: String
        var mainMuscleRaw: String
        @Relationship(inverse: \PlannedExercise.exercise) var plannedAs: [PlannedExercise] = []
        @Relationship(inverse: \Log.exercise) var logs: [Log] = []
        @Relationship(inverse: \Log.insteadOf) var replacedIn: [Log] = []

        init(name: String, weightType: WeightType, mainMuscle: MainMuscle) {
            self.name = name
            weightTypeRaw = weightType.rawValue
            mainMuscleRaw = mainMuscle.rawValue
        }
    }

    /// One pasted routine. A day uses the newest version that starts on or before it.
    @Model final class RoutineVersion {
        var startsOn: Int
        @Relationship(deleteRule: .cascade, inverse: \PlannedDay.version) var days: [PlannedDay] = []

        init(startsOn: Day) {
            self.startsOn = startsOn.number
        }
    }

    @Model final class PlannedDay {
        /// 1 is Monday, 7 is Sunday.
        var weekday: Int
        var title: String
        var version: RoutineVersion?
        @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.plannedDay) var exercises: [PlannedExercise] = []

        init(weekday: Weekday, title: String) {
            self.weekday = weekday.rawValue
            self.title = title
        }
    }

    /// Belongs to a planned day or to a plan, never to both.
    @Model final class PlannedExercise {
        var position: Int
        var sets: Int
        var repsFrom: Int
        /// The same as `repsFrom` for fixed reps.
        var repsTo: Int
        /// Hundredths of the unit. Both are nil when the routine gave no weight.
        var startingWeight: Int?
        var startingUnitRaw: String?
        var exercise: Exercise?
        var plannedDay: PlannedDay?
        var plan: Plan?

        init(position: Int, sets: Int, repsFrom: Int, repsTo: Int, startingWeight: Weight?) {
            self.position = position
            self.sets = sets
            self.repsFrom = repsFrom
            self.repsTo = repsTo
            self.startingWeight = startingWeight?.hundredths
            startingUnitRaw = startingWeight?.unit.rawValue
        }
    }

    /// One day's own copy of what was planned, so a new routine never changes a day that has begun (R11).
    @Model final class Plan {
        var day: Int
        var title: String
        var movedOrMerged = false
        /// Only on the day the plan left.
        var movedTo: Int?
        @Relationship(inverse: \Workout.plan) var workout: Workout?
        @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.plan) var exercises: [PlannedExercise] = []

        init(day: Day, title: String) {
            self.day = day.number
            self.title = title
        }
    }

    /// One per day. Without a plan, it was a rest day or there was no routine.
    @Model final class Workout {
        var day: Int
        /// Nil for a day that was logged afterwards.
        var startsAt: Date?
        var cardHidden = false
        var plan: Plan?
        @Relationship(deleteRule: .cascade, inverse: \Log.workout) var logs: [Log] = []

        init(day: Day, startsAt: Date?) {
            self.day = day.number
            self.startsAt = startsAt
        }
    }

    /// One save: a single set, or an exercise with all its sets.
    @Model final class Log {
        var order: Int
        var savedAt: Date
        var workout: Workout?
        var exercise: Exercise?
        /// The planned exercise this one replaced.
        var insteadOf: Exercise?
        @Relationship(deleteRule: .cascade, inverse: \LoggedSet.log) var sets: [LoggedSet] = []

        init(order: Int, savedAt: Date) {
            self.order = order
            self.savedAt = savedAt
        }
    }

    @Model final class LoggedSet {
        var position: Int
        var reps: Int
        /// Hundredths of the unit it was entered in. Assistance is negative; 0 is an empty bar or bodyweight alone.
        var weight: Int
        var unitRaw: String
        var warmUp: Bool
        var log: Log?

        init(position: Int, reps: Int, weight: Weight, warmUp: Bool) {
            self.position = position
            self.reps = reps
            self.weight = weight.hundredths
            unitRaw = weight.unit.rawValue
            self.warmUp = warmUp
        }
    }
}
