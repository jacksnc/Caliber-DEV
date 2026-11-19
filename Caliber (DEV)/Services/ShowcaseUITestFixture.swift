#if DEBUG
  import Foundation
  import SwiftData

  /// Fictional, filled-in data for the screenshot tests, so screens can be compared with the
  /// look book's populated boards. Used only with `--showcase-fixture` and the isolated
  /// in-memory test store. Every value is invented.
  @MainActor enum ShowcaseUITestFixture {
    /// `activeWorkout` adds a session in progress, for the workout screen's screenshot.
    static func seed(
      in context: ModelContext, now: Date, calendar: Calendar, activeWorkout: Bool = false,
      fractionalGoals: Bool = false, macroStreak: Bool = false
    ) throws {
      guard try context.fetchCount(FetchDescriptor<UserProfile>()) == 0 else { return }
      context.insert(
        UserProfile(
          heightInInches: 70, startingWeight: 184, activityLevel: .moderatelyActive,
          dailyCalorieGoal: fractionalGoals ? 2861.79998536 : 2350,
          proteinGoal: fractionalGoals ? 159.66451424 : 180,
          carbGoal: fractionalGoals ? 412.69548283 : 240,
          fatGoal: fractionalGoals ? 63.59555523 : 70))

      // Today's meals add up to 1,462 kcal · 142 g protein · 118 g carbs · 52 g fat.
      let meals: [(String, MealType, Double, Double, Double, Double)] = [
        ("Fictional oats and berries", .breakfast, 420, 28, 52, 12),
        ("Fictional chicken bowl", .lunch, 650, 62, 48, 24),
        ("Fictional yogurt and nuts", .snack, 392, 52, 18, 16),
      ]
      for (name, meal, kcal, protein, carbs, fat) in meals {
        let food = FoodItem(
          name: name, calories: kcal, proteinGrams: protein, carbGrams: carbs, fatGrams: fat,
          servingDescription: "1 fictional serving")
        context.insert(food)
        context.insert(DiaryEntry(date: now, mealType: meal, foodItem: food))
      }

      // Thirty days of weigh-ins drifting gently down, with day-to-day noise.
      let today = calendar.startOfDay(for: now)
      let noise: [Double] = [0.6, -0.4, 0.2, 0.8, -0.2, 0.4, -0.6, 0.0, 0.5, -0.3]
      for day in stride(from: 30, through: 0, by: -1) {
        guard
          let date = calendar.date(byAdding: .hour, value: 7, to: today)
            .flatMap({ calendar.date(byAdding: .day, value: -day, to: $0) })
        else { continue }
        let pounds = 181.4 + Double(day) * 0.105 + noise[day % noise.count]
        context.insert(WeightEntry(date: date, weightInPounds: pounds))
      }

      // Populate the real seven-day chart for visual comparison. This fixture
      // only runs in the isolated DEBUG store; these are not food references.
      for (offset, kcal) in [2_100.0, 2_350, 2_560, 2_260, 2_110, 2_470].enumerated() {
        guard let date = calendar.date(byAdding: .day, value: -(offset + 1), to: now) else {
          continue
        }
        let food = FoodItem(
          name: "Fictional daily total", calories: kcal,
          proteinGrams: macroStreak && offset < 2 ? 180 : 148,
          carbGrams: 236, fatGrams: 71, servingDescription: "Synthetic chart fixture")
        context.insert(food)
        context.insert(DiaryEntry(date: date, mealType: .dinner, foodItem: food))
      }

      let bench = TrainingExercise(name: "Bench Press", isCustom: false)
      context.insert(bench)
      // Yesterday's finished session, so Today and Train have a last workout to show.
      if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
        let started = calendar.date(byAdding: .hour, value: 18, to: yesterday)
      {
        let workout = TrainingWorkout(name: "Push A", startedAt: started)
        workout.completedAt = started.addingTimeInterval(55 * 60)
        context.insert(workout)
        let entry = TrainingWorkoutExercise(position: 0, exercise: bench)
        entry.workout = workout
        context.insert(entry)
        for index in 0..<4 {
          let set = TrainingWorkoutSet(position: index)
          set.enteredWeight = 200
          set.enteredWeightUnitRawValue = "lb"
          set.weightKilograms = 200 * 0.45359237
          set.repetitions = index == 3 ? 5 : 6
          set.completedAt = started.addingTimeInterval(Double(index + 1) * 240)
          set.workoutExercise = entry
          context.insert(set)
        }
      }
      if activeWorkout {
        // Today's session, 42 minutes in: two bench sets ticked, two still to do.
        let started = now.addingTimeInterval(-42 * 60)
        let workout = TrainingWorkout(name: "Push A", startedAt: started)
        context.insert(workout)
        let incline = TrainingExercise(name: "Incline Dumbbell Press", isCustom: false)
        context.insert(incline)
        for (position, exercise, sets) in [(0, bench, 4), (1, incline, 3)] {
          let entry = TrainingWorkoutExercise(position: position, exercise: exercise)
          entry.workout = workout
          context.insert(entry)
          for index in 0..<sets {
            let set = TrainingWorkoutSet(position: index)
            set.enteredWeight = position == 0 ? 205 : 70
            set.enteredWeightUnitRawValue = "lb"
            set.weightKilograms = set.enteredWeight * 0.45359237
            set.repetitions = position == 0 ? 6 : 10
            if position == 0 && index < 2 {
              // The second set finished 84 seconds ago, so the rest timer shows.
              set.completedAt =
                index == 1 ? now.addingTimeInterval(-84) : started.addingTimeInterval(300)
            }
            set.workoutExercise = entry
            context.insert(set)
          }
        }
      }
      try context.save()
    }
  }
#endif
