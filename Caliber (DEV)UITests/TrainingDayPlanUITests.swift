import XCTest

final class TrainingDayPlanUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }

  @MainActor func testPlanShownInTodayAndDiaryWithoutChangingProfileGoals() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--showcase-fixture", "--theme-frost"]
    app.launch()
    let today = app.tab("Today")
    XCTAssertTrue(today.waitForExistence(timeout: 20))
    today.tap()

    let calorieOverview = app.buttons["todayFuelOverview"]
    XCTAssertTrue(calorieOverview.waitForExistence(timeout: 5))
    let originalBalance = calorieOverview.value as? String
    XCTAssertTrue(originalBalance?.contains("888") == true)

    let edit = app.buttons["trainingDayPlanEdit"]
    for _ in 0..<8 where !edit.isHittable { app.swipeUp() }
    XCTAssertTrue(edit.isHittable)
    edit.tap()
    let energy = app.textFields["trainingDayPlanCalories"]
    XCTAssertTrue(energy.waitForExistence(timeout: 5))
    XCTAssertEqual(energy.value as? String, "2350")
    energy.tap()
    energy.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "2450")
    app.buttons["trainingDayPlanKeyboardDone"].tap()
    let save = app.buttons["saveTrainingDayPlan"]
    for _ in 0..<5 where !save.isHittable { app.swipeUp() }
    save.tap()

    let plan = app.staticTexts["trainingDayPlanKind"]
    XCTAssertTrue(plan.waitForExistence(timeout: 5))
    XCTAssertEqual(plan.label, "Lifting day")
    XCTAssertEqual(app.staticTexts["trainingDayPlanWorkoutStatus"].label, "No workout logged")

    for _ in 0..<8 where !calorieOverview.exists { app.swipeDown() }
    XCTAssertEqual(calorieOverview.value as? String, originalBalance)

    app.tab("Fuel").tap()
    for _ in 0..<8 where !plan.isHittable { app.swipeUp() }
    XCTAssertTrue(plan.isHittable)
    XCTAssertEqual(plan.label, "Lifting day")
    let comparison = app.buttons["trainingDayPlanComparison"]
    XCTAssertTrue(comparison.isHittable)
    comparison.tap()
    XCTAssertTrue(
      app.staticTexts["trainingPlanTarget-calories"].exists
        || app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Plan 2,450 kcal"))
          .firstMatch.exists
    )
  }
}
