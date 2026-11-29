import SwiftData
import SwiftUI

/// Assemble a restaurant meal, adjust ingredient portions, then save an
/// editable nutrition snapshot without changing the restaurant's menu.
struct BuildYourOwnView: View {
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var modelContext
  let template: BuildableItemTemplate

  @State private var viewModel: BuildYourOwnViewModel
  @State private var quantity = "1"
  @State private var mealType: MealType = .lunch
  @State private var date: Date = .now
  @State private var didJustSave = false
  @State private var saveError: String?
  @State private var isCustomizingMacros = false
  @State private var editedCalories = ""
  @State private var editedProtein = ""
  @State private var editedCarbs = ""
  @State private var editedFat = ""
  /// The saved order this screen updates. Builder edits stay a draft here
  /// until the user saves; logging never changes the order.
  @State private var activeOrder: SavedRestaurantOrder?
  @State private var review: SavedRestaurantOrderReview?
  @State private var hasReviewedChanges = false
  @State private var didFormatRestoredAmounts = false
  @State private var isNamingOrder = false
  @State private var savesAsNewOrder = true
  @State private var orderName = ""
  @State private var orderStatus: String?
  @State private var orderError: String?

  /// - Parameter order: A saved order to reopen. Meal and date still come
  ///   from the caller, so My Meals keeps its destination and selected day.
  init(
    template: BuildableItemTemplate, mealType: MealType = .lunch, date: Date = .now,
    restoring order: SavedRestaurantOrder? = nil
  ) {
    self.template = template
    _mealType = State(initialValue: mealType)
    _date = State(initialValue: date)
    let model = BuildYourOwnViewModel(template: template)
    if let order {
      let review = model.restore(order)
      _activeOrder = State(initialValue: order)
      _review = State(initialValue: review)
      // Formatted again with the screen's locale when it appears.
      _quantity = State(initialValue: NutritionInput.format(review.quantity))
      if let custom = review.customTotals {
        // Set before the screen appears so the adjustment section does not
        // treat this as a new toggle and reset it to menu values.
        _isCustomizingMacros = State(initialValue: true)
        _editedCalories = State(initialValue: NutritionInput.format(custom.calories))
        _editedProtein = State(initialValue: NutritionInput.format(custom.protein))
        _editedCarbs = State(initialValue: NutritionInput.format(custom.carbs))
        _editedFat = State(initialValue: NutritionInput.format(custom.fat))
      }
    }
    _viewModel = State(initialValue: model)
  }

  private var needsReviewAcknowledgement: Bool {
    review?.needsReview == true && !hasReviewedChanges
  }

  private var perItemTotals: MacroTotals? {
    if isCustomizingMacros {
      return NutritionInput.totals(
        calories: editedCalories, protein: editedProtein,
        carbs: editedCarbs, fat: editedFat, locale: locale)
    }
    return viewModel.totals.isValid ? viewModel.totals : nil
  }

  private var diaryTotals: MacroTotals? {
    guard let perItemTotals, let quantity = NutritionInput.quantity(quantity, locale: locale) else {
      return nil
    }
    let total = perItemTotals.scaled(by: quantity)
    return total.isValid ? total : nil
  }

  private var canAdd: Bool {
    viewModel.canAdd && diaryTotals != nil && !didJustSave && !needsReviewAcknowledgement
  }

  private var canSaveOrder: Bool {
    viewModel.canAdd && diaryTotals != nil && !needsReviewAcknowledgement
  }

