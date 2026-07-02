import Foundation

/// Built-in exercise library (~160). Multi-muscle where it applies (primary
/// first). Muscle strings must come from `MuscleGroup.all`. Custom exercises
/// are merged in on top of this at runtime.
enum ExerciseLibrary {
    static let builtIn: [Exercise] = chest + back + shoulders + arms + legs + core + cardio

    // MARK: Chest
    private static let chest: [Exercise] = [
        Exercise(name: "Barbell Bench Press", type: .weightReps, muscles: ["Chest", "Triceps", "Shoulders"]),
        Exercise(name: "Incline Barbell Bench Press", type: .weightReps, muscles: ["Chest", "Shoulders", "Triceps"]),
        Exercise(name: "Decline Barbell Bench Press", type: .weightReps, muscles: ["Chest", "Triceps"]),
        Exercise(name: "Dumbbell Bench Press", type: .weightReps, muscles: ["Chest", "Triceps", "Shoulders"]),
        Exercise(name: "Incline Dumbbell Bench Press", type: .weightReps, muscles: ["Chest", "Shoulders", "Triceps"]),
        Exercise(name: "Dumbbell Fly", type: .weightReps, muscles: ["Chest"]),
        Exercise(name: "Incline Dumbbell Fly", type: .weightReps, muscles: ["Chest", "Shoulders"]),
        Exercise(name: "Cable Fly", type: .weightReps, muscles: ["Chest"]),
        Exercise(name: "Cable Crossover", type: .weightReps, muscles: ["Chest"]),
        Exercise(name: "Pec Deck Machine", type: .weightReps, muscles: ["Chest"]),
        Exercise(name: "Chest Press Machine", type: .weightReps, muscles: ["Chest", "Triceps"]),
        Exercise(name: "Push-up", type: .bodyweight, muscles: ["Chest", "Triceps", "Shoulders"]),
        Exercise(name: "Incline Push-up", type: .bodyweight, muscles: ["Chest", "Shoulders"]),
        Exercise(name: "Decline Push-up", type: .bodyweight, muscles: ["Chest", "Shoulders"]),
        Exercise(name: "Chest Dip", type: .bodyweight, muscles: ["Chest", "Triceps"]),
        Exercise(name: "Svend Press", type: .weightReps, muscles: ["Chest"]),
    ]

    // MARK: Back
    private static let back: [Exercise] = [
        Exercise(name: "Deadlift", type: .weightReps, muscles: ["Lower Back", "Hamstrings", "Glutes", "Upper Back"]),
        Exercise(name: "Romanian Deadlift", type: .weightReps, muscles: ["Hamstrings", "Glutes", "Lower Back"]),
        Exercise(name: "Barbell Row", type: .weightReps, muscles: ["Upper Back", "Lats", "Biceps"]),
        Exercise(name: "Pendlay Row", type: .weightReps, muscles: ["Upper Back", "Lats", "Biceps"]),
        Exercise(name: "Dumbbell Row", type: .weightReps, muscles: ["Lats", "Upper Back", "Biceps"]),
        Exercise(name: "Seated Cable Row", type: .weightReps, muscles: ["Upper Back", "Lats", "Biceps"]),
        Exercise(name: "T-Bar Row", type: .weightReps, muscles: ["Upper Back", "Lats", "Biceps"]),
        Exercise(name: "Chest-Supported Row", type: .weightReps, muscles: ["Upper Back", "Lats"]),
        Exercise(name: "Lat Pulldown", type: .weightReps, muscles: ["Lats", "Biceps"]),
        Exercise(name: "Close-Grip Lat Pulldown", type: .weightReps, muscles: ["Lats", "Biceps"]),
        Exercise(name: "Straight-Arm Pulldown", type: .weightReps, muscles: ["Lats"]),
        Exercise(name: "Pull-up", type: .bodyweight, muscles: ["Lats", "Upper Back", "Biceps"]),
        Exercise(name: "Chin-up", type: .bodyweight, muscles: ["Lats", "Biceps"]),
        Exercise(name: "Inverted Row", type: .bodyweight, muscles: ["Upper Back", "Lats", "Biceps"]),
        Exercise(name: "Face Pull", type: .weightReps, muscles: ["Upper Back", "Shoulders"]),
        Exercise(name: "Back Extension", type: .bodyweight, muscles: ["Lower Back", "Glutes", "Hamstrings"]),
        Exercise(name: "Rack Pull", type: .weightReps, muscles: ["Lower Back", "Upper Back", "Glutes"]),
        Exercise(name: "Shrug", type: .weightReps, muscles: ["Upper Back"]),
    ]

