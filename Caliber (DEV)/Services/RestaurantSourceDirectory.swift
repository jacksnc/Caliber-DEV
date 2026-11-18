import Foundation
import SwiftData

/// Links identify primary sources; they do not grant menu redistribution rights.
enum RestaurantSourceDirectory {
  /// The directory lists chain names only. Menu data has its own review and importer.
  static let names: [String] = {
    guard let url = Bundle.main.url(forResource: "RestaurantDirectory", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let names = try? JSONDecoder().decode([String].self, from: data)
    else { return [] }
    return names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
  }()

  /// Match the directory spelling to the existing sample or personal menu.
  static func nameKey(_ name: String) -> String {
    switch FoodSearchText.normalized(name) {
    case "chipotle mexican grill": "chipotle"
    case "chickfila": "chick fil a"
    case "longhorn": "longhorn steakhouse"
    default: FoodSearchText.normalized(name)
    }
  }

  static func matches(_ name: String, query: String) -> Bool {
    let searchable =
      switch nameKey(name) {
      case "chipotle": "Chipotle Mexican Grill"
      case "chick fil a": "Chick-fil-A Chickfila"
      case "longhorn steakhouse": "LongHorn Steakhouse"
      default: name
      }
    return FoodSearchText.matches(searchable, query: query)
  }

  static func nutritionURL(for name: String) -> URL? {
    switch FoodSearchText.normalized(name) {
    case "chipotle": URL(string: "https://www.chipotle.com/nutrition-calculator")
    case "chick fil a", "chickfila": URL(string: "https://www.chick-fil-a.com/nutrition-allergens")
    case "longhorn steakhouse", "longhorn":
      URL(string: "https://www.longhornsteakhouse.com/nutrition")
    default: nil
    }
  }
}

enum FoodSearchText {
  static func normalized(_ text: String) -> String {
    text.folding(
      options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
      locale: Locale(identifier: "en_US_POSIX")
    )
    .components(separatedBy: CharacterSet.alphanumerics.inverted)
    .filter { !$0.isEmpty }.joined(separator: " ")
  }
  static func matches(_ text: String, query: String) -> Bool {
    let text = normalized(text)
    return normalized(query).split(separator: " ").allSatisfy { text.contains($0) }
  }
}

enum RestaurantInputError: LocalizedError, Equatable {
  case invalidName, duplicateName
  var errorDescription: String? {
    switch self {
    case .invalidName: "Enter a restaurant name with 1–100 characters."
    case .duplicateName: "That restaurant is already in your list."
    }
  }
}

@MainActor
enum CustomRestaurantEditor {
  static func create(name: String, in context: ModelContext) throws -> Restaurant {
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (1...100).contains(trimmed.count), !FoodSearchText.normalized(trimmed).isEmpty else {
      throw RestaurantInputError.invalidName
    }
    let key = FoodSearchText.normalized(trimmed)
    guard
      try !context.fetch(FetchDescriptor<Restaurant>()).contains(where: {
        FoodSearchText.normalized($0.name) == key
      })
    else { throw RestaurantInputError.duplicateName }
    let restaurant = Restaurant(name: trimmed)
    context.insert(restaurant)
    do {
      try context.save()
      return restaurant
    } catch {
      context.delete(restaurant)
      throw error
    }
  }
}
