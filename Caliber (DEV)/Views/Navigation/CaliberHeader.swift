import CaliberCore
import HeliosDesign
import SwiftUI

/// The title and its controls are drawn inside the content instead of using an empty bar.
struct CaliberHeader: View {
  let title: LocalizedStringKey
  var overline: Text?
  var identifier: String
  var referenceLayout: Bool
  var actionAtLeadingEdge: Bool
  var leadingSymbol: String?
  var leadingLabel: LocalizedStringKey
  var leadingIdentifier: String
  var leadingAction: (() -> Void)?
  var showsProfile: Bool
  var action: (() -> Void)?
  var actionLabel: LocalizedStringKey
  var actionIdentifier: String
  @Environment(\.heliosTheme) private var theme
  @Environment(\.seasonalAppearance) private var season
  @Environment(\.caliberProfileAction) private var openProfile

  init(
    _ title: LocalizedStringKey, identifier: String, overline: Text? = nil,
    showsProfile: Bool = true, action: (() -> Void)? = nil,
    actionLabel: LocalizedStringKey = "Add", actionIdentifier: String = "",
    referenceLayout: Bool = false, actionAtLeadingEdge: Bool = false,
    leadingSymbol: String? = nil, leadingLabel: LocalizedStringKey = "",
    leadingIdentifier: String = "", leadingAction: (() -> Void)? = nil
  ) {
    self.referenceLayout = referenceLayout
    self.actionAtLeadingEdge = actionAtLeadingEdge
    self.leadingSymbol = leadingSymbol
    self.leadingLabel = leadingLabel
    self.leadingIdentifier = leadingIdentifier
    self.leadingAction = leadingAction
    self.title = title
    self.identifier = identifier
    self.overline = overline
    self.showsProfile = showsProfile
    self.action = action
    self.actionLabel = actionLabel
    self.actionIdentifier = actionIdentifier
  }

  var body: some View {
    Group {
      if referenceLayout {
        VStack(alignment: .leading, spacing: referenceSpacing) {
          HStack(spacing: HeliosTokens.space(2)) {
            if let leadingSymbol, let leadingAction {
              control(
                leadingSymbol, label: leadingLabel, identifier: leadingIdentifier,
                action: leadingAction)
            }
            if actionAtLeadingEdge { addButton }
            Spacer(minLength: 0)
            profileButton
            if !actionAtLeadingEdge { addButton }
          }
          titleBlock
        }
      } else {
        HStack(alignment: .bottom, spacing: HeliosTokens.space(2)) {
          titleBlock
          addButton
          profileButton
        }
      }
    }
    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
  }

  private var referenceSpacing: Double {
    if identifier == "Today" { return HeliosTokens.space(5) }
    return HeliosTokens.space(overline == nil ? 3 : 2)
  }

  private var titleBlock: some View {
    VStack(alignment: .leading, spacing: 2) {
      if let overline {
        overline.heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
      if identifier == "Today", season == .christmas {
        Label("Christmas", systemImage: "snowflake")
          .heliosFont(.caption)
          .foregroundStyle(theme.palette.text.secondary.color)
          .accessibilityIdentifier("christmasAppearanceBadge")
      }
      Text(title)
        .font(.system(.title, design: .rounded, weight: .medium))
        .foregroundStyle(theme.palette.text.primary.color)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("screenTitle-" + identifier)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  @ViewBuilder private var addButton: some View {
    if let action {
      control("plus", label: actionLabel, identifier: actionIdentifier, action: action)
    }
  }

  @ViewBuilder private var profileButton: some View {
    if showsProfile, let openProfile {
      control(
        "person", label: "Profile and Settings", identifier: "openProfile", action: openProfile)
    }
  }

  private func control(
    _ symbol: String, label: LocalizedStringKey, identifier: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
        .resizable()
        .scaledToFit()
        .fontWeight(.medium)
        .frame(width: symbol == "plus" ? 18 : 20, height: symbol == "plus" ? 18 : 20)
        .foregroundStyle(
          symbol == "person" ? theme.palette.text.primary.color : theme.palette.accent.base.color
        )
        .frame(width: 44, height: 44)
        .background { GlassBackground(level: .raised, cornerRadius: 22) }
        .contentShape(Circle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(Text(label))
    .accessibilityIdentifier(identifier)
  }
}

extension View {
  /// Primary screens draw their own header. Pushed destinations can retain the
  /// system back button without duplicating the visible title.
  func compactNavigationTitle(_ title: LocalizedStringKey, hidesBar: Bool = true) -> some View {
    navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar(hidesBar ? .hidden : .visible, for: .navigationBar)
      .toolbar {
        ToolbarItem(placement: .principal) {
          Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
        }
      }
  }

  func caliberSectionHeader() -> some View {
    textCase(nil)
      .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: HeliosTokens.space(2), trailing: 0))
  }

  func caliberHeaderRow() -> some View {
    listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
      .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 4, trailing: 4))
  }

  /// A complete chart/card owns its padding, corners and lit edge. Native row
  /// padding must not turn it into a small card inside an opaque list cell.
  func caliberCardRow() -> some View {
    glassCard()
      .listRowInsets(EdgeInsets())
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
  }
}