  var body: some View {
    Form {
      Group {
        reviewSection

        Section {
          if let totals = diaryTotals {
            Text("\(NutritionInput.format(totals.calories, locale: locale)) calories")
              .accessibilityIdentifier("builderCalories")
              .font(.headline)
            Text(
              "Protein \(NutritionInput.format(totals.protein, locale: locale))g · Carbs \(NutritionInput.format(totals.carbs, locale: locale))g · Fat \(NutritionInput.format(totals.fat, locale: locale))g"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
          } else {
            Text("Enter valid nutrition and a quantity greater than zero to see the total.")
              .foregroundStyle(.secondary)
          }
        } header: {
          Text("Diary Total")
        } footer: {
          Text(
            "Includes quantity and any macro adjustment. Swipe left on eligible proteins for Double or Regular. Tap an optional ingredient again to remove it."
          )
        }

        if viewModel.canAdd && !needsReviewAcknowledgement && !didJustSave {
          PortionImpactSection(portion: diaryTotals, date: date)
        }

        ForEach(viewModel.orderedCategories) { category in categorySection(category) }

        MacroOverrideSection(
          itemName: template.name,
          baseTotals: viewModel.totals,
          basisLabel: "per item",
          savesWithOrder: true,
          isEditing: $isCustomizingMacros,
          calories: $editedCalories,
          protein: $editedProtein,
          carbs: $editedCarbs,
          fat: $editedFat
        )

        Section {
          LabeledContent("Quantity") {
            TextField("1", text: $quantity)
              .keyboardType(.decimalPad)
              .multilineTextAlignment(.trailing)
              .accessibilityLabel("Quantity")
          }
          Picker("Meal", selection: $mealType) {
            ForEach(MealType.allCases) { meal in
              Text(meal.displayName).tag(meal)
            }
          }
          DatePicker("Date", selection: $date, displayedComponents: .date)
        } header: {
          Text("Add to Diary")
        } footer: {
          Text(
            "Macro adjustments are for one assembled item; quantity multiplies them. Changing ingredients resets the adjustment."
          )
        }

        if !viewModel.missingRequiredCategories.isEmpty {
          Section {
            Text(
              "Choose an option for: \(viewModel.missingRequiredCategories.map(\.name).joined(separator: ", "))."
            )
            .foregroundStyle(.secondary)
          }
        }

        if diaryTotals == nil {
          Section {
            Text(
              "Use numbers of zero or greater for calories and macros, and a quantity greater than zero."
            )
            .foregroundStyle(.red)
          }
        }

        if let saveError {
          Section { Text(saveError).foregroundStyle(.red) }
        }

        if didJustSave {
          Section {
            Label("Added to \(mealType.displayName)", systemImage: "checkmark.circle.fill")
              .foregroundStyle(.green)
          }
        }

        savedOrderSection
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(template.name)
    .toolbar {
      ToolbarItem(placement: .confirmationAction) {
        Button("Add to Diary", action: save)
          .disabled(!canAdd)
      }
    }
    .onAppear(perform: formatRestoredAmounts)
    .alert(orderAlertTitle, isPresented: $isNamingOrder) {
      TextField("Order name", text: $orderName)
        .accessibilityIdentifier("restaurantOrderName")
      Button("Save", action: saveOrder)
      Button("Cancel", role: .cancel) {}
    } message: {
      Text(
        "Keeps these choices, portions, quantity and any macro adjustment for next time. Nothing is added to your diary."
      )
    }
    .onChange(of: quantity) { _, _ in resetSaveStatus() }
    .onChange(of: mealType) { _, _ in resetSaveStatus() }
    .onChange(of: date) { _, _ in resetSaveStatus() }
    .onChange(of: isCustomizingMacros) { _, _ in resetSaveStatus() }
    .onChange(of: [editedCalories, editedProtein, editedCarbs, editedFat]) { _, _ in
      resetSaveStatus()
    }
  }

  private func optionRow(_ option: BuildComponentOption, in category: BuildComponentCategory)
    -> some View
  {
    let isDoubled = viewModel.multiplier(for: option) == 2
    let isSelected = viewModel.isSelected(option, in: category)
    return Button {
      if viewModel.toggle(option, in: category) { ingredientsChanged() }
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text(option.name).foregroundStyle(.primary)
          Text(
            "\(NutritionInput.format(option.calories * viewModel.multiplier(for: option), locale: locale)) cal"
          )
          .font(.caption)
          .foregroundStyle(.secondary)
        }
        Spacer()
        if isDoubled {
          Text("Double").font(.caption.bold()).foregroundStyle(.orange)
        }
        if isSelected {
          Image(systemName: "checkmark").foregroundStyle(.tint)
        }
      }
    }
    .accessibilityIdentifier("ingredient-\(option.name)")
    .accessibilityValue(
      isSelected
        ? (isDoubled ? "Selected, double portion" : "Selected, regular portion") : "Not selected"
    )
    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
      if viewModel.allowsDouble(for: option, in: category) {
        Button {
          viewModel.toggleDouble(option, in: category)
          ingredientsChanged()
        } label: {
          Label(isDoubled ? "Regular" : "Double", systemImage: isDoubled ? "1.circle" : "2.circle")
        }
        .tint(.orange)
        .accessibilityIdentifier("portion-\(option.name)")
      }
    }
  }

