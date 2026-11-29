import XCTest

final class WeeklyReviewUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }

  @MainActor func testDiaryMarkUpdatesProgressCoverage() {
    inspectDiaryMark(largeText: false)
  }

  @MainActor func testDiaryCoverageAtLargestText() {
    inspectDiaryMark(largeText: true)
  }

  @MainActor private func inspectDiaryMark(largeText: Bool) {
    let app = XCUIApplication()
    app.launchArguments = [
      "--progress-ui-testing", "--showcase-fixture", "--theme-frost",
    ]
    if largeText {
      app.launchArguments += [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
      ]
    }
    app.launch()
    let fuel = app.tab("Fuel")
    XCTAssertTrue(fuel.waitForExistence(timeout: 20))
    fuel.tap()
    let mark = app.buttons["diaryDayReview"]
    XCTAssertTrue(mark.waitForExistence(timeout: 5))
    revealSlowly(mark, in: app)
    mark.tap()
    app.buttons["diaryReviewFinished"].tap()
    app.tab("Progress").tap()

    let coverage = app.descendants(matching: .any)["progressCoverageSummary"].firstMatch
    revealSlowly(coverage, in: app)
    XCTAssertTrue(coverage.label.contains("1 marked finished"), coverage.label)
    if largeText { return }
    app.tab("Fuel").tap()
    mark.tap()
    app.buttons["diaryReviewPartial"].tap()
    app.tab("Progress").tap()
    revealSlowly(coverage, in: app)
    XCTAssertTrue(coverage.label.contains("0 marked finished"), coverage.label)
  }

  @MainActor private func revealSlowly(_ element: XCUIElement, in app: XCUIApplication) {
    // A full swipe can skip the coverage card in SwiftUI's lazy list.
    let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
    let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.46))
    for _ in 0..<12 where !element.isHittable {
      start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
    }
    XCTAssertTrue(element.isHittable)
  }

  @MainActor func testFoodLibraryOpensCSVPreviewScreen() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing"]
    app.launch()
    app.openFoodLibrary()
    let importRow = app.buttons["openDiaryCSVImport"]
    for _ in 0..<4 where !importRow.isHittable { app.swipeUp() }
    importRow.tap()
    XCTAssertTrue(app.buttons["chooseDiaryCSV"].waitForExistence(timeout: 5))
    XCTAssertFalse(app.buttons["reviewDiaryCSVImport"].exists)
  }

  @MainActor func testFinishedLiftOpensTrainingBlockAndDatedDiary() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--showcase-fixture"]
    app.launch()
    let train = app.tab("Train")
    XCTAssertTrue(train.waitForExistence(timeout: 20))
    train.tap()
    let workout = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Push A"))
      .firstMatch
    for _ in 0..<5 where !workout.isHittable { app.swipeUp() }
    workout.tap()
    let block = app.buttons["reviewTrainingBlock"]
    for _ in 0..<5 where !block.isHittable { app.swipeUp() }
    block.tap()
    let session = app.buttons["trainingBlockSelectedSession"]
    for _ in 0..<5 where !session.isHittable { app.swipeUp() }
    XCTAssertTrue(session.isHittable)
    session.tap()
    let diary = app.staticTexts["Fictional daily total"]
    for _ in 0..<5 where !diary.isHittable { app.swipeUp() }
    XCTAssertTrue(diary.isHittable)
  }
}
