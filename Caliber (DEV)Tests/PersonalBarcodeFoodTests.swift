import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

/// Fictional catalog that records every request, so a test can prove it was never asked.
@MainActor
private final class PersonalBarcodeCatalogFixture: BarcodeService {
  var calls = 0
  var failure: Error? = BarcodeLookupError.notFound
  func lookupFood(barcode: String) async throws -> BarcodeNutritionProduct {
    calls += 1
    if let failure { throw failure }
    return BarcodeNutritionProduct(
      barcode: barcode, name: "Fictional catalog drink", brand: "Fixture",
      calories: 90, proteinGrams: 1, carbGrams: 20, fatGrams: 0,
      basisDescription: "1 bottle", basisGrams: nil,
      sourceURL: URL(string: "https://example.invalid/catalog")!,
      sourceName: "Fixture catalog", attribution: "Fictional")
  }
}

private let upcA = "012345678905"
private let ean13 = "0012345678905"
private let gtin14 = "00012345678905"
private let badCheckDigit = "012345678906"

private let fictionalDraft = PersonalBarcodeFoodDraft(
  name: "Fictional protein shake", servingDescription: "1 bottle (340 ml)",
  calories: "150", protein: "30", carbs: "4", fat: "2.5")

@MainActor
private func memoryContext() throws -> (ModelContainer, ModelContext) {
  let container = try ModelContainer(
    for: PersonalBarcodeFood.self,
    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
  return (container, container.mainContext)
}

@MainActor @Test func personalBarcodeSharesIdentityAcrossGTINFormsAndRejectsBadCheckDigits() throws
{
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let saved = try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: ean13, in: context, locale: Locale(identifier: "en_US"))
  #expect(saved.gtin14 == gtin14 && saved.barcode == upcA)
  for form in [upcA, ean13, gtin14] {
    #expect(PersonalBarcodeFoodStore.find(form, in: context)?.id == saved.id)
  }
  #expect(PersonalBarcodeFoodStore.find(badCheckDigit, in: context) == nil)
  #expect(PersonalBarcodeFoodStore.find("96385074", in: context) == nil)
  #expect(throws: PersonalBarcodeFoodError.invalidBarcode) {
    try PersonalBarcodeFoodStore.save(fictionalDraft, for: badCheckDigit, in: context)
  }
  #expect(throws: PersonalBarcodeFoodError.invalidBarcode) {
    try PersonalBarcodeFoodStore.save(fictionalDraft, for: "12345", in: context)
  }
}

@MainActor @Test func personalBarcodeSavesExactLabelValuesWithoutGuessingMass() throws {
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let food = try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: upcA, in: context, locale: Locale(identifier: "en_US"))
  #expect(food.name == "Fictional protein shake")
  #expect(food.servingDescription == "1 bottle (340 ml)")
  #expect(food.servingGrams == nil)
  #expect(
    [food.calories, food.proteinGrams, food.carbGrams, food.fatGrams] == [150, 30, 4, 2.5])
  let product = food.product
  #expect(product.isPersonal && product.sourceName == "Your saved label")
  #expect(product.barcode == upcA && product.basisGrams == nil)
  // The review gets the label's own serving; a millilitre serving never becomes grams.
  let reference = FoodNutritionReference.barcode(product)
  #expect(reference.basisGrams == nil && reference.totals.calories == 150)

  var withGrams = fictionalDraft
  withGrams.servingGrams = "45.5"
  let replaced = try PersonalBarcodeFoodStore.save(
    withGrams, for: upcA, in: context, locale: Locale(identifier: "en_US"))
  #expect(replaced.servingGrams == 45.5 && replaced.product.basisGrams == 45.5)
}

@MainActor @Test func personalBarcodeRejectsIncompleteOrInvalidLabels() throws {
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let english = Locale(identifier: "en_US")
  var draft = fictionalDraft
  draft.name = "  "
  #expect(throws: PersonalBarcodeFoodError.missingName) { try draft.validated(locale: english) }
  draft = fictionalDraft
  draft.servingDescription = ""
  #expect(throws: PersonalBarcodeFoodError.missingServing) { try draft.validated(locale: english) }
  draft = fictionalDraft
  draft.servingGrams = "0"
  #expect(throws: PersonalBarcodeFoodError.invalidServingGrams) {
    try draft.validated(locale: english)
  }
  for bad in ["", "-1", "abc"] {
    draft = fictionalDraft
    draft.fat = bad
    #expect(throws: PersonalBarcodeFoodError.invalidNutrition) {
      try draft.validated(locale: english)
    }
  }
  // A rejected label stores nothing.
  #expect(throws: PersonalBarcodeFoodError.invalidNutrition) {
    try PersonalBarcodeFoodStore.save(draft, for: upcA, in: context, locale: english)
  }
  #expect(PersonalBarcodeFoodStore.find(upcA, in: context) == nil)
}

@MainActor @Test func personalBarcodeReplacesInPlaceAndRemovesOnlyThatCode() throws {
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let english = Locale(identifier: "en_US")
  let first = try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: upcA, in: context, locale: english)
  var updated = fictionalDraft
  updated.calories = "160"
  let second = try PersonalBarcodeFoodStore.save(
    updated, for: gtin14, in: context, locale: english)
  #expect(first.id == second.id && second.calories == 160)
  #expect(try context.fetchCount(FetchDescriptor<PersonalBarcodeFood>()) == 1)

  let other = "96385074"  // valid EAN-8
  try PersonalBarcodeFoodStore.save(fictionalDraft, for: other, in: context, locale: english)
  #expect(try PersonalBarcodeFoodStore.remove(ean13, in: context))
  #expect(PersonalBarcodeFoodStore.find(upcA, in: context) == nil)
  #expect(PersonalBarcodeFoodStore.find(other, in: context) != nil)
  #expect(try !PersonalBarcodeFoodStore.remove(upcA, in: context))
  #expect(try !PersonalBarcodeFoodStore.remove(badCheckDigit, in: context))
}

