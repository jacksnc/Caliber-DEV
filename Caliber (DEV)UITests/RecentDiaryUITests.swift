import XCTest

final class RecentDiaryUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }

  @MainActor func testYesterdayOpensTheDatedDiaryAndCopiesOnlyOnConfirmation() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--showcase-fixture", "--theme-frost"]
    app.launch()
    let yesterday = app.buttons["todayNutritionWeekDay-1"]
    XCTAssertTrue(yesterday.waitForExistence(timeout: 20))
    XCTAssertEqual(
      app.buttons.matching(
        NSPredicate(format: "identifier BEGINSWITH %@", "todayNutritionWeekDay-")
      )
      .count, 6)
    XCTAssertGreaterThanOrEqual(yesterday.frame.width, 44)
    XCTAssertGreaterThanOrEqual(yesterday.frame.height, 44)
    yesterday.tap()

    let close = app.buttons["closeRecentDiary"]
    XCTAssertTrue(close.waitForExistence(timeout: 5))
    let calories = app.staticTexts["diaryCalories"]
    reveal(calories, in: app)
    XCTAssertEqual(calories.label, "2100 calories")

    for _ in 0..<5 where !app.buttons["diaryCopyToToday"].isHittable { app.swipeDown() }
    app.buttons["diaryCopyToToday"].tap()
    let confirmCopy = app.buttons["copyConfirm"]
    XCTAssertTrue(confirmCopy.waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Fictional daily total"].exists)
    app.navigationBars["Copy Foods"].buttons["Cancel"].tap()
    close.tap()
    app.tab("Fuel").tap()
    reveal(calories, in: app)
    XCTAssertEqual(calories.label, "1462 calories")

    app.tab("Today").tap()
    yesterday.tap()
    let copy = app.buttons["diaryCopyToToday"]
    reveal(copy, in: app)
    copy.tap()
    XCTAssertTrue(confirmCopy.waitForExistence(timeout: 5))
    confirmCopy.tap()
    let done = app.navigationBars["Copy Foods"].buttons["Done"]
    XCTAssertTrue(done.waitForExistence(timeout: 5))
    done.tap()
    reveal(calories, in: app)
    XCTAssertEqual(calories.label, "2100 calories")
    close.tap()

    app.tab("Fuel").tap()
    reveal(calories, in: app)
    XCTAssertEqual(calories.label, "3562 calories")
  }

  @MainActor private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    for _ in 0..<6 where !element.isHittable { app.swipeUp() }
    XCTAssertTrue(element.isHittable)
  }
}