    // MARK: Shoulders
    private static let shoulders: [Exercise] = [
        Exercise(name: "Overhead Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Seated Dumbbell Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Arnold Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Push Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Machine Shoulder Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Lateral Raise", type: .weightReps, muscles: ["Shoulders"]),
        Exercise(name: "Cable Lateral Raise", type: .weightReps, muscles: ["Shoulders"]),
        Exercise(name: "Front Raise", type: .weightReps, muscles: ["Shoulders"]),
        Exercise(name: "Rear Delt Fly", type: .weightReps, muscles: ["Shoulders", "Upper Back"]),
        Exercise(name: "Reverse Pec Deck", type: .weightReps, muscles: ["Shoulders", "Upper Back"]),
        Exercise(name: "Upright Row", type: .weightReps, muscles: ["Shoulders", "Upper Back"]),
        Exercise(name: "Landmine Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
        Exercise(name: "Pike Push-up", type: .bodyweight, muscles: ["Shoulders", "Triceps"]),
    ]

    // MARK: Arms
    private static let arms: [Exercise] = [
        Exercise(name: "Barbell Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "EZ-Bar Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Dumbbell Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Hammer Curl", type: .weightReps, muscles: ["Biceps", "Forearms"]),
        Exercise(name: "Incline Dumbbell Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Preacher Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Concentration Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Cable Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Spider Curl", type: .weightReps, muscles: ["Biceps"]),
        Exercise(name: "Close-Grip Bench Press", type: .weightReps, muscles: ["Triceps", "Chest"]),
        Exercise(name: "Triceps Pushdown", type: .weightReps, muscles: ["Triceps"]),
        Exercise(name: "Rope Pushdown", type: .weightReps, muscles: ["Triceps"]),
        Exercise(name: "Overhead Triceps Extension", type: .weightReps, muscles: ["Triceps"]),
        Exercise(name: "Skull Crusher", type: .weightReps, muscles: ["Triceps"]),
        Exercise(name: "Dumbbell Kickback", type: .weightReps, muscles: ["Triceps"]),
        Exercise(name: "Triceps Dip", type: .bodyweight, muscles: ["Triceps", "Chest"]),
        Exercise(name: "Bench Dip", type: .bodyweight, muscles: ["Triceps"]),
        Exercise(name: "Wrist Curl", type: .weightReps, muscles: ["Forearms"]),
        Exercise(name: "Reverse Wrist Curl", type: .weightReps, muscles: ["Forearms"]),
        Exercise(name: "Reverse Curl", type: .weightReps, muscles: ["Forearms", "Biceps"]),
        Exercise(name: "Farmer's Carry", type: .time, muscles: ["Forearms", "Glutes"]),
    ]

    // MARK: Legs
    private static let legs: [Exercise] = [
        Exercise(name: "Back Squat", type: .weightReps, muscles: ["Quads", "Glutes", "Hamstrings"]),
        Exercise(name: "Front Squat", type: .weightReps, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Hack Squat", type: .weightReps, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Leg Press", type: .weightReps, muscles: ["Quads", "Glutes", "Hamstrings"]),
        Exercise(name: "Bulgarian Split Squat", type: .weightReps, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Walking Lunge", type: .weightReps, muscles: ["Quads", "Glutes", "Hamstrings"]),
        Exercise(name: "Goblet Squat", type: .weightReps, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Leg Extension", type: .weightReps, muscles: ["Quads"]),
        Exercise(name: "Leg Curl", type: .weightReps, muscles: ["Hamstrings"]),
        Exercise(name: "Seated Leg Curl", type: .weightReps, muscles: ["Hamstrings"]),
        Exercise(name: "Stiff-Leg Deadlift", type: .weightReps, muscles: ["Hamstrings", "Glutes", "Lower Back"]),
        Exercise(name: "Hip Thrust", type: .weightReps, muscles: ["Glutes", "Hamstrings"]),
        Exercise(name: "Glute Bridge", type: .weightReps, muscles: ["Glutes", "Hamstrings"]),
        Exercise(name: "Cable Kickback", type: .weightReps, muscles: ["Glutes"]),
        Exercise(name: "Standing Calf Raise", type: .weightReps, muscles: ["Calves"]),
        Exercise(name: "Seated Calf Raise", type: .weightReps, muscles: ["Calves"]),
        Exercise(name: "Leg Press Calf Raise", type: .weightReps, muscles: ["Calves"]),
        Exercise(name: "Step-up", type: .weightReps, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Pistol Squat", type: .bodyweight, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Bodyweight Squat", type: .bodyweight, muscles: ["Quads", "Glutes"]),
        Exercise(name: "Nordic Curl", type: .bodyweight, muscles: ["Hamstrings"]),
    ]

    // MARK: Core
    private static let core: [Exercise] = [
        Exercise(name: "Plank", type: .time, muscles: ["Abs"]),
        Exercise(name: "Side Plank", type: .time, muscles: ["Abs"]),
        Exercise(name: "Hanging Leg Raise", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Lying Leg Raise", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Crunch", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Cable Crunch", type: .weightReps, muscles: ["Abs"]),
        Exercise(name: "Sit-up", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Russian Twist", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Bicycle Crunch", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Mountain Climber", type: .time, muscles: ["Abs", "Cardio"]),
        Exercise(name: "Ab Wheel Rollout", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Dead Bug", type: .bodyweight, muscles: ["Abs"]),
        Exercise(name: "Hollow Hold", type: .time, muscles: ["Abs"]),
        Exercise(name: "Toes-to-Bar", type: .bodyweight, muscles: ["Abs"]),
    ]

    // MARK: Cardio
    private static let cardio: [Exercise] = [
        Exercise(name: "Treadmill Run", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Outdoor Run", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Cycling", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Rowing Machine", type: .time, muscles: ["Cardio", "Upper Back"]),
        Exercise(name: "Elliptical", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Stair Climber", type: .time, muscles: ["Cardio", "Glutes"]),
        Exercise(name: "Jump Rope", type: .time, muscles: ["Cardio", "Calves"]),
        Exercise(name: "Incline Walk", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Swimming", type: .time, muscles: ["Cardio"]),
        Exercise(name: "Burpees", type: .time, muscles: ["Cardio", "Chest"]),
        Exercise(name: "Battle Ropes", type: .time, muscles: ["Cardio", "Shoulders"]),
        Exercise(name: "Assault Bike", type: .time, muscles: ["Cardio"]),
    ]
}
