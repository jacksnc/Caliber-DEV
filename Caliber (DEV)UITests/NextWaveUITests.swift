import XCTest

final class NextWaveUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }

  @MainActor func testDinnerSwapComparesTheSameDiaryAndLogsOnlyTheChosenOption() {
    let app = XCUIApplication()
    app.launchArguments = [
      "--progress-ui-testing", "--showcase-fixture", "--next-wave-fixture", "--theme-frost",
    ]
    app.launch()
    XCTAssertTrue(app.tab("Today").waitForExistence(timeout: 20))
    app.tab("Today").tap()
    let open = app.buttons["openDinnerSwap"]
    reveal(open, in: app)
    open.tap()

    let planned = app.buttons["dinnerSwapSource-planned"]
    XCTAssertTrue(planned.waitForExistence(timeout: 5))
    planned.tap()
    app.buttons["Fictional chicken and rice"].tap()
    app.buttons["dinnerSwapSource-alternative"].tap()
    app.buttons["Fictional takeout"].tap()

    let comparison = app.descendants(matching: .any)["dinnerSwapComparison-calories"].firstMatch
    reveal(comparison, in: app)
    XCTAssertTrue(comparison.label.contains("488 kcal left"), comparison.label)
    XCTAssertTrue(comparison.label.contains("408 kcal left"), comparison.label)

    let plan = app.buttons["dinnerSwapPlan-planned"]
    reveal(plan, in: app)
    plan.tap()
    let close = app.navigationBars["Dinner Swap"].buttons["Done"]
    close.tap()
    XCTAssertTrue(open.label.contains("Planned"))
    app.tab("Fuel").tap()
    XCTAssertEqual(app.staticTexts["diaryCalories"].label, "1462 calories")

    app.tab("Today").tap()
    reveal(open, in: app)
    open.tap()
    let alternative = app.buttons["dinnerSwapSource-alternative"]
    reveal(alternative, in: app)
    alternative.tap()
    app.buttons["Fictional takeout"].tap()
    let log = app.buttons["dinnerSwapLog-alternative"]
    reveal(log, in: app)
    log.tap()
    XCTAssertTrue(app.staticTexts["dinnerSwapLogged"].waitForExistence(timeout: 5))
    close.tap()
    app.tab("Fuel").tap()
    XCTAssertEqual(app.staticTexts["diaryCalories"].label, "1942 calories")
  }

  @MainActor func testCookedBatchLogsMeasuredServingAndUpdatesRemainingWeight() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--next-wave-fixture"]
    app.launch()
    app.openFoodLibrary()
    app.buttons["openMyMeals"].tap()
    let recipe = app.buttons["savedRecipe-Fictional chicken and rice"]
    XCTAssertTrue(recipe.waitForExistence(timeout: 5))
    recipe.tap()
    let start = app.buttons["startCookedBatchFromRecipe"]
    reveal(start, in: app)
    start.tap()

    let yieldField = app.textFields["cookedBatchTotal"]
    XCTAssertTrue(yieldField.waitForExistence(timeout: 5))
    yieldField.tap()
    yieldField.typeText("880")
    app.buttons["cookedBatchStart"].tap()
    XCTAssertTrue(app.navigationBars["Fictional chicken and rice"].waitForExistence(timeout: 5))
    app.navigationBars.buttons.firstMatch.tap()
    let batches = app.buttons["myMealsCookedBatches"]
    XCTAssertTrue(batches.waitForExistence(timeout: 5))
    batches.tap()
    let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "cookedBatch-"))
      .firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 5))
    row.tap()

    let remaining = app.staticTexts["cookedBatchRemaining"]
    XCTAssertEqual(remaining.label, "880 g left")
    let amount = app.textFields["cookedBatchAmount"]
    reveal(amount, in: app)
    amount.tap()
    amount.typeText("220")
    app.buttons["cookedBatchKeyboardDone"].tap()
    let log = app.buttons["cookedBatchLog"]
    reveal(log, in: app)
    log.tap()
    for _ in 0..<6 where !remaining.isHittable { app.swipeDown() }
    XCTAssertEqual(remaining.label, "660 g left")
  }

  @MainActor func testRememberBarcodeFromLabelThenRescanAndUseTheSavedPortion() {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--label-fixture"]
    app.launch()
    app.openFoodLibrary()
    app.buttons["openBarcode"].tap()
    let input = app.textFields["barcodeLookupCode"]
    input.replaceText("0811620021951")
    app.buttons["barcodeKeyboardDone"].tap()
    let lookup = app.buttons["barcodeLookup"]
    reveal(lookup, in: app)
    lookup.tap()
    let remember = app.buttons["barcodeRemember"]
    reveal(remember, in: app)
    remember.tap()
    let read = app.buttons["personalBarcodeReadLabel"]
    XCTAssertTrue(read.waitForExistence(timeout: 5))
    read.tap()
    app.buttons["labelUseSample"].tap()
    let values = app.buttons["labelUseValues"]
    reveal(values, in: app)
    values.tap()
    let name = app.textFields["personalBarcodeName"]
    XCTAssertTrue(name.waitForExistence(timeout: 5))
    reveal(name, in: app)
    name.replaceText("My confirmed label")
    app.buttons["personalBarcodeKeyboardDone"].tap()
    let save = app.buttons["personalBarcodeSave"]
    reveal(save, in: app)
    save.tap()
    let personal = app.staticTexts["My confirmed label"]
    XCTAssertTrue(personal.waitForExistence(timeout: 10))
    XCTAssertFalse(app.switches["barcodePermission"].exists)

    app.navigationBars.buttons.firstMatch.tap()
    app.buttons["openBarcode"].tap()
    input.replaceText("811620021951")
    app.buttons["barcodeKeyboardDone"].tap()
    reveal(lookup, in: app)
    lookup.tap()
    XCTAssertTrue(personal.waitForExistence(timeout: 5))
    let review = app.buttons["barcodeReview"]
    reveal(review, in: app)
    review.tap()
    XCTAssertTrue(app.staticTexts["referenceFoodName"].label.contains("My confirmed label"))
  }

  @MainActor private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    for _ in 0..<10 where !element.isHittable { app.swipeUp() }
    XCTAssertTrue(element.isHittable, "Couldn't reveal \(element.identifier)")
  }
}
