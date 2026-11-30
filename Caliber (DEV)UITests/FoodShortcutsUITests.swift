import XCTest

final class FoodShortcutsUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }
  @MainActor private func launch(fixture: Bool = true) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["--progress-ui-testing"] + (fixture ? ["--food-reuse-fixture"] : [])
    app.launch()
    XCTAssertTrue(app.tab("Fuel").waitForExistence(timeout: 20))
    return app
  }
  @MainActor private func reveal(
    _ element: XCUIElement, in app: XCUIApplication, towardTop: Bool = false
  ) {
    for _ in 0..<18 {
      let top =
        app.navigationBars.firstMatch.exists
        ? app.navigationBars.firstMatch.frame.maxY + 8 : 72
      let bottom =
        app.keyboards.firstMatch.exists
        ? app.keyboards.firstMatch.frame.minY - 8
        : (app.otherElements["caliberTabBar"].exists
          ? app.otherElements["caliberTabBar"].frame.minY - 8
          : app.windows.firstMatch.frame.maxY - 24)
      if element.exists && element.isHittable && element.frame.minY >= top
        && element.frame.maxY <= bottom
      {
        return
      }
      let middle = top + max(20, bottom - top) / 2
      // SwiftUI can evict rows outside the viewport. Use the caller's direction
      // until a row exists again instead of scrolling away from an evicted row.
      let scrollDown = element.exists ? element.frame.minY < top : towardTop
      let delta =
        (scrollDown ? 1.0 : -1.0)
        * min(120, max(20, bottom - top) / 3)
      let origin = app.coordinate(withNormalizedOffset: .zero)
      // Keep the gesture in the list content; a left-edge drag can trigger the
      // navigation gesture rather than reveal a lazy result row.
      let scrollX = app.windows.firstMatch.frame.midX
      origin.withOffset(CGVector(dx: scrollX, dy: middle)).press(
        forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: scrollX, dy: middle + delta)))
    }
    XCTAssertTrue(element.isHittable, "Could not reveal \(element.identifier)")
  }
  @MainActor private func replace(_ field: XCUIElement, with text: String) {
    field.replaceText(text)
  }
  @MainActor private func show(_ scope: String, in app: XCUIApplication) {
    let picker = app.buttons["foodSearchScope"]
    for _ in 0..<8 where !picker.isHittable { app.swipeDown() }
    XCTAssertTrue(picker.isHittable)
    let option = app.buttons[scope]
    app.tap(picker, until: option)
    option.tap()
  }
  @MainActor private func snapshot(_ name: String, app: XCUIApplication) {
    // Let the navigation animation settle before collecting its final presentation.
    let settled = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in app.navigationBars.firstMatch.frame.minX < 1 }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 5), .completed)
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  @MainActor func testRecentFavoriteAndFrequentFoodsReuseTheLatestPortion() {
    let app = launch()
    app.openFoodLibrary()
    app.buttons["openFoodSearch"].tap()
    show("Recent", in: app)
    let recent = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "recent-", "Fictional breakfast")
    ).firstMatch
    reveal(recent, in: app)
    XCTAssertTrue(recent.waitForExistence(timeout: 5))
    recent.tap()
    XCTAssertEqual(app.textFields["savedFoodQuantity"].value as? String, "0.5")
    app.buttons["savedFoodFavorite"].tap()
    XCTAssertTrue(app.buttons["savedFoodFavorite"].label.contains("Remove Favorite"))
    app.navigationBars.buttons.element(boundBy: 0).tap()
    show("Favorites", in: app)
    let favorite = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "favorite-", "Fictional breakfast"
      )
    ).firstMatch
    reveal(favorite, in: app)
    XCTAssertTrue(favorite.waitForExistence(timeout: 5))
    favorite.tap()
    let footerOwnsActions = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in !app.otherElements["caliberTabBar"].exists }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [footerOwnsActions], timeout: 5), .completed)
    snapshot("Pushed food review keeps its primary action clear", app: app)
    app.buttons["savedFoodAdd"].tap()
    XCTAssertFalse(app.buttons["savedFoodAdd"].isEnabled)
    app.navigationBars.buttons.element(boundBy: 0).tap()
    show("Frequent", in: app)
    let frequentCount = app.staticTexts["Logged 3 times"]
    reveal(frequentCount, in: app)
    XCTAssertTrue(frequentCount.waitForExistence(timeout: 5))
    snapshot("Recent favorites and repeat-food history", app: app)
    // Selecting an already active custom tab preserves its navigation stack.
    // Return from Search Foods and Food Library through their real Back actions.
    app.navigationBars.buttons.element(boundBy: 0).tap()
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(app.staticTexts["diaryCalories"].waitForExistence(timeout: 5))
    XCTAssertEqual(app.staticTexts["diaryCalories"].label, "200.5 calories")
  }

  @MainActor func testCopyYesterdayLetsYouChooseFoodsAndAddsOnlyOnce() {
    let app = launch()
    app.tab("Fuel").tap()
    XCTAssertEqual(app.staticTexts["diaryCalories"].label, "100.25 calories")
    app.buttons["diaryCopyDay"].tap()
    let total = app.staticTexts["copyCalories"]
    reveal(total, in: app)
    XCTAssertTrue(total.label.contains("500.75"))
    let snack = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@ AND label == %@", "copyFood-", "Fictional snack")
    ).firstMatch
    reveal(snack, in: app)
    snack.tap()
    XCTAssertTrue(total.label.contains("300.75"))
    app.buttons["copyConfirm"].tap()
    XCTAssertFalse(app.buttons["copyConfirm"].isEnabled)
    reveal(app.staticTexts["copySaved"], in: app)
    snapshot("Review and copy a previous day", app: app)
    app.buttons["Done"].tap()
    XCTAssertEqual(app.staticTexts["diaryCalories"].label, "401 calories")
  }

  @MainActor func testSameDayMealRepeatKeepsItsCompletedPreviewStable() {
    let app = launch()
    app.tab("Fuel").tap()
    let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "diaryEntry-"))
      .firstMatch
    reveal(row, in: app)
    row.press(forDuration: 1)
    app.buttons["Repeat This Meal"].tap()
    let total = app.staticTexts["copyCalories"]
    reveal(total, in: app)
    XCTAssertEqual(total.label, "1 food · 100.25 calories")
    app.buttons["copyConfirm"].tap()
    reveal(app.staticTexts["copySaved"], in: app)
    XCTAssertEqual(total.label, "1 food · 100.25 calories")
    XCTAssertFalse(app.buttons["copyConfirm"].isEnabled)
    app.buttons["Done"].tap()
    let calories = app.staticTexts["diaryCalories"]
    reveal(calories, in: app, towardTop: true)
    XCTAssertEqual(calories.label, "200.5 calories")
  }

  @MainActor func testOuncesSourcePortionsAndMacroEditsPreserveSelectedMass() {
    let app = launch(fixture: false)
    app.tab("Fuel").tap()
    let add = app.buttons["diaryAdd-breakfast"]
    reveal(add, in: app)
    add.tap()
    let search = app.searchFields.firstMatch
    XCTAssertTrue(search.waitForExistence(timeout: 5))
    search.tap()
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
    search.typeText("oats rolled\n")
    XCTAssertEqual(search.value as? String, "oats rolled")
    // The searchable List creates the catalog row lazily below the food-entry hub.
    let oats = app.buttons["catalogFood-2346396"]
    reveal(oats, in: app)
    XCTAssertTrue(oats.waitForExistence(timeout: 15))
    oats.tap()
    let favorite = app.buttons["referenceFavorite"]
    XCTAssertTrue(favorite.waitForExistence(timeout: 5))
    favorite.tap()
    XCTAssertTrue(favorite.label.contains("Remove Favorite"))
    app.buttons["referenceUnit"].tap()
    app.buttons["oz"].tap()
    replace(app.textFields["referenceOunces"], with: "4")
    app.buttons["nutritionKeyboardDone"].tap()
    XCTAssertTrue(app.staticTexts["referenceCalories"].label.hasPrefix("429.77"))
    let portionUnit = app.buttons["referenceUnit"]
    let portions = app.buttons["Portions"]
    app.tap(portionUnit, until: portions)
    portions.tap()
    replace(app.textFields["referenceQuantity"], with: "2")
    app.buttons["nutritionKeyboardDone"].tap()
    XCTAssertEqual(app.staticTexts["referenceCalories"].label, "758 calories")
    let adjust = app.switches["Adjust macros for this log"]
    reveal(adjust, in: app)
    adjust.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    let calories = app.textFields["Calories"]
    reveal(calories, in: app)
    // Ensure the macro editor has keyboard focus before replacing its existing value.
    calories.tap()
    replace(calories, with: "800.5")
    app.buttons["nutritionKeyboardDone"].tap()
    reveal(app.buttons["referenceUnit"], in: app, towardTop: true)
    app.buttons["referenceUnit"].tap()
    app.buttons["g"].tap()
    XCTAssertEqual(app.textFields["referenceGrams"].value as? String, "200")
    XCTAssertEqual(app.staticTexts["referenceCalories"].label, "800.5 calories")
    app.buttons["referenceAdd"].tap()
    XCTAssertFalse(app.buttons["referenceAdd"].isEnabled)
    reveal(app.staticTexts["referenceSaved"], in: app)
    XCTAssertTrue(app.staticTexts["referenceSaved"].label.contains("Breakfast"))
    snapshot("Source portion and personal macro review", app: app)
  }

  @MainActor func testExpandedDatabaseOffersExactHouseholdMeasuresAndHistoricalFavorites() {
    let app = launch(fixture: false)
    app.openFoodLibrary()
    app.buttons["openFoodSearch"].tap()
    let search = app.searchFields.firstMatch
    XCTAssertTrue(search.waitForExistence(timeout: 5))
    search.tap()
    search.typeText("rice white long grain enriched cooked\n")
    let rice = app.buttons["catalogFood-168878"]
    reveal(rice, in: app)
    XCTAssertTrue(rice.waitForExistence(timeout: 15))
    XCTAssertTrue(rice.label.contains("2018"))
    rice.tap()
    app.buttons["referenceFavorite"].tap()
    app.buttons["referenceUnit"].tap()
    app.buttons["1 cup"].tap()
    let quantity = app.textFields["referenceQuantity"]
    reveal(quantity, in: app)
    snapshot("Measured serving before quantity editing", app: app)
    replace(quantity, with: "2")
    app.buttons["nutritionKeyboardDone"].tap()
    XCTAssertEqual(app.staticTexts["referenceCalories"].label, "410.8 calories")
    XCTAssertEqual(app.staticTexts["referenceServingWeight"].label, "1 cup = 158 g")
    app.buttons["referenceUnit"].tap()
    app.buttons["g"].tap()
    XCTAssertEqual(app.textFields["referenceGrams"].value as? String, "316")
    XCTAssertEqual(app.staticTexts["referenceCalories"].label, "410.8 calories")
    app.buttons["referenceUnit"].tap()
    app.buttons["1 cup"].tap()
    XCTAssertEqual(app.textFields["referenceQuantity"].value as? String, "2")
    snapshot("Historical USDA food and measured household portion", app: app)
    app.buttons["referenceAdd"].tap()
    XCTAssertFalse(app.buttons["referenceAdd"].isEnabled)
    let saved = app.staticTexts["referenceSaved"]
    reveal(saved, in: app)
    XCTAssertTrue(saved.label.contains("Snack"), saved.label)
    app.navigationBars.buttons.element(boundBy: 0).tap()
    show("Favorites", in: app)
    let favorite = app.buttons["favorite-usda-sr-legacy:168878"]
    reveal(favorite, in: app)
    XCTAssertTrue(favorite.waitForExistence(timeout: 5))
  }
}
