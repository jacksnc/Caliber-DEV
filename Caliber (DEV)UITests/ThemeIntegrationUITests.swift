import XCTest

/// Screenshots and accessibility checks exercise real routes with isolated test data.
final class ThemeIntegrationUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = true }

  @MainActor private func launch(
    theme: String, largeText: Bool = false, showcase: Bool = false, extra: [String] = []
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments =
      [
        "--progress-ui-testing", "--theme-\(theme)", "--barcode-fixture", "--stack-fixture",
      ] + extra
    // Filled, fictional data so screenshots compare with the look book's populated boards.
    if showcase { app.launchArguments.append("--showcase-fixture") }
    if largeText {
      app.launchArguments += [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
      ]
    }
    app.launch()
    XCTAssertTrue(app.tab("Today").waitForExistence(timeout: 20))
    return app
  }

  @MainActor private func capture(_ name: String, app: XCUIApplication) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  @MainActor private func audit(_ app: XCUIApplication, largeText: Bool) throws {
    // Starting at AX5 keeps growing lazy-list rows from disappearing mid-audit.
    // Default-size clipping is checked separately; text growth is measured below.
    let types: XCUIAccessibilityAuditType =
      largeText ? [.dynamicType, .textClipped] : [.textClipped]
    try app.auditRepeatedIssues(for: types)
  }

  @MainActor private func inspect(theme: String, largeText: Bool = false) throws {
    let app = launch(theme: theme, largeText: largeText, showcase: true)
    for tab in ["Today", "Train", "Fuel", "Stack", "Progress"] {
      app.tab(tab).tap()
      XCTAssertTrue(app.screenTitle(tab).waitForExistence(timeout: 5))
      capture("\(theme)-\(tab)-\(largeText ? "AX5" : "default")", app: app)
      try audit(app, largeText: largeText)
    }
    app.openProfile()
    capture("\(theme)-Profile-\(largeText ? "AX5" : "default")", app: app)
    try audit(app, largeText: largeText)
    app.closeProfile()

    app.tab("Fuel").tap()
    app.buttons["openFoodLibrary"].tap()
    app.buttons["Restaurants"].tap()
    XCTAssertTrue(app.navigationBars["Restaurants"].waitForExistence(timeout: 10))
    capture("\(theme)-Restaurants", app: app)
    try audit(app, largeText: largeText)

    let backToFoodLibrary = app.buttons["BackButton"]
    XCTAssertTrue(backToFoodLibrary.waitForExistence(timeout: 10))
    backToFoodLibrary.tap()
    let barcode = app.buttons["openBarcode"]
    XCTAssertTrue(barcode.waitForExistence(timeout: 10))
    barcode.tap()
    let scan = app.buttons["barcodeOpenCamera"]
    XCTAssertTrue(scan.waitForExistence(timeout: 10))
    for _ in 0..<5 where !scan.isHittable { app.swipeUp() }
    scan.tap()
    XCTAssertTrue(app.textFields["barcodeManualInput"].waitForExistence(timeout: 10))
    capture("\(theme)-Scanner", app: app)
    try audit(app, largeText: largeText)
  }

  @MainActor func testOLEDProfileShowsRoundedGoalsAndStackAmountPrompt() {
    let app = launch(theme: "oled", showcase: true, extra: ["--profile-fractional-goals"])
    app.openProfile()
    app.buttons["profileDetails"].tap()
    for (identifier, expected) in [
      ("profileCalories", "2861.8"), ("profileProtein", "159.7"),
      ("profileCarbohydrates", "412.7"), ("profileFat", "63.6"),
    ] {
      let field = app.textFields[identifier]
      reveal(field, app: app)
      XCTAssertTrue(field.isHittable)
      XCTAssertEqual((field.value as? String)?.replacingOccurrences(of: ",", with: "."), expected)
    }
    capture("OLED-Profile-Daily-Goals", app: app)
    app.leaveProfile()
    app.tab("Stack").tap()
    app.buttons["stackAddCompound"].tap()
    let amount = app.textFields["stackAmount"]
    XCTAssertTrue(amount.waitForExistence(timeout: 5))
    XCTAssertEqual(amount.placeholderValue, "Your amount")
    capture("OLED-Stack-Editor", app: app)
  }

  @MainActor func testTodayMealShortcutOpensSelectedMealInBothThemes() {
    for theme in ["graphite", "frost"] {
      let app = launch(theme: theme, showcase: true)
      capture("\(theme)-Today-Bars", app: app)
      let lunch = app.buttons["Log food to Lunch"]
      reveal(lunch, app: app)
      XCTAssertTrue(lunch.isHittable)
      lunch.tap()
      let context = app.staticTexts["foodEntryContextSummary"]
      XCTAssertTrue(context.waitForExistence(timeout: 5))
      XCTAssertTrue(context.label.contains("Lunch"))
      capture("\(theme)-Food-Workspace", app: app)
      app.terminate()
    }
  }

  /// The look book's workout board: a session in progress with ticked and open sets.
  @MainActor func testGraphiteWorkout() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--progress-ui-testing", "--theme-graphite", "--stack-fixture", "--showcase-fixture",
      "--showcase-workout",
    ]
    app.launch()
    XCTAssertTrue(app.tab("Train").waitForExistence(timeout: 20))
    app.tab("Train").tap()
    let resume = app.buttons["resumeWorkout"]
    XCTAssertTrue(resume.waitForExistence(timeout: 5))
    resume.tap()
    XCTAssertTrue(app.screenTitle("ActiveWorkout").waitForExistence(timeout: 5))
    let restTimer = app.buttons["startRestTimer"]
    XCTAssertTrue(restTimer.waitForExistence(timeout: 5))
    restTimer.tap()
    let runningTimer = NSPredicate(format: "label BEGINSWITH %@", "Rest timer, ")
    expectation(for: runningTimer, evaluatedWith: restTimer)
    waitForExpectations(timeout: 3)
    capture("graphite-Workout-default", app: app)
    try audit(app, largeText: false)
  }

  @MainActor func testTodayShowsSeparateLoggingAndCompletedMacroStreaks() throws {
    try inspectTodayStreaks(theme: "graphite", largeText: false)
  }

  @MainActor func testTodayStreaksAtLargestText() throws {
    try inspectTodayStreaks(theme: "frost", largeText: true)
  }

  @MainActor private func inspectTodayStreaks(theme: String, largeText: Bool) throws {
    let app = launch(
      theme: theme, largeText: largeText, showcase: true, extra: ["--showcase-streaks"])
    let settings = app.buttons["todayStreaksSettings"]
    XCTAssertTrue(settings.waitForExistence(timeout: 10))
    let logging = app.descendants(matching: .any)["todayLoggingStreak"].firstMatch
    let macros = app.descendants(matching: .any)["todayMacroStreak"].firstMatch

    // Keep the test repeatable if a preceding QA run was interrupted while opted in.
    settings.tap()
    let toggle = app.switches["todayStreaksToggle"]
    let done = app.buttons["todayStreaksDone"]
    XCTAssertTrue(toggle.waitForExistence(timeout: 5))
    if toggle.value as? String == "1" {
      toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }
    done.tap()
    XCTAssertFalse(logging.exists)
    XCTAssertFalse(macros.exists)

    settings.tap()
    XCTAssertTrue(toggle.waitForExistence(timeout: 5))
    toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    XCTAssertEqual(toggle.value as? String, "1")
    done.tap()
    XCTAssertTrue(logging.waitForExistence(timeout: 5))
    XCTAssertTrue(logging.label.contains("7 days"), logging.label)
    XCTAssertTrue(macros.label.contains("2 days"), macros.label)
    let today = app.descendants(matching: .any)["todayNutritionWeekCurrentDay"].firstMatch
    XCTAssertEqual(today.value as? String, "Food logged")
    capture("\(theme)-Today-Streaks", app: app)
    try audit(app, largeText: largeText)

    reveal(settings, app: app)
    settings.tap()
    XCTAssertTrue(toggle.waitForExistence(timeout: 5))
    toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    done.tap()
    XCTAssertTrue(logging.waitForNonExistence(timeout: 5))
  }

  @MainActor func testProfileMenuAtLargestText() throws {
    let app = launch(theme: "frost", largeText: true, showcase: true)
    app.openProfile()
    capture("Frost-AX5-Profile-Menu", app: app)
    try audit(app, largeText: true)
    let guide = app.buttons["profileWidgetGuide"]
    reveal(guide, app: app)
    XCTAssertTrue(guide.isHittable)
    capture("Frost-AX5-Profile-Widget-Previews", app: app)
    reveal(guide, app: app)
    app.tap(guide, until: app.navigationBars["Widgets"])
    XCTAssertTrue(app.navigationBars["Widgets"].waitForExistence(timeout: 5))
    try audit(app, largeText: true)
    app.leaveProfile()
  }

  @MainActor func testProfileMenuRoutesAndWidgetGuide() throws {
    for theme in ["graphite", "frost", "oled"] {
      let app = launch(theme: theme, showcase: true)
      app.openProfile()
      XCTAssertTrue(app.buttons["profileDetails"].waitForExistence(timeout: 5))
      capture("\(theme)-Profile-Menu", app: app)
      try audit(app, largeText: false)
      let widgetGuide = app.buttons["profileWidgetGuide"]
      reveal(widgetGuide, app: app)
      widgetGuide.tap()
      XCTAssertTrue(app.navigationBars["Widgets"].waitForExistence(timeout: 5))
      capture("\(theme)-Profile-Widgets", app: app)
      app.leaveProfile()
      app.terminate()
    }
  }

  @MainActor func testProgressWeeklyChartsAtLargestText() throws {
    let app = launch(theme: "frost", largeText: true, showcase: true)
    app.tab("Progress").tap()
    for title in ["Calories", "Protein", "Carbs", "Fat"] {
      let heading = app.staticTexts[title].firstMatch
      reveal(heading, app: app)
      XCTAssertTrue(heading.isHittable)
      capture("Frost-AX5-Weekly-\(title)", app: app)
      try audit(app, largeText: true)
    }
  }

  /// Reference-inspired weekly charts render from saved fictional logs in every palette.
  @MainActor func testProgressWeeklyChartsInAllThemes() throws {
    for theme in ["graphite", "frost", "oled"] {
      let app = launch(theme: theme, showcase: true)
      app.tab("Progress").tap()
      let calories = app.descendants(matching: .any)["progressCalories"].firstMatch
      reveal(calories, app: app)
      XCTAssertTrue(calories.exists)
      capture("\(theme)-Weekly-Calories", app: app)
      let macros = app.descendants(matching: .any)["progressMacroWeek"].firstMatch
      reveal(macros, app: app)
      XCTAssertTrue(macros.exists)
      capture("\(theme)-Weekly-Macros", app: app)
      try audit(app, largeText: false)
      app.terminate()
    }
  }

  /// The Today Deck works with named page buttons as well as the panel's horizontal swipe.
  @MainActor func testTodayDeckNamedPagesAndSwipe() throws {
    let app = launch(theme: "graphite", showcase: true)
    XCTAssertTrue(app.descendants(matching: .any)["todayDeck-panel"].waitForExistence(timeout: 10))
    for page in ["fuel", "train", "body", "stack"] {
      XCTAssertTrue(app.buttons["todayDeck-page-\(page)"].exists)
    }
    XCTAssertTrue(app.buttons["todayFuelDetails"].exists)

    for page in ["train", "body", "stack"] {
      let button = app.buttons["todayDeck-page-\(page)"]
      reveal(button, app: app)
      button.tap()
      XCTAssertTrue(button.isSelected, "\(page) should be the selected named page")
    }

    let fuel = app.buttons["todayDeck-page-fuel"]
    reveal(fuel, app: app)
    fuel.tap()
    let panel = app.descendants(matching: .any)["todayDeck-panel"]
    XCTAssertTrue(panel.waitForExistence(timeout: 5))
    panel.swipeLeft()
    XCTAssertTrue(app.buttons["todayDeck-page-train"].isSelected)
    reveal(fuel, app: app)
    fuel.tap()
    app.buttons["todayFuelDetails"].tap()
    XCTAssertTrue(
      app.otherElements["macroMixScore"].waitForExistence(timeout: 5)
        || app.staticTexts["macroMixScore"].exists)
  }

  /// Stack remains absent from the deck when its feature is disabled.
  @MainActor func testTodayDeckHidesDisabledStack() throws {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing", "--theme-graphite"]
    app.launch()
    XCTAssertTrue(app.tab("Today").waitForExistence(timeout: 20))
    XCTAssertTrue(app.buttons["todayDeck-page-fuel"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["todayDeck-page-train"].exists)
    XCTAssertTrue(app.buttons["todayDeck-page-body"].exists)
    XCTAssertFalse(app.buttons["todayDeck-page-stack"].exists)
  }

  /// A focused regression for the scanner header/modes when the system audits AX5.
  @MainActor func testScannerLargestTextLayout() throws {
    let app = launch(theme: "graphite", largeText: true)
    app.tab("Fuel").tap()
    app.buttons["openFoodLibrary"].tap()
    let barcode = app.buttons["openBarcode"]
    XCTAssertTrue(barcode.waitForExistence(timeout: 10))
    barcode.tap()
    app.buttons["barcodeOpenCamera"].tap()
    XCTAssertTrue(app.textFields["barcodeManualInput"].waitForExistence(timeout: 10))
    capture("graphite-Scanner-AX5", app: app)
    try audit(app, largeText: true)
  }

  /// FUEL-10 with a sample proposal: the switch is off until turned on, and each proposed food
  /// is matched to the offline database.
  @MainActor func testGraphitePhotoEstimate() throws {
    let app = launch(theme: "graphite", showcase: true, extra: ["--photo-fixture"])
    app.buttons["quickLog"].tap()
    app.buttons["quickLog-food"].tap()
    let photo = app.buttons["openPhotoEstimate"]
    XCTAssertTrue(photo.waitForExistence(timeout: 10))
    reveal(photo, app: app)
    photo.tap()
    let enabled = app.switches["photoEstimatesEnabled"]
    XCTAssertTrue(enabled.waitForExistence(timeout: 10))
    XCTAssertEqual(enabled.value as? String, "0")
    enabled.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    let sample = app.buttons["photoUseSample"]
    XCTAssertTrue(sample.waitForExistence(timeout: 10))
    sample.tap()
    XCTAssertTrue(app.descendants(matching: .any)["photoResults"].waitForExistence(timeout: 15))
    capture("graphite-PhotoEstimate", app: app)
    try audit(app, largeText: false)
  }

  /// The camera's mode switcher opens the label scanner in place of the barcode camera.
  @MainActor func testScannerModeSwitcherOpensLabelScan() throws {
    let app = launch(theme: "graphite")
    app.buttons["quickLog"].tap()
    app.buttons["quickLog-food"].tap()
    let barcode = app.buttons["openBarcode"]
    XCTAssertTrue(barcode.waitForExistence(timeout: 10))
    reveal(barcode, app: app)
    barcode.tap()
    let scan = app.buttons["barcodeOpenCamera"]
    XCTAssertTrue(scan.waitForExistence(timeout: 10))
    scan.tap()
    let label = app.buttons["captureMode-label"]
    XCTAssertTrue(label.waitForExistence(timeout: 10))
    capture("graphite-ScannerModes", app: app)
    label.tap()
    XCTAssertTrue(app.buttons["labelChoosePhoto"].waitForExistence(timeout: 10))
  }

  /// A typed list matched item by item against the offline libraries.
  @MainActor func testGraphiteSmartSearch() throws {
    let app = launch(theme: "graphite", showcase: true)
    app.buttons["quickLog"].tap()
    app.buttons["quickLog-food"].tap()
    let search = app.searchFields.firstMatch
    XCTAssertTrue(search.waitForExistence(timeout: 10))
    search.tap()
    search.typeText("2 eggs, a banana\n")
    let banana = app.descendants(matching: .any)["listMatch-banana"]
    // The typed-list section is below the search shortcuts and is lazy in a compact viewport.
    for _ in 0..<16 where !banana.exists {
      let list = app.collectionViews["foodSearchScreen"]
      let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
      start.press(
        forDuration: 0.05,
        thenDragTo: list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
      _ = banana.waitForExistence(timeout: 1)
    }
    XCTAssertTrue(banana.waitForExistence(timeout: 15))
    capture("graphite-SmartSearch", app: app)
    try audit(app, largeText: false)
  }

  /// A nutrition label read into the manual form. The sample text stands in for the photo,
  /// which a simulator cannot take.
  @MainActor func testGraphiteLabelScan() throws {
    let app = launch(theme: "graphite", showcase: true, extra: ["--label-fixture"])
    app.buttons["quickLog"].tap()
    app.buttons["quickLog-food"].tap()
    let label = app.buttons["openLabelScan"]
    XCTAssertTrue(label.waitForExistence(timeout: 10))
    reveal(label, app: app)
    label.tap()
    let sample = app.buttons["labelUseSample"]
    XCTAssertTrue(sample.waitForExistence(timeout: 10))
    sample.tap()
    let use = app.buttons["labelUseValues"]
    XCTAssertTrue(use.waitForExistence(timeout: 10))
    capture("graphite-LabelScan", app: app)
    try audit(app, largeText: false)
    reveal(use, app: app)
    use.tap()
    let calories = app.textFields["Calories"]
    XCTAssertTrue(calories.waitForExistence(timeout: 10))
    XCTAssertEqual(calories.value as? String, "230")
  }

  /// The in-camera result sheet and editable review, using an isolated fictional barcode.
  @MainActor private func inspectScanResult(theme: String, largeText: Bool = false) throws {
    let app = launch(
      theme: theme, largeText: largeText, showcase: true,
      extra: ["--scanner-result-fixture"])
    app.buttons["quickLog"].tap()
    app.buttons["quickLog-food"].tap()
    let barcode = app.buttons["openBarcode"]
    XCTAssertTrue(barcode.waitForExistence(timeout: 10))
    reveal(barcode, app: app)
    barcode.tap()
    let scan = app.buttons["barcodeOpenCamera"]
    XCTAssertTrue(scan.waitForExistence(timeout: 10))
    reveal(scan, app: app)
    scan.tap()
    let sheet = app.descendants(matching: .any)["scanResultSheet"]
    XCTAssertTrue(sheet.waitForExistence(timeout: 10))
    let name = app.staticTexts["scanName"]
    XCTAssertTrue(name.waitForExistence(timeout: 10))
    XCTAssertTrue(app.otherElements["scanWarning"].exists || app.staticTexts["scanWarning"].exists)
    capture("\(theme)-ScanResult-\(largeText ? "AX5" : "default")", app: app)
    // The system clipping audit treats off-viewport children of a scrollable sheet as clipped.
    // The camera route and full-screen surfaces are audited in inspect(); this flow verifies
    // the sheet's named controls by interacting with them at each tested text size.

    let hundredGrams = app.buttons["scanChip100g"]
    reveal(hundredGrams, app: app)
    hundredGrams.tap()
    let energy = app.descendants(matching: .any)["scanTile-energy"]
    XCTAssertTrue(energy.label.contains("400"))
    let more = app.buttons["scanMore"]
    reveal(more, app: app)
    more.tap()
    let quantity = app.descendants(matching: .any)["scanQuantity"].firstMatch
    XCTAssertEqual(quantity.value as? String, "200 g")
    let review = app.buttons["scanResultReview"]
    reveal(review, app: app)
    review.tap()
    XCTAssertTrue(app.staticTexts["referenceFoodName"].waitForExistence(timeout: 10))
    reveal(app.textFields["referenceGrams"], app: app)
    XCTAssertEqual(app.textFields["referenceGrams"].value as? String, "200")
  }

  @MainActor func testGraphiteScanResult() throws {
    try inspectScanResult(theme: "graphite")
  }

  @MainActor func testFrostScanResult() throws {
    try inspectScanResult(theme: "frost")
  }

  @MainActor func testGraphiteScanResultLargestText() throws {
    try inspectScanResult(theme: "graphite", largeText: true)
  }

  @MainActor func testFrostScanResultLargestText() throws {
    try inspectScanResult(theme: "frost", largeText: true)
  }

  @MainActor private func reveal(
    _ element: XCUIElement, app: XCUIApplication, towardTop: Bool = false
  ) {
    for _ in 0..<8 where !element.isHittable {
      let foodSearch = app.collectionViews["foodSearchScreen"]
      let collection = foodSearch.exists ? foodSearch : app.collectionViews.firstMatch
      let scroll = collection.exists ? collection : app.scrollViews.firstMatch
      let startY: CGFloat = towardTop ? 0.25 : 0.8
      let endY: CGFloat = towardTop ? 0.8 : 0.25
      let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
      start.press(
        forDuration: 0.05,
        thenDragTo: scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY)))
    }
    XCTAssertTrue(element.isHittable)
  }

  /// Verify the text reported by the normal-size lazy-list audit really grows.
  /// This compares fresh launches, independent of the system audit's resizing.
  @MainActor func testTextGrowthAcrossSizes() {
    var heights: [[CGFloat]] = []
    for largeText in [false, true] {
      let app = launch(theme: "graphite", largeText: largeText)
      app.tab("Progress").tap()
      let progress = app.staticTexts[
        "Keep daily photos, weigh-ins, and notes together. Add any combination that works for you."]
      reveal(progress, app: app)
      let progressHeight = progress.frame.height
      capture("growth-Progress-\(largeText ? "AX5" : "default")", app: app)
      app.openProfile()
      let profile = app.staticTexts[
        "These values stay on this device and are used only to make a starting estimate."]
      reveal(profile, app: app)
      let profileHeight = profile.frame.height
      capture("growth-Profile-\(largeText ? "AX5" : "default")", app: app)
      app.closeProfile()
      app.tab("Fuel").tap()
      app.buttons["openFoodLibrary"].tap()
      app.buttons["Restaurants"].tap()
      let restaurant = app.staticTexts[
        "Sample menus for now. These are not complete, verified restaurant menus."]
      reveal(restaurant, app: app)
      heights.append([progressHeight, profileHeight, restaurant.frame.height])
      capture("growth-Restaurants-\(largeText ? "AX5" : "default")", app: app)
      app.terminate()
    }
    for (index, name) in ["Progress", "Profile", "Restaurants"].enumerated() {
      XCTAssertGreaterThan(
        heights[1][index], heights[0][index] * 1.4,
        "\(name) text must grow at AX5: \(heights[0][index]) → \(heights[1][index])")
      print("TEXT GROWTH \(name): \(heights[0][index]) → \(heights[1][index])")
    }
  }

  /// Not a pass/fail check: prints how many clipped-text issues Today reports with and
  /// without the tab labels, to locate the issues the audit reports without an element.
  @MainActor func testClippedTextDiagnostic() {
    for iconsOnly in [false, true] {
      let app = XCUIApplication()
      app.launchArguments =
        ["--progress-ui-testing", "--theme-graphite", "--stack-fixture"]
        + (iconsOnly ? ["--tab-bar-icons-only"] : [])
      app.launch()
      XCTAssertTrue(app.tab("Today").waitForExistence(timeout: 20))
      var count = 0
      try? app.performAccessibilityAudit(for: [.textClipped]) { _ in
        count += 1
        return true
      }
      print("DIAGNOSTIC clipped iconsOnly=\(iconsOnly) count=\(count)")
      app.terminate()
    }
  }

  @MainActor func testGraphiteScreens() throws { try inspect(theme: "graphite") }
  @MainActor func testFrostScreens() throws { try inspect(theme: "frost") }
  @MainActor func testLargestTextScreens() throws {
    try inspect(theme: "graphite", largeText: true)
  }
  @MainActor func testFrostLargestTextScreens() throws {
    try inspect(theme: "frost", largeText: true)
  }
}
