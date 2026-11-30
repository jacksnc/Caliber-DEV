import Foundation

/// A tiny, replaceable cache. The caller supplies a shared directory, never a database URL.
public struct NutritionWidgetSnapshotStore: Sendable {
  public static let appGroupIdentifier = "group.CAL.Caliber-DEV.widgets"

  public let directory: URL
  private static let filename = "nutrition-widget-v1.json"
  private let legacyFile: URL?
  private var file: URL { directory.appendingPathComponent(Self.filename) }

  public init(directory: URL) {
    self.directory = directory
    self.legacyFile = nil
  }

  /// Apply backup exclusion to a cache we own inside the system-managed App Group.
  public init(appGroupContainer: URL) {
    directory = appGroupContainer.appendingPathComponent("NutritionWidgetCache", isDirectory: true)
    legacyFile = appGroupContainer.appendingPathComponent(Self.filename)
  }

  /// Invalid, oversized or unreadable data fails closed. It never becomes zero intake.
  public func read() -> NutritionWidgetSnapshot? {
    guard let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
      size <= 8192, let data = try? Data(contentsOf: file)
    else { return nil }
    return try? JSONDecoder().decode(NutritionWidgetSnapshot.self, from: data)
  }

  public func write(_ snapshot: NutritionWidgetSnapshot) throws {
    if let legacyFile { try removeIfPresent(legacyFile) }
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var excluded = directory
    var attributes = URLResourceValues()
    attributes.isExcludedFromBackup = true
    try excluded.setResourceValues(attributes)
    let data = try JSONEncoder().encode(snapshot)
    #if os(iOS)
      try data.write(to: file, options: [.atomic, .completeFileProtection])
    #else
      try data.write(to: file, options: .atomic)
    #endif
  }

  /// Revocation removes the only exported nutrition file. System-rendered timelines also
  /// need a reload request; iOS controls when it redraws an already displayed widget.
  public func clear() throws {
    do {
      try removeIfPresent(file)
    } catch {
      if let legacyFile { try? removeIfPresent(legacyFile) }
      throw error
    }
    if let legacyFile { try removeIfPresent(legacyFile) }
  }

  private func removeIfPresent(_ url: URL) throws {
    do {
      try FileManager.default.removeItem(at: url)
    } catch let error as NSError
      where error.domain == NSCocoaErrorDomain && error.code == NSFileNoSuchFileError
    {
      // Missing files are already cleared.
    }
  }
}
