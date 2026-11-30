import HeliosDesign
import SwiftData
import SwiftUI

/// Reusable personal recipes and meals. Source ingredients and logged portions
/// are independent snapshots, so editing a recipe cannot rewrite the diary.
struct MyMealsView: View {
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var context
  @Query(sort: \SavedMeal.name) private var savedMeals: [SavedMeal]
  @Query(sort: \SavedRestaurantOrder.name) private var restaurantOrders: [SavedRestaurantOrder]
  let mealType: MealType
  let date: Date
  @State private var creating = false
  @State private var editing: SavedMeal?
  @State private var deleting: SavedMeal?
  @State private var deletingOrder: SavedRestaurantOrder?
  @State private var startingBatch: SavedMeal?
  // Batches keep their own frozen copy, so they stay reachable after recipe deletion.
  @Query(filter: #Predicate<CookedRecipeBatch> { $0.finishedAt == nil })
  private var activeBatches: [CookedRecipeBatch]
  @Query private var allBatches: [CookedRecipeBatch]
  @State private var quickReviewTarget: FoodEntryPass2QuickReviewTarget?
  @State private var error: String?

  init(mealType: MealType = .lunch, date: Date = .now) {
    self.mealType = mealType
    self.date = date
  }

  var body: some View {
    List {
      Group {
        if !allBatches.isEmpty {
          NavigationLink {
            CookedRecipeBatchesView(mealType: mealType, date: date)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Label("Cooked Batches", systemImage: "scalemass")
              Text("\(activeBatches.count) active")
                .font(.footnote).foregroundStyle(.secondary)
            }.frame(minHeight: 48)
          }
          .accessibilityIdentifier("myMealsCookedBatches")
        }
        if savedMeals.isEmpty {
          ContentUnavailableView {
            Label("No Saved Recipes or Meals", systemImage: "square.stack.3d.up")
          } description: {
            Text("Combine ingredients once to log measured batch servings or cooked grams.")
          } actions: {
            Button("New Recipe or Meal") { creating = true }
              .buttonStyle(.heliosPrimary)
              .accessibilityIdentifier("myMealsEmptyCreate")
          }
        }
        ForEach(savedMeals) { meal in
          HStack(spacing: HeliosTokens.space(2)) {
            NavigationLink {
              SavedMealDetailView(meal: meal, mealType: mealType, date: date)
            } label: {
              VStack(alignment: .leading, spacing: 4) {
                Text(meal.name)
                if let batch = try? RecipeEditor.batch(for: meal),
                  let serving = try? batch.portion(amount: 1, unit: .servings)
                {
                  Text(
                    "\(NutritionInput.format(serving.calories, locale: locale)) cal per serving · \(NutritionInput.format(meal.servings, locale: locale)) servings"
                  )
                  .font(.footnote).foregroundStyle(.secondary)
                } else {
                  Text("Needs ingredient review").font(.footnote)
                }
              }.frame(minHeight: 48)
            }.accessibilityIdentifier("savedRecipe-" + meal.name)

            FoodEntryPass2QuickReviewButton(
              foodName: meal.name,
              identifier: "foodEntryQuickReview-meal-\(meal.id.uuidString)"
            ) {
              quickReviewTarget = .savedMeal(meal)
            }
          }
          .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) { deleting = meal }
            Button("Edit") { editing = meal }.tint(.blue)
          }
          .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("Start Batch") { startingBatch = meal }.tint(.green)
          }
          .contextMenu {
            Button("Start Cooked Batch", systemImage: "scalemass") { startingBatch = meal }
          }
        }