@MainActor @Test func personalBarcodeSurvivesRelaunch() throws {
  let folder = FileManager.default.temporaryDirectory
    .appendingPathComponent("Caliber.PersonalBarcode." + UUID().uuidString, isDirectory: true)
  try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: folder) }
  let url = folder.appendingPathComponent("store.sqlite")
  do {
    let container = try ModelContainer(
      for: PersonalBarcodeFood.self, configurations: ModelConfiguration(url: url))
    try PersonalBarcodeFoodStore.save(
      fictionalDraft, for: upcA, in: container.mainContext, locale: Locale(identifier: "en_US"))
  }
  let reopened = try ModelContainer(
    for: PersonalBarcodeFood.self, configurations: ModelConfiguration(url: url))
  defer { withExtendedLifetime(reopened) {} }
  let found = PersonalBarcodeFoodStore.find(ean13, in: reopened.mainContext)
  #expect(found?.name == "Fictional protein shake" && found?.calories == 150)
}

@MainActor @Test func personalBarcodeIsFoundBeforeOfflineAndOnlineCatalogs() async throws {
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let name = "Caliber.PersonalBarcode.Tests." + UUID().uuidString
  let defaults = UserDefaults(suiteName: name)!
  defer { defaults.removePersistentDomain(forName: name) }
  let online = PersonalBarcodeCatalogFixture()
  online.failure = nil
  let offline = PersonalBarcodeCatalogFixture()
  offline.failure = nil
  let model = BarcodeLookupCoordinator(
    service: online, isConfigured: true, preferences: defaults, offlineService: offline)
  model.setPermission(true)
  model.personalLookup = { PersonalBarcodeFoodStore.find($0, in: context)?.product }

  try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: upcA, in: context, locale: Locale(identifier: "en_US"))
  await model.lookup(ean13)
  #expect(model.product?.isPersonal == true)
  #expect(model.product?.name == "Fictional protein shake")
  #expect(model.completedCode == upcA)
  #expect(online.calls == 0 && offline.calls == 0)

  // After removal the normal sources answer again; the saved label no longer shadows them.
  try PersonalBarcodeFoodStore.remove(upcA, in: context)
  await model.lookup(upcA)
  #expect(model.product?.isPersonal == false && offline.calls == 1 && online.calls == 0)
}

@MainActor @Test func barcodeCompletedCodeCoversEveryFinishedLookupOnly() async throws {
  let name = "Caliber.PersonalBarcode.Tests." + UUID().uuidString
  let defaults = UserDefaults(suiteName: name)!
  defer { defaults.removePersistentDomain(forName: name) }
  let online = PersonalBarcodeCatalogFixture()
  let offline = PersonalBarcodeCatalogFixture()
  let model = BarcodeLookupCoordinator(
    service: online, isConfigured: true, preferences: defaults, offlineService: offline)

  // Missing offline and waiting for permission: still a finished lookup, nothing sent online.
  await model.lookup(ean13)
  #expect(model.product == nil && model.message != nil && model.completedCode == upcA)
  #expect(online.calls == 0)

  model.cancel()
  #expect(model.completedCode == nil)

  model.setPermission(true)
  online.failure = BarcodeLookupError.offline
  await model.lookup(upcA)
  #expect(model.completedCode == upcA && online.calls == 1)

  await model.lookup(badCheckDigit)
  #expect(model.completedCode == nil && model.message != nil && online.calls == 1)

  // A wrong match from a catalog is a finished lookup too, so its label can be remembered.
  online.failure = nil
  await model.lookup(upcA)
  #expect(model.product?.isPersonal == false && model.completedCode == upcA)
}

@MainActor @Test func personalBarcodeDraftTakesOnlyValuesTheLabelReaderFound() {
  var draft = fictionalDraft
  draft.servingGrams = "75"
  draft.apply(FoodEntryPrefill(servingDescription: "1 bottle (355 ml)", calories: "", fat: "3"))
  #expect(draft.name == "Fictional protein shake")
  #expect(draft.servingDescription == "1 bottle (355 ml)")
  #expect(draft.servingGrams.isEmpty)
  #expect(draft.calories == "150" && draft.fat == "3")
}

@MainActor @Test func failedPersonalBarcodeUpdateLeavesUnrelatedEditsPending() throws {
  enum Failure: Error { case refused }
  let (container, context) = try memoryContext()
  defer { withExtendedLifetime(container) {} }
  let english = Locale(identifier: "en_US")
  let food = try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: upcA, in: context, locale: english)
  let other = try PersonalBarcodeFoodStore.save(
    fictionalDraft, for: "96385074", in: context, locale: english)
  other.name = "Pending change"
  var replacement = fictionalDraft
  replacement.calories = "200"
  #expect(throws: PersonalBarcodeFoodError.storeFailed) {
    try PersonalBarcodeFoodStore.save(
      replacement, for: upcA, in: context, locale: english,
      persist: { _ in throw Failure.refused })
  }
  #expect(food.calories == 150)
  #expect(other.name == "Pending change")
  try context.save()
  let reader = ModelContext(container)
  #expect(PersonalBarcodeFoodStore.find(upcA, in: reader)?.calories == 150)
  #expect(PersonalBarcodeFoodStore.find("96385074", in: reader)?.name == "Pending change")
}