  private func ingredientsChanged() {
    // An override belongs to the previous recipe. Recalculate when the
    // user changes ingredients; they can adjust the new recipe afterward.
    isCustomizingMacros = false
    resetSaveStatus()
  }

  private func resetSaveStatus() {
    didJustSave = false
    saveError = nil
    orderStatus = nil
    orderError = nil
  }

  // MARK: Saved orders

  @ViewBuilder private var reviewSection: some View {
    if let review, review.needsReview {
      Section {
        ForEach(Array(review.issues.enumerated()), id: \.offset) { _, issue in
          Label(issue.message(locale: locale), systemImage: "exclamationmark.triangle")
        }
        if !hasReviewedChanges {
          Button("I've Reviewed These Changes") { hasReviewedChanges = true }
            .frame(minHeight: 48)
            .accessibilityIdentifier("restaurantOrderReviewed")
        }
      } header: {
        Text("Review \(activeOrder?.name ?? template.name)")
      } footer: {
        Text(
          hasReviewedChanges
            ? "Save changes to keep the updated choices for next time."
            : "The menu changed since this order was saved. Check the choices below before logging or saving."
        )
      }
    }
  }

  @ViewBuilder private var savedOrderSection: some View {
    Section {
      if let activeOrder {
        Button("Save Changes to Order") { beginNamingOrder(asNew: false) }
          .disabled(!canSaveOrder)
          .frame(minHeight: 48)
          .accessibilityIdentifier("restaurantOrderUpdate")
        Button("Save as New Order") { beginNamingOrder(asNew: true) }
          .disabled(!canSaveOrder)
          .frame(minHeight: 48)
          .accessibilityIdentifier("restaurantOrderSaveNew")
          .accessibilityHint("Keeps \(activeOrder.name) unchanged.")
      } else {
        Button("Save as Order") { beginNamingOrder(asNew: true) }
          .disabled(!canSaveOrder)
          .frame(minHeight: 48)
          .accessibilityIdentifier("restaurantOrderSave")
      }
      if let orderStatus {
        Label(orderStatus, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
      }
      if let orderError {
        Text(orderError).foregroundStyle(.red)
      }
    } header: {
      Text(activeOrder.map { "Saved Order: \($0.name)" } ?? "Saved Order")
    } footer: {
      Text(
        "Reopen saved orders from My Meals. Saving doesn't log food, and changing or removing an order never changes past diary entries."
      )
    }
  }

  /// Text fields were filled in `init`, before the environment locale is known.
  private func formatRestoredAmounts() {
    guard !didFormatRestoredAmounts else { return }
    didFormatRestoredAmounts = true
    guard let review else { return }
    quantity = NutritionInput.format(review.quantity, locale: locale)
    if isCustomizingMacros, let custom = review.customTotals {
      editedCalories = NutritionInput.format(custom.calories, locale: locale)
      editedProtein = NutritionInput.format(custom.protein, locale: locale)
      editedCarbs = NutritionInput.format(custom.carbs, locale: locale)
      editedFat = NutritionInput.format(custom.fat, locale: locale)
    }
  }

  private var orderAlertTitle: String {
    savesAsNewOrder ? "Save Order" : "Save Changes to Order"
  }

  private func beginNamingOrder(asNew: Bool) {
    savesAsNewOrder = asNew || activeOrder == nil
    let restaurantPrefix = template.restaurant.map { "\($0.name) " } ?? ""
    orderName = activeOrder?.name ?? "\(restaurantPrefix)\(template.name)"
    isNamingOrder = true
  }

  private func orderDraft(named name: String) -> SavedRestaurantOrderDraft? {
    guard let totals = perItemTotals,
      let quantity = NutritionInput.quantity(quantity, locale: locale)
    else { return nil }
    return SavedRestaurantOrderDraft(
      name: name, templateID: template.id, templateName: template.name,
      restaurantName: template.restaurant?.name, quantity: quantity,
      selections: viewModel.orderSelections,
      // Only a macro adjustment the user turned on is kept.
      customTotals: isCustomizingMacros ? totals : nil)
  }

  private func saveOrder() {
    guard canSaveOrder, let draft = orderDraft(named: orderName) else {
      orderError = "Finish the required choices and use valid amounts before saving the order."
      return
    }
    do {
      let saved: SavedRestaurantOrder
      if let activeOrder, !savesAsNewOrder {
        try SavedRestaurantOrderEditor.update(activeOrder, with: draft, in: modelContext)
        saved = activeOrder
      } else {
        saved = try SavedRestaurantOrderEditor.create(draft, in: modelContext)
      }
      activeOrder = saved
      // The saved snapshot now matches this menu, so the review is done.
      review = nil
      hasReviewedChanges = false
      orderError = nil
      orderStatus = "Saved “\(saved.name)”"
    } catch {
      orderStatus = nil
      orderError = error.localizedDescription
    }
  }

  private func save() {
    guard canAdd, let totals = perItemTotals,
      let quantity = NutritionInput.quantity(quantity, locale: locale)
    else { return }
    let nameSuffix = viewModel.selectedOptions.map { option in
      viewModel.doubledOptionIDs.contains(option.id) ? "\(option.name) ×2" : option.name
    }.joined(separator: ", ")
    let restaurantPrefix = template.restaurant.map { "\($0.name) — " } ?? ""
    let editSuffix = isCustomizingMacros ? " (edited)" : ""

    // Each log gets its own FoodItem, so editing it never changes the menu.
    let food = FoodItem(
      name: "\(restaurantPrefix)\(template.name) (\(nameSuffix))\(editSuffix)",
      calories: totals.calories,
      proteinGrams: totals.protein,
      carbGrams: totals.carbs,
      fatGrams: totals.fat,
      servingDescription: "1 item",
      sourceType: .restaurantMenuItem
    )
    let entry = DiaryEntry(date: date, mealType: mealType, foodItem: food, quantity: quantity)
    modelContext.insert(food)
    modelContext.insert(entry)
    do {
      try modelContext.save()
      didJustSave = true
      saveError = nil
    } catch {
      // Remove just this attempted log; other unsaved app work is kept.
      modelContext.delete(entry)
      modelContext.delete(food)
      saveError = "Couldn't add this meal to your diary. Please try again."
    }
  }

  // Built in its own function: inline, Xcode 16.4 cannot type-check this list and
  // reports a misleading ChartContentBuilder error (D108).
  @ViewBuilder private func categorySection(_ category: BuildComponentCategory) -> some View {
    Section {
      ForEach(category.options) { option in
        optionRow(option, in: category)
      }
    } header: {
      Text(category.name + (category.isRequired ? " (required)" : " (optional)"))
    }
  }
}

#Preview {
  let template = BuildableItemTemplate(name: "Build Your Own Entrée")
  let base = BuildComponentCategory(
    name: "Entrée", selectionType: .single, isRequired: true, sortOrder: 0)
  base.options = [BuildComponentOption(name: "Bowl", calories: 0, protein: 0, carbs: 0, fat: 0)]
  let protein = BuildComponentCategory(
    name: "Protein", selectionType: .single, isRequired: false, sortOrder: 1)
  protein.options = [
    BuildComponentOption(
      name: "Chicken", calories: 180, protein: 32, carbs: 1, fat: 7, supportsDouble: true),
    BuildComponentOption(
      name: "Steak", calories: 150, protein: 21, carbs: 1, fat: 6, supportsDouble: true),
  ]
  template.categories = [base, protein]

  let runtime = FoundationRuntime(previewing: true)
  return NavigationStack { BuildYourOwnView(template: template) }
    .environmentObject(runtime)
    .environmentObject(runtime.healthEnergy)
    .modelContainer(
      for: [FoodItem.self, DiaryEntry.self, UserProfile.self, SavedRestaurantOrder.self],
      inMemory: true)
}
