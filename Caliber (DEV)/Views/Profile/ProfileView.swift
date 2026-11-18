import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

struct ProfileView: View {
  /// True when Profile is presented as a sheet from the avatar button.
  var showsDone = false
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @Environment(\.caliberOLED) private var oled
  @Environment(\.modelContext) private var modelContext
  @EnvironmentObject private var account: HostedAccountModel
  @EnvironmentObject private var runtime: FoundationRuntime
  @Query private var profiles: [UserProfile]
  @Query(sort: \NutritionGoalSetup.updatedAt, order: .reverse) private var setups:
    [NutritionGoalSetup]
  @State private var showsGoalSetup = false
  @State private var goalSetupPresentationID = UUID()

  private var currentSetup: GoalSetupPlan? {
    guard let id = profiles.first?.id else { return nil }
    return setups.first { $0.profileID == id }?.plan
  }

  @State private var ageText = ""
  @State private var heightText = ""
  @State private var weightText = ""
  @State private var calorie = RoundedNumericDraft()
  @State private var protein = RoundedNumericDraft()
  @State private var carbohydrate = RoundedNumericDraft()
  @State private var fat = RoundedNumericDraft()
  @State private var activity = ActivityLevel.sedentary
  @State private var coefficient = EnergyEquationCoefficient.plusFive
  @State private var goal = EnergyGoal.maintain
  @State private var weeklyRatePercent = 0.5
  @State private var estimate: EnergyTargetEstimate?
  @State private var message: String?
  @State private var didLoad = false

  private var massUnit: MassUnit { runtime.settings.massUnit }
  private var distanceUnit: DistanceUnit { runtime.settings.distanceUnit }

