import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

/// A navigation hub; editors retain their existing validation and saved-data behavior.
struct ProfileView: View {
  var showsDone = false
  @Environment(\.dismiss) private var dismiss
  @Environment(\.heliosTheme) private var theme
  @Environment(\.dynamicTypeSize) private var typeSize
  @EnvironmentObject private var runtime: FoundationRuntime
  @EnvironmentObject private var account: HostedAccountModel
  @Query private var profiles: [UserProfile]
  @State private var showsGoalSetup = false
  @State private var goalSetupPresentationID = UUID()

  var body: some View {
    NavigationStack {
      List {
        Section {
          NavigationLink {
            ProfileDetailsView()
          } label: {
            HStack(spacing: 16) {
              Image(systemName: "person.fill")
                .font(.system(size: 28)).foregroundStyle(theme.palette.accent.base.color)
                .frame(width: 64, height: 64)
                .background(theme.palette.accent.base.color.opacity(0.15), in: Circle())
              VStack(alignment: .leading, spacing: 4) {
                Text("Your Caliber").heliosFont(.section)
                Text(account.isSignedIn ? "Account connected" : "Local profile")
                  .heliosFont(.footnote).foregroundStyle(theme.palette.text.secondary.color)
              }
            }
            .padding(.vertical, 8)
          }
          .disabled(runtime.settings.hideNumbers)
          .accessibilityIdentifier("profileIdentity")
        }

        Section("Account") {
          NavigationLink {
            ProfileDetailsView()
          } label: {
            menuLabel("Personal Details", symbol: "person.text.rectangle")
          }.accessibilityIdentifier("profileDetails")
          NavigationLink {
            FoundationSettingsView()
          } label: {
            menuLabel("Preferences", symbol: "slider.horizontal.3")
          }.accessibilityIdentifier("openSettings")
          NavigationLink {
            HostedAccountView()
          } label: {
            menuLabel("Account & Sync", symbol: "arrow.triangle.2.circlepath")
          }.accessibilityIdentifier("profileAccount")
        }

        Section("Goals & Tracking") {
          if !runtime.settings.hideNumbers {
            Button {
              goalSetupPresentationID = UUID()
              showsGoalSetup = true
            } label: {
              HStack {
                menuLabel("Nutrition Goals", symbol: "flag")
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                  .foregroundStyle(theme.palette.text.secondary.color).accessibilityHidden(true)
              }
            }.accessibilityIdentifier("openGoalSetup")
            NavigationLink {
              ProfileDetailsView()
            } label: {
              menuLabel("Edit Daily Targets", symbol: "target")
            }.accessibilityIdentifier("profileTargets")
            NavigationLink {
              HealthEnergySettingsView()
            } label: {
              menuLabel("Manage Apple Health", symbol: "heart")
            }.accessibilityIdentifier("profileHealth")
            NavigationLink {
              ProfileWeightHistoryView()
            } label: {
              menuLabel("Weight History", symbol: "clock.arrow.circlepath")
            }.accessibilityIdentifier("profileWeightHistory")
          }
          NavigationLink {
            ProfileChartGuideView()
          } label: {
            menuLabel("Chart Colors Explained", symbol: "chart.xyaxis.line")
          }
        }

        Section {
          ScrollView(.horizontal) {
            HStack(spacing: 12) {
              widgetPreview("Daily Nutrition", symbol: "chart.pie", detail: "Small widget")
              widgetPreview("Macro Balances", symbol: "chart.bar", detail: "Medium widget")
            }
            .padding(.vertical, 8)
          }
          .listRowBackground(Color.clear)
          .listRowInsets(EdgeInsets())
        } header: {
          if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
              Text("Widgets")
              widgetInstructionsLink
            }
          } else {
            HStack {
              Text("Widgets")
              Spacer()
              widgetInstructionsLink
            }
          }
        }

        Section {
          NavigationLink {
            ProfileWidgetGuideView()
          } label: {
            menuLabel("Widget Setup", symbol: "square.grid.2x2")
          }
          NavigationLink {
            FoundationSettingsView()
          } label: {
            menuLabel("Privacy & Data Controls", symbol: "hand.raised")
          }
          NavigationLink {
            ProfileHelpView()
          } label: {
            menuLabel("Help & App Information", symbol: "questionmark.circle")
          }.accessibilityIdentifier("profileHelp")
        } header: {
          Text("Help & Privacy")
        } footer: {
          Text(
            "Your food, workout, body and photo logs stay on this device. Cloud backup is not active."
          )
          .fixedSize(horizontal: false, vertical: true)
        }

        if account.isSignedIn {
          Section("Account Actions") {
            NavigationLink {
              HostedAccountView()
            } label: {
              menuLabel(
                "Sign Out or Delete Hosted Account", symbol: "person.crop.circle.badge.minus")
            }
          }
        }
      }
      .listStyle(.insetGrouped)
      .textCase(nil)
      .listRowSpacing(0)
      .listSectionSpacing(24)
      .environment(\.defaultMinListRowHeight, 60)
      .foregroundStyle(theme.palette.text.primary.color)
      .scrollContentBackground(.hidden)
      .caliberScreen()
      .navigationTitle("Profile")
      .navigationBarTitleDisplayMode(.large)
      .toolbar {
        if showsDone && !typeSize.isAccessibilitySize {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }.frame(minHeight: 48)
              .accessibilityIdentifier("closeProfile")
          }
        }
      }
      .safeAreaInset(edge: .bottom) {
        if showsDone && typeSize.isAccessibilitySize {
          Button("Done") { dismiss() }
            .buttonStyle(.heliosSecondary).frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier("closeProfile")
            .padding().background(theme.palette.opaque.base.color)
        }
      }
      .sheet(isPresented: $showsGoalSetup) {
        GoalSetupView(
          profile: profiles.first, mass: runtime.settings.massUnit,
          length: runtime.settings.distanceUnit
        )
        .id(goalSetupPresentationID)
      }
    }
    .preferredColorScheme(runtime.colorScheme)
  }

  private var widgetInstructionsLink: some View {
    NavigationLink("How to add") { ProfileWidgetGuideView() }
      .textCase(nil).frame(minHeight: 48)
      .accessibilityIdentifier("profileWidgetGuide")
  }

  private func menuLabel(_ title: LocalizedStringKey, symbol: String) -> some View {
    HStack(spacing: 14) {
      Image(systemName: symbol).font(.system(size: 20)).frame(width: 28).accessibilityHidden(true)
      Text(title).heliosFont(.bodyStrong).fixedSize(horizontal: false, vertical: true)
    }
    .frame(minHeight: 48)
    .padding(.vertical, 4)
    .foregroundStyle(theme.palette.text.primary.color)
    .listRowBackground(CaliberRowBackground())
  }

  private func widgetPreview(
    _ title: LocalizedStringKey, symbol: String, detail: LocalizedStringKey
  ) -> some View {
    NavigationLink {
      ProfileWidgetGuideView()
    } label: {
      VStack(alignment: .leading, spacing: 10) {
        Image(systemName: symbol).font(.largeTitle)
          .foregroundStyle(theme.palette.accent.base.color).accessibilityHidden(true)
        Text(title).heliosFont(.bodyStrong).fixedSize(horizontal: false, vertical: true)
        Text(detail).heliosFont(.caption).foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(width: 148, alignment: .leading)
      .padding(16)
      .background { GlassBackground(level: .base, cornerRadius: 24) }
    }
    .buttonStyle(.plain)
  }
}