        restaurantOrdersSection
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle("My Meals")
    .toolbar(.visible, for: .navigationBar)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          creating = true
        } label: {
          Label("Create Recipe or Meal", systemImage: "plus")
        }
        .accessibilityIdentifier("createRecipe")
      }
    }
    .sheet(isPresented: $creating) { RecipeEditorView() }
    .sheet(item: $editing) { RecipeEditorView(meal: $0) }
    .sheet(item: $startingBatch) { meal in
      StartCookedBatchView(meal: meal)
        .defersExternalWidgetNavigation()
    }
    .sheet(item: $quickReviewTarget) { target in
      FoodEntryPass2QuickReviewSheet(target: target, mealType: mealType, date: date)
    }
    .confirmationDialog(
      "Delete saved recipe or meal?",
      isPresented: Binding(
        get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible
    ) {
      Button("Delete Saved Meal", role: .destructive) {
        guard let deleting else { return }
        do { try RecipeEditor.delete(meal: deleting, in: context) } catch {
          self.error = error.localizedDescription
        }
        self.deleting = nil
      }
    } message: {
      Text("Foods already logged in your diary and cooked batches stay unchanged.")
    }
    .confirmationDialog(
      "Remove saved order?",
      isPresented: Binding(
        get: { deletingOrder != nil }, set: { if !$0 { deletingOrder = nil } }),
      titleVisibility: .visible
    ) {
      Button("Remove Saved Order", role: .destructive) {
        guard let deletingOrder else { return }
        do { try SavedRestaurantOrderEditor.delete(deletingOrder, in: context) } catch {
          self.error = error.localizedDescription
        }
        self.deletingOrder = nil
      }
    } message: {
      Text("Meals already logged in your diary stay unchanged.")
    }
    .alert(
      "Couldn't Update Meal",
      isPresented: Binding(
        get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK", role: .cancel) { error = nil }
    } message: {
      Text(error ?? "Please try again.")
    }
  }

  // Built in its own property so the list stays quick for the compiler to check.
  @ViewBuilder private var restaurantOrdersSection: some View {
    if !restaurantOrders.isEmpty {
      Section {
        ForEach(restaurantOrders) { order in
          NavigationLink {
            SavedRestaurantOrderDestination(order: order, mealType: mealType, date: date)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text(order.name)
              Text(subtitle(for: order))
                .font(.footnote).foregroundStyle(.secondary)
            }.frame(minHeight: 48)
          }
          .accessibilityIdentifier("savedRestaurantOrder-" + order.name)
          .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Remove", role: .destructive) { deletingOrder = order }
          }
        }
      } header: {
        Text("Saved Restaurant Orders")
      } footer: {
        Text(
          "Opens the builder with your saved choices. Swap anything before logging; save changes only if you want them next time."
        )
      }
    }
  }

  private func subtitle(for order: SavedRestaurantOrder) -> String {
    var parts = [order.restaurantName, order.templateName].compactMap { $0 }
    if order.quantity != 1 {
      parts.append("× \(NutritionInput.format(order.quantity, locale: locale))")
    }
    let summary = order.selectionSummary
    return [parts.joined(separator: " · "), summary].filter { !$0.isEmpty }
      .joined(separator: "\n")
  }
}

/// Finds the order's builder by its stored ID. A removed builder shows what
/// was saved and offers removal instead of guessing at a replacement menu.
private struct SavedRestaurantOrderDestination: View {
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  @Query private var templates: [BuildableItemTemplate]
  let order: SavedRestaurantOrder
  let mealType: MealType
  let date: Date
  @State private var confirmingRemoval = false
  @State private var isRemoved = false
  @State private var error: String?

  init(order: SavedRestaurantOrder, mealType: MealType, date: Date) {
    self.order = order
    self.mealType = mealType
    self.date = date
    let templateID = order.templateID
    _templates = Query(filter: #Predicate<BuildableItemTemplate> { $0.id == templateID })
  }

  var body: some View {
    if isRemoved {
      // Never read a removed order while the screen closes.
      Color.clear
    } else if let template = templates.first {
      BuildYourOwnView(template: template, mealType: mealType, date: date, restoring: order)
    } else {
      unavailable
    }
  }

  private var unavailable: some View {
    List {
      Group {
        Section {
          Text(
            "\(order.templateName) is no longer in your restaurant menus, so this order can't be reopened. Build a replacement from Restaurants and save it as a new order."
          )
        } header: {
          Text("Menu No Longer Available")
        }
        if let selections = order.selections, !selections.isEmpty {
          Section("Saved Choices") {
            ForEach(Array(selections.enumerated()), id: \.offset) { _, selection in
              LabeledContent(selection.optionName, value: selection.categoryName)
            }
          }
        }
        Section {
          Button("Remove Saved Order", role: .destructive) { confirmingRemoval = true }
            .frame(minHeight: 48)
            .accessibilityIdentifier("savedRestaurantOrderRemove")
        } footer: {
          Text("Meals already logged in your diary stay unchanged.")
        }
        if let error {
          Section { Text(error).foregroundStyle(.red) }
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(order.name)
    .confirmationDialog(
      "Remove saved order?", isPresented: $confirmingRemoval, titleVisibility: .visible
    ) {
      Button("Remove Saved Order", role: .destructive) {
        do {
          try SavedRestaurantOrderEditor.delete(order, in: context)
          isRemoved = true
          dismiss()
        } catch {
          self.error = error.localizedDescription
        }
      }
    }
  }
}
