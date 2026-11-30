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

  @MainActor func testQuickLogOpensFromTodayAndFuelAndKeepsTheBatchBalance() {
    inspectQuickLog(largeText: false)
  }

  @MainActor func testQuickLogWithLargestText() {
    inspectQuickLog(largeText: true)
  }

  @MainActor private func inspectQuickLog(largeText: Bool) {
    let app = XCUIApplication()
    app.launchArguments =
      [
        "--progress-ui-testing", "--next-wave-fixture", "--batch-quick-log-fixture",
        "--theme-frost",
      ] + textSizeArguments(largeText)
    app.launch()

    let today = app.tab("Today")
    XCTAssertTrue(today.waitForExistence(timeout: 20))
    today.tap()
    let shortcut = app.buttons["cookedBatchQuickLog"]
    reveal(shortcut, in: app)
    XCTAssertTrue(shortcut.label.contains("560 g left"), shortcut.label)
    verifyTouchTarget(shortcut)
    shortcut.tap()
    XCTAssertEqual(app.staticTexts["cookedBatchRemaining"].label, "560 g left")
    if !largeText { XCTAssertTrue(app.buttons["cookedBatchMeal"].label.contains("Dinner")) }
    XCTAssertFalse(app.buttons["cookedBatchFinish"].exists)

    let amount = app.textFields["cookedBatchAmount"]
    reveal(amount, in: app)
    // The numeric field's native bounds can be narrower than its tappable row.
    amount.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      .withOffset(CGVector(dx: 0, dy: 22)).tap()
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
    amount.typeText("200")
    app.buttons["cookedBatchKeyboardDone"].tap()
    let log = app.buttons["cookedBatchLog"]
    reveal(log, in: app)
    verifyTouchTarget(log)
    log.tap()
    XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
    let confirmation = app.buttons["heliosToast"]
    XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
    XCTAssertTrue(confirmation.label.contains("Added to Dinner"))
    confirmation.tap()
    reveal(shortcut, in: app)
    XCTAssertTrue(shortcut.label.contains("360 g left"), shortcut.label)

    app.tab("Fuel").tap()
    reveal(shortcut, in: app)
    XCTAssertTrue(shortcut.label.contains("360 g left"), shortcut.label)
    shortcut.tap()
    XCTAssertEqual(app.staticTexts["cookedBatchRemaining"].label, "360 g left")
    app.buttons["Cancel"].tap()
    XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
    XCTAssertTrue(shortcut.label.contains("360 g left"), shortcut.label)
  }

  @MainActor func testCameraResultCorrectionCarriesTheScannedCodeAndCanBeCanceled() {
    inspectCameraCorrection(largeText: false)
  }

  @MainActor func testCameraResultCorrectionWithLargestText() {
    inspectCameraCorrection(largeText: true)
  }

  @MainActor private func inspectCameraCorrection(largeText: Bool) {
    let app = XCUIApplication()
    app.launchArguments =
      [
        "--progress-ui-testing", "--barcode-fixture", "--scanner-result-fixture",
        "--theme-graphite",
      ] + textSizeArguments(largeText)
    app.launch()
    app.openFoodLibrary()
    app.buttons["openBarcode"].tap()
    let input = app.textFields["barcodeLookupCode"]
    input.replaceText("811620021951")
    app.buttons["barcodeKeyboardDone"].tap()

    app.buttons["barcodeOpenCamera"].tap()
    XCTAssertTrue(app.staticTexts["scanName"].waitForExistence(timeout: 10))
    let serving = app.buttons["scanChipServing"]
    verifyTouchTarget(serving)
    XCTAssertTrue(serving.isSelected, "VoiceOver needs the selected serving basis")
    let more = app.buttons["scanMore"]
    reveal(more, in: app)
    verifyTouchTarget(more)
    XCTAssertEqual(more.label, "Increase quantity")
    let correction = app.buttons["scanResultCorrect"]
    reveal(correction, in: app)
    verifyTouchTarget(correction)
    correction.tap()

    let cancel = app.buttons["personalBarcodeCancel"]
    XCTAssertTrue(cancel.waitForExistence(timeout: 10))
    let code = app.descendants(matching: .any)["personalBarcodeCode"].firstMatch
    XCTAssertTrue(code.exists)
    let displayed = "\(code.label) \(code.value as? String ?? "")"
    XCTAssertTrue(displayed.contains("012345678905"), displayed)
    reveal(app.textFields["personalBarcodeName"], in: app)
    cancel.tap()
    XCTAssertTrue(input.waitForExistence(timeout: 5))
    XCTAssertEqual(input.value as? String, "012345678905")
    let found = app.staticTexts["foundName"]
    reveal(found, in: app)
    XCTAssertEqual(found.label, "Fictional QA food")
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
    let remember = app.buttons["barcodeCorrect"]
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

  private func textSizeArguments(_ largeText: Bool) -> [String] {
    guard largeText else { return [] }
    return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
  }

  @MainActor private func verifyTouchTarget(
    _ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line
  ) {
    XCTAssertTrue(element.exists, file: file, line: line)
    let size = element.frame.size
    let measurement = XCTAttachment(
      string: "\(element.identifier)\t\(size.width)\t\(size.height)")
    measurement.name = "HIG-target-\(element.identifier)"
    measurement.lifetime = .keepAlways
    add(measurement)
    XCTAssertGreaterThanOrEqual(size.width, 44, element.identifier, file: file, line: line)
    XCTAssertGreaterThanOrEqual(size.height, 44, element.identifier, file: file, line: line)
  }

  @MainActor private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    for _ in 0..<10 where !element.isHittable { app.swipeUp() }
    XCTAssertTrue(element.isHittable, "Couldn't reveal \(element.identifier)")
  }
}
