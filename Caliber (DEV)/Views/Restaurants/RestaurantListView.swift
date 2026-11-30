import CaliberDatabase
import HeliosDesign
import SwiftData
import SwiftUI

//
//  RestaurantListView.swift
//  Caliber (DEV)
//

/// Search restaurants, then browse each restaurant's fixed menu categories.
struct RestaurantListView: View {
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.modelContext) private var modelContext
  @Environment(\.heliosTheme) private var theme
  @Query(sort: \Restaurant.name) private var restaurants: [Restaurant]

  let mealType: MealType
  let date: Date
  init(mealType: MealType = .snack, date: Date = .now) {
    self.mealType = mealType
    self.date = date
  }

  @State private var importedCatalog: RestaurantMenuCatalog?
  @State private var importError: String?
  @State private var searchText = ""
  @State private var loadError: String?
  @State private var isLoading = false
  @State private var isAddingRestaurant = false

  private var filteredRestaurants: [Restaurant] {
    let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !query.isEmpty else { return restaurants }
    return restaurants.filter { RestaurantSourceDirectory.matches($0.name, query: query) }
  }

  private var filteredDirectory: [String] {
    let menuNames = restaurants.map(\.name) + (importedCatalog?.restaurants.map(\.name) ?? [])
    let existing = Set(menuNames.map(RestaurantSourceDirectory.nameKey))
    return RestaurantSourceDirectory.names.filter {
      !existing.contains(RestaurantSourceDirectory.nameKey($0))
        && RestaurantSourceDirectory.matches($0, query: searchText)
    }
  }

  private var hasMatchingImportedMenus: Bool {
    importedCatalog?.restaurants.contains {
      RestaurantSourceDirectory.matches($0.name, query: searchText)
    } ?? false
  }

  var body: some View {
    List {
      Group {
        // Look book: one glass search field above the list.
        HStack(spacing: HeliosTokens.space(2)) {
          Image(systemName: "magnifyingglass")
            .foregroundStyle(theme.palette.text.secondary.color)
            .accessibilityHidden(true)
          TextField(
            "Search restaurants", text: $searchText,
            prompt: Text("Search restaurants").foregroundStyle(theme.palette.text.secondary.color),
            axis: .vertical
          )
          .heliosFont(.body)
          .accessibilityLabel("Search restaurants")
          .accessibilityIdentifier("restaurantSearch")
        }
        .padding(.horizontal, HeliosTokens.space(4))
        .frame(minHeight: 52)
        .background { GlassBackground(level: .raised, cornerRadius: 16) }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
        RestaurantFitCard(restaurants: filteredRestaurants, mealType: mealType, date: date)
          .listRowBackground(Color.clear)
          .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
        if let importedCatalog {
          if importedCatalog.restaurants.isEmpty {
            Section("Imported Menus") {
              Text(
                "New restaurant menus are pending an approved data source. Sample menus and your custom items are available below."
              ).font(.footnote)
                .accessibilityIdentifier("restaurantSourcePending")
                .listRowBackground(CaliberRowBackground())
            }
          } else {
            Section(importedCatalog.fictional ? "Fictional Test Menus" : "Imported Menus") {
              ForEach(
                importedCatalog.restaurants.filter {
                  RestaurantSourceDirectory.matches($0.name, query: searchText)
                }, id: \.id
              ) { restaurant in
                if let source = importedCatalog.sources.first(where: {
                  $0.id == restaurant.sourceID
                }) {
                  NavigationLink(restaurant.name) {
                    ImportedRestaurantMenuView(
                      restaurant: restaurant, source: source, fictional: importedCatalog.fictional,
                      mealType: mealType, date: date)
                  }.accessibilityIdentifier("importedRestaurant-" + restaurant.id)
                    .listRowBackground(CaliberRowBackground())
                }
              }
            }
          }
        }
        if let importError { Section { Text(importError).font(.footnote) } }

        if let loadError {
          Section {
            Label(loadError, systemImage: "exclamationmark.triangle")
              .foregroundStyle(.secondary)
            Button("Try Again") {
              Task { await loadCatalog() }
            }
          }
        }

        if isLoading && restaurants.isEmpty {
          ProgressView("Loading restaurants…")
        } else if !filteredRestaurants.isEmpty {
          Section {
            ForEach(filteredRestaurants) { restaurant in
              NavigationLink {
                RestaurantDetailView(restaurant: restaurant, mealType: mealType, date: date)
              } label: {
                HStack(spacing: HeliosTokens.space(3)) {
                  Image(systemName: "fork.knife")
                    .foregroundStyle(theme.palette.accent.base.color)
                    .frame(width: 40, height: 40)
                    .background(
                      RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(theme.palette.accent.subtle.color)
                    )
                    .accessibilityHidden(true)
                  VStack(alignment: .leading, spacing: 3) {
                    Text(restaurant.name).heliosFont(.bodyStrong)
                    Text(
                      "\(restaurant.menuItems.count) items · \(restaurant.buildableTemplates.count) builders"
                    )
                    .heliosFont(.caption)
                    .foregroundStyle(theme.palette.text.secondary.color)
                  }
                }
                .frame(minHeight: 48)
              }
              .accessibilityLabel(restaurant.name)
              .accessibilityValue(
                "\(restaurant.menuItems.count) menu items and \(restaurant.buildableTemplates.count) builders"
              )
              .listRowBackground(CaliberRowBackground())
            }
          } footer: {
            Text("Sample menus for now. These are not complete, verified restaurant menus.").font(
              .footnote
            ).fixedSize(horizontal: false, vertical: true)
          }
        } else if filteredDirectory.isEmpty && !hasMatchingImportedMenus && loadError == nil {
          ContentUnavailableView.search(text: searchText)
        }
        directorySection
      }
    }
    .caliberScreen()
    .contentMargins(.top, 0, for: .scrollContent)
    .listSectionSpacing(12)
    .navigationTitle("Restaurants")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(.visible, for: .navigationBar)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          isAddingRestaurant = true
        } label: {
          Label("Add Restaurant", systemImage: "plus")
        }
        .accessibilityIdentifier("addRestaurant").disabled(isLoading)
      }
    }
    .sheet(isPresented: $isAddingRestaurant) { AddRestaurantView() }
    .task {
      await loadCatalog()
      do {
        importedCatalog = try await BundledRestaurantMenuService.load(testing: runtime.testing)
      } catch {
        importError =
          "Imported menus could not be opened. Sample menus and custom items remain available."
      }
    }
  }

  @ViewBuilder private var directorySection: some View {
    let names = filteredDirectory
    if !names.isEmpty {
      Section("Restaurant Directory") {
        ForEach(names, id: \.self) { name in
          NavigationLink {
            RestaurantDirectoryEntryView(name: name, mealType: mealType, date: date)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text(name)
              Text("Custom menu available")
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .frame(minHeight: 48)
          }
          .accessibilityLabel(name)
          .accessibilityHint("Custom menu available")
          .listRowBackground(CaliberRowBackground())
        }
      }
    }
  }

  private func loadCatalog() async {
    isLoading = true
    loadError = nil
    defer { isLoading = false }
    do {
      try await RestaurantCatalogSeeder.seedIfNeeded(in: modelContext)
    } catch is CancellationError {
      // Leaving this screen can cancel its initial load.
    } catch {
      loadError = error.localizedDescription
    }
  }
}