private struct ProfileWidgetGuideView: View {
  var body: some View {
    List {
      Section("Add a Home Screen Widget") {
        Text("Touch and hold an empty area of your iPhone Home Screen.")
        Text("Open the Home Screen edit menu, choose Add Widget, and search for Caliber.")
        Text(
          "Choose the small Daily Nutrition widget or the medium Macro Balances widget, then add it."
        )
      }
      Section("Choose What to Share") {
        NavigationLink("Open Widget & Privacy Settings") { FoundationSettingsView() }
        Text(
          "Nutrition sharing is off by default. Macro goal comparisons require a separate opt-in. Number-free mode hides numeric widget content."
        )
        Text(
          "A widget can show neutral content until sharing is enabled. Snapshots expire after two hours or at midnight; iOS controls refresh timing."
        )
      }
    }
    .caliberScreen().navigationTitle("Widgets").navigationBarTitleDisplayMode(.inline)
  }
}

private struct ProfileChartGuideView: View {
  @Environment(\.heliosTheme) private var theme
  var body: some View {
    List {
      Section("Nutrition Colors") {
        Label("Energy", systemImage: "circle.fill").foregroundStyle(theme.palette.data.energy.color)
        Label("Protein", systemImage: "circle.fill").foregroundStyle(
          theme.palette.data.protein.color)
        Label("Carbs", systemImage: "circle.fill").foregroundStyle(theme.palette.data.carbs.color)
        Label("Fat", systemImage: "circle.fill").foregroundStyle(theme.palette.data.fat.color)
      }
      Section("Reading Your Charts") {
        Text(
          "Weekly bars show saved food logs. Dashed tracks mean no entries; a baseline dash means a logged zero. Each chart labels its own scale."
        )
        Text(
          "Macro Mix Score measures your logged protein, carb and fat proportions. A high score does not mean you have finished your daily goals."
        )
        Text("Weight dots show recorded weigh-ins. The line shows the smoothed trend.")
      }
    }
    .caliberScreen().navigationTitle("Chart Guide").navigationBarTitleDisplayMode(.inline)
  }
}

private struct ProfileWeightHistoryView: View {
  @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
  @EnvironmentObject private var runtime: FoundationRuntime
  var body: some View {
    List {
      if weights.isEmpty { Text("Add a weigh-in from Progress to start your history.") }
      ForEach(weights) { entry in
        VStack(alignment: .leading, spacing: 4) {
          Text(entry.date, format: .dateTime.month().day().year())
          Text(
            "\(runtime.settings.massUnit.fromKilograms(entry.weightInPounds * 0.45359237), format: .number.precision(.fractionLength(0...1))) \(runtime.settings.massUnit.rawValue)"
          )
          .monospacedDigit()
        }.frame(minHeight: 48)
      }
    }
    .caliberScreen().navigationTitle("Weight History").navigationBarTitleDisplayMode(.inline)
  }
}

private struct ProfileHelpView: View {
  var body: some View {
    List {
      Section("Logging") {
        Text(
          "Use Fuel to search foods or scan a barcode, then review the serving and nutrition before saving. Manual entry works offline."
        )
        Text(
          "Use Train to record workouts and create an exercise when it is missing from the library. Progress keeps weigh-ins, photos and notes together."
        )
      }
      Section("Account & Data") {
        Text(
          "An account is optional for local logging. Signing in does not enable cloud backup of food, health or photo data."
        )
        NavigationLink("Manage Account") { HostedAccountView() }
        NavigationLink("Open App Settings & Notices") { FoundationSettingsView() }
      }
    }
    .caliberScreen().navigationTitle("Help").navigationBarTitleDisplayMode(.inline)
  }
}