  var body: some View {
    NavigationStack {
      Form {
        Group {
          // Settings comes first: Profile opens from the avatar on every screen.
          Section("App") {
            NavigationLink("Settings") { FoundationSettingsView() }
              .frame(minHeight: 48)
              .accessibilityIdentifier("openSettings")
            if !runtime.settings.hideNumbers {
              Button("Set up nutrition goals") {
                goalSetupPresentationID = UUID()
                showsGoalSetup = true
              }
              .frame(minHeight: 48).accessibilityIdentifier("openGoalSetup")
            }
          }
          Section("Account") {
            Label(
              account.isSignedIn ? "Signed in" : "Local profile",
              systemImage: account.isSignedIn
                ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
            NavigationLink("Account & Sync") { HostedAccountView() }
              .frame(minHeight: 48)
              .accessibilityIdentifier("profileAccount")
            Text(
              account.isSignedIn
                ? "Your account is connected. Health, food, workout, and photo data still stay on this device."
                : "An account is optional. Your profile and logs work offline on this device."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
          }

          if let plan = currentSetup, let profile = profiles.first, !runtime.settings.hideNumbers {
            Section("Your nutrition plan") {
              GoalSetupSummary(plan: plan, profile: profile, mass: massUnit)
            }
          }

          Section {
            numericField("Age", text: $ageText, suffix: "years", identifier: "profileAge")
            numericField(
              "Height", text: $heightText, suffix: distanceUnit.rawValue,
              identifier: "profileHeight")
            numericField(
              "Weight", text: $weightText, suffix: massUnit.rawValue,
              identifier: "profileWeight")
            Picker(selection: $activity) {
              ForEach(ActivityLevel.allCases) { Text($0.displayName).tag($0) }
            } label: {
              Text("Activity").font(.body)
            }
          } header: {
            Text("Body and Activity")
          } footer: {
            Text("These values stay on this device and are used only to make a starting estimate.")
              .font(.footnote).fixedSize(horizontal: false, vertical: true)
          }

          Section {
            Picker("Equation form", selection: $coefficient) {
              Text("+5 coefficient").tag(EnergyEquationCoefficient.plusFive)
              Text("−161 coefficient").tag(
                EnergyEquationCoefficient.minusOneHundredSixtyOne)
            }
            Picker("Goal", selection: $goal) {
              ForEach(EnergyGoal.allCases, id: \.self) { Text(goalName($0)).tag($0) }
            }
            if goal == .cut || goal == .leanBulk || goal == .bulk {
              Picker("Weekly rate", selection: $weeklyRatePercent) {
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { value in
                  Text("\(value, format: .number)% body weight").tag(value)
                }
              }
            }
            Button("Calculate and Save Goals", action: calculateAndSave)
              .frame(minHeight: 48)
              .accessibilityIdentifier("profileCalculate")
          } header: {
            Text("Calorie Estimate")
          } footer: {
            Text(
              "Choose the published equation form explicitly. Caliber does not infer it from your name, appearance, or gender identity. The result is an estimate, not medical advice."
            )
          }

          if let estimate {
            Section("Estimate Details") {
              LabeledContent("Resting estimate", value: energy(estimate.restingEnergy))
              LabeledContent("Maintenance estimate", value: energy(estimate.maintenanceEnergy))
              LabeledContent("Saved calorie goal", value: energy(estimate.calorieTarget))
                .accessibilityIdentifier("profileSavedCalorieGoal")
              LabeledContent(
                "Macro starting point",
                value:
                  "\(estimate.proteinGrams.rounded().formatted(.number))g P · \(estimate.carbohydrateGrams.rounded().formatted(.number))g C · \(estimate.fatGrams.rounded().formatted(.number))g F"
              )
              LabeledContent(
                "Fiber starting point",
                value: "\(estimate.fiberGrams.rounded().formatted(.number)) g")
              if estimate.floorWasApplied {
                Label(
                  "The safety floor was applied instead of saving the lower calculated value.",
                  systemImage: "exclamationmark.shield"
                )
                .foregroundStyle(.orange)
              }
            }
          }

          Section {
            numericField(
              "Calories", text: $calorie.text, suffix: "kcal", identifier: "profileCalories")
            numericField(
              "Protein", text: $protein.text, suffix: "g", identifier: "profileProtein")
            numericField(
              "Carbohydrates", text: $carbohydrate.text, suffix: "g",
              identifier: "profileCarbohydrates")
            numericField("Fat", text: $fat.text, suffix: "g", identifier: "profileFat")
            Button("Save Edited Goals", action: saveEditedGoals)
              .frame(minHeight: 48)
              .accessibilityIdentifier("profileSaveGoals")
          } header: {
            Text("Daily Goals")
          } footer: {
            Text("You can edit these goals after calculation. Calorie safety floors still apply.")
          }

        }
        .listRowBackground(CaliberRowBackground())
      }
      .caliberScreen()
      .navigationTitle("Profile")
      .navigationBarTitleDisplayMode(.large)
      .toolbar {
        // Navigation-bar text stops growing at accessibility sizes, so there Done moves to a
        // full-width button that can grow, as Exit Demo does.
        if showsDone && !typeSize.isAccessibilitySize {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }.frame(minHeight: 48).accessibilityIdentifier(
              "closeProfile")
          }
        }
      }
      .safeAreaInset(edge: .bottom) {
        if showsDone && typeSize.isAccessibilitySize {
          Button {
            dismiss()
          } label: {
            Text("Done").font(.body.weight(.semibold))
              .fixedSize(horizontal: false, vertical: true)
              .frame(maxWidth: .infinity, minHeight: 48)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain).foregroundStyle(.tint)
          .accessibilityIdentifier("closeProfile")
          .padding(.horizontal).padding(.vertical, 8)
          .background(.bar)
        }
      }
      .onAppear(perform: loadOnce)
      .sheet(
        isPresented: $showsGoalSetup,
        onDismiss: {
          didLoad = false
          loadOnce()
        }
      ) {
        GoalSetupView(profile: profiles.first, mass: massUnit, length: distanceUnit)
          .id(goalSetupPresentationID)
      }
      .alert(
        "Profile",
        isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })
      ) {
        Button("OK", role: .cancel) { message = nil }
      } message: {
        Text(message ?? "Please check your entries.")
      }
    }
    // Updating the theme inside this sheet must also update native navigation chrome.
    .preferredColorScheme(runtime.colorScheme)
  }

  private func numericField(
    _ title: String, text: Binding<String>, suffix: String, identifier: String
  ) -> some View {
    LabeledContent(title) {
      HStack(spacing: 6) {
        TextField(
          title, text: text,
          prompt: oled ? Text(title).foregroundColor(theme.palette.text.tertiary.color) : nil
        )
        .keyboardType(.decimalPad)
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .accessibilityIdentifier(identifier)
        if oled {
          Text(suffix).foregroundStyle(theme.palette.text.secondary.color)
        } else {
          Text(suffix).foregroundStyle(.secondary)
        }
      }
    }
  }

  private func loadOnce() {
    guard !didLoad else { return }
    didLoad = true
    guard let profile = profiles.first else { return }
    heightText = number(
      distanceUnit == .centimeters ? profile.heightInInches * 2.54 : profile.heightInInches)
    let weightKilograms = profile.startingWeight * 0.45359237
    weightText = number(massUnit.fromKilograms(weightKilograms))
    activity = profile.activityLevel
    if let plan = currentSetup {
      ageText = String(plan.input.ageYears)
      coefficient = plan.input.coefficient
      goal = plan.input.goal
      weeklyRatePercent =
        plan.input.weeklyWeightChangePercent > 0 ? plan.input.weeklyWeightChangePercent : 0.5
    }
    showGoals(
      calories: profile.dailyCalorieGoal, protein: profile.proteinGoal,
      carbohydrates: profile.carbGoal, fat: profile.fatGoal)
  }

  private func calculateAndSave() {
    do {
      let body = try bodyValues(requireAge: true)
      let result = try EnergyTargetCalculator.estimate(
        EnergyTargetInput(
          weightKilograms: body.weightKilograms,
          heightCentimeters: body.heightCentimeters,
          ageYears: body.age,
          coefficient: coefficient,
          activityMultiplier: activity.activityMultiplier,
          weeklyWeightChangePercent:
            goal == .maintain || goal == .recomp ? 0 : weeklyRatePercent,
          goal: goal))
      try persist(
        body: body, calories: result.calorieTarget.rounded(),
        protein: result.proteinGrams.rounded(),
        carbohydrates: result.carbohydrateGrams.rounded(), fat: result.fatGrams.rounded(),
        recordSetup: true)
      estimate = result
      message = "Your estimated daily goals were saved on this device."
    } catch {
      message = errorMessage(error)
    }
  }

  private func saveEditedGoals() {
    do {
      let body = try bodyValues(requireAge: currentSetup != nil)
      let calories = try calorie.value(locale: locale)
      guard calories > 0 else { throw EnergyTargetError.invalidMeasurement }
      let protein = try self.protein.value(locale: locale)
      let carbohydrates = try carbohydrate.value(locale: locale)
      let fat = try self.fat.value(locale: locale)
      try EnergyTargetCalculator.validateManualTarget(
        calories: calories, coefficient: coefficient)
      let bmi = body.weightKilograms / pow(body.heightCentimeters / 100, 2)
      if goal == .cut, bmi < 18.5 { throw EnergyTargetError.deficitBlockedForLowBMI }
      try persist(
        body: body, calories: calories, protein: protein,
        carbohydrates: carbohydrates, fat: fat)
      estimate = nil
      message = "Your edited daily goals were saved on this device."
    } catch {
      message = errorMessage(error)
    }
  }

  private func persist(
    body: BodyValues, calories: Double, protein: Double, carbohydrates: Double, fat: Double,
    recordSetup: Bool = false
  ) throws {
    if recordSetup || currentSetup != nil {
      let input = EnergyTargetInput(
        weightKilograms: body.weightKilograms, heightCentimeters: body.heightCentimeters,
        ageYears: body.age, coefficient: coefficient,
        activityMultiplier: activity.activityMultiplier,
        weeklyWeightChangePercent: goal == .maintain || goal == .recomp ? 0 : weeklyRatePercent,
        goal: goal)
      let target = currentSetup?.input.goal == goal ? currentSetup?.targetWeightKilograms : nil
      let plan = try GoalSetupPlanner.make(
        input: input, targetWeightKilograms: target,
        targetReferenceWeightKilograms: target == nil
          ? nil : currentSetup?.targetReferenceWeightKilograms,
        editedTargets: GoalMacroTargets(
          calories: calories, protein: protein, carbohydrates: carbohydrates, fat: fat))
      try GoalSetupEditor.save(plan, replacing: profiles.first, in: modelContext)
      showGoals(calories: calories, protein: protein, carbohydrates: carbohydrates, fat: fat)
      return
    }
    let profile: UserProfile
    if let existing = profiles.first {
      profile = existing
    } else {
      profile = UserProfile(
        heightInInches: body.heightCentimeters / 2.54,
        startingWeight: body.weightKilograms / 0.45359237,
        activityLevel: activity, dailyCalorieGoal: calories,
        proteinGoal: protein, carbGoal: carbohydrates, fatGoal: fat)
      modelContext.insert(profile)
    }
    profile.heightInInches = body.heightCentimeters / 2.54
    profile.startingWeight = body.weightKilograms / 0.45359237
    profile.activityLevel = activity
    profile.dailyCalorieGoal = calories
    profile.proteinGoal = protein
    profile.carbGoal = carbohydrates
    profile.fatGoal = fat
    try modelContext.save()
    showGoals(calories: calories, protein: protein, carbohydrates: carbohydrates, fat: fat)
  }

  private func showGoals(
    calories: Double, protein: Double, carbohydrates: Double, fat: Double
  ) {
    calorie = RoundedNumericDraft(saved: calories, locale: locale)
    self.protein = RoundedNumericDraft(saved: protein, locale: locale)
    carbohydrate = RoundedNumericDraft(saved: carbohydrates, locale: locale)
    self.fat = RoundedNumericDraft(saved: fat, locale: locale)
  }

  private func bodyValues(requireAge: Bool) throws -> BodyValues {
    let enteredWeight = try EnteredMass(text: weightText, unit: massUnit, locale: locale)
    guard enteredWeight.kilograms > 0 else { throw EnergyTargetError.invalidMeasurement }
    let enteredHeight = try positive(heightText)
    let heightCentimeters =
      distanceUnit == .centimeters ? enteredHeight : enteredHeight * 2.54
    let age: Int
    if requireAge {
      guard let parsed = Int(ageText),
        String(parsed) == ageText.trimmingCharacters(in: .whitespacesAndNewlines)
      else {
        throw EnergyTargetError.invalidAge
      }
      age = parsed
    } else {
      age = Int(ageText) ?? 18
    }
    return BodyValues(
      weightKilograms: enteredWeight.kilograms, heightCentimeters: heightCentimeters, age: age)
  }

  private func positive(_ text: String) throws -> Double {
    let value = try QuantityParsing.nonnegative(text, locale: locale)
    guard value > 0 else { throw EnergyTargetError.invalidMeasurement }
    return value
  }

  private func number(_ value: Double) -> String {
    NumericInputText.string(value, locale: locale)
  }

  private func energy(_ value: Double) -> String {
    "\(value.rounded().formatted(.number)) kcal/day"
  }

  private func goalName(_ value: EnergyGoal) -> String {
    switch value {
    case .cut: "Cut"
    case .maintain: "Maintain"
    case .leanBulk: "Lean Bulk"
    case .bulk: "Bulk"
    case .recomp: "Recomposition"
    }
  }

  private func errorMessage(_ error: Error) -> String {
    if error is GoalSetupError || error is QuantityError {
      return GoalSetupMessages.message(for: error)
    }
    return switch error as? EnergyTargetError {
    case .invalidAge: "Enter an age from 18 through 120."
    case .invalidMeasurement: "Enter valid height, weight, and goal numbers greater than zero."
    case .invalidActivityMultiplier: "Choose a valid activity level."
    case .invalidRate: "Choose a valid weekly rate."
    case .lossRateAboveLimit: "Weight-loss goals cannot exceed 1% of body weight per week."
    case .deficitBlockedForLowBMI:
      "Caliber cannot set a deficit goal when BMI is below 18.5. Please discuss your goal with a licensed clinician."
    case .incompatibleMacroTargets:
      "These calorie and macro inputs are incompatible. Increase calories or adjust the inputs."
    case .belowCalorieFloor(let minimum):
      "Caliber cannot save a target below \(minimum.formatted(.number)) kcal without a future clinician-override flow."
    case nil: "Check every field and try again."
    }
  }
}

private struct BodyValues {
  let weightKilograms: Double
  let heightCentimeters: Double
  let age: Int
}