/// Browsing does not create SwiftData records. A personal menu begins when the user asks for one.
private struct RestaurantDirectoryEntryView: View {
  @Environment(\.modelContext) private var modelContext
  @State private var savedRestaurant: Restaurant?
  @State private var error: String?
  let name: String
  let mealType: MealType
  let date: Date

  var body: some View {
    if let savedRestaurant {
      RestaurantDetailView(restaurant: savedRestaurant, mealType: mealType, date: date)
    } else {
      ContentUnavailableView {
        Label("Build Your Own Menu", systemImage: "fork.knife")
      } description: {
        Text(
          "Add your own items and nutrition for this restaurant while its menu is pending review."
        )
      } actions: {
        Button("Start Custom Menu", action: startMenu)
        if let error { Text(error).font(.footnote).foregroundStyle(.secondary) }
      }
      .caliberScreen()
      .navigationTitle(name)
      .navigationBarTitleDisplayMode(.inline)
    }
  }

  private func startMenu() {
    do {
      savedRestaurant = try CustomRestaurantEditor.create(name: name, in: modelContext)
    } catch {
      self.error = error.localizedDescription
    }
  }
}

#Preview {
  NavigationStack {
    RestaurantListView()
  }
  .modelContainer(
    for: [Restaurant.self, MenuItem.self, BuildableItemTemplate.self], inMemory: true)
}
