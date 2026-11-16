import CaliberCore
import HeliosDesign
import SwiftUI

struct FoundationSettingsView: View {
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.heliosTheme) private var theme
  @AppStorage("widgets.shareNutrition.v1") private var sharesWidgetNutrition = false
  @AppStorage("widgets.shareMacroGoals.v1") private var sharesWidgetMacroGoals = false
  private static var thirdPartyNotices: String {
    guard let url = Bundle.main.url(forResource: "ThirdPartyNotices", withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else { return "Notices could not be loaded. Please reopen the app." }
    return text
  }
  var body: some View {
    Form {
      Group {
        Section("Appearance and Privacy") {
          AppearancePreviewPicker(selection: $runtime.settings.theme)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
          Picker("Theme", selection: $runtime.settings.theme) {
            Text("System").tag(AppTheme.system)
            Text("Frost (Light)").tag(AppTheme.light)
            Text("Graphite (Dark)").tag(AppTheme.dark)
            Text("OLED Black").tag(AppTheme.oled)
          }
          .accessibilityIdentifier("appearanceTheme")
          Toggle("Hide Calories and Weight", isOn: $runtime.settings.hideNumbers)
            .accessibilityIdentifier("hideNumbers")
          Text(
            "Number-free mode keeps photos and notes available and hides numerical editors, charts, and their accessibility labels."
          ).font(.footnote)
        }
        SeasonalAppearanceSettingsSection()
        Section("Apple Health") {
          NavigationLink("Active Energy and Calorie Adjustment") { HealthEnergySettingsView() }
            .frame(minHeight: 48).disabled(runtime.settings.hideNumbers)
            .accessibilityIdentifier("openActiveEnergySettings")
        }
        Section("iPhone Widgets") {
          Toggle("Show Nutrition on Widgets", isOn: $sharesWidgetNutrition)
            .disabled(runtime.settings.hideNumbers)
            .accessibilityIdentifier("shareWidgetNutrition")
          Text(
            "Off by default. When on, today's calories and macro totals can appear on your Home Screen. No food names, photos, weight, notes or Stack data are shared. Widgets use the system light or dark appearance."
          )
          .font(.footnote)
          Toggle("Show Macro Goals on Widgets", isOn: $sharesWidgetMacroGoals)
            .disabled(!sharesWidgetNutrition || runtime.settings.hideNumbers)
            .accessibilityIdentifier("shareWidgetMacroGoals")
          Text(
            "Shares saved protein, carb, and fat goals with the medium widget so it can show grams left or above goal."
          )
          .font(.footnote)
          Text(
            "Snapshots expire after two hours or at midnight. Hide Calories and Weight and Demo mode suppress sharing. Turning sharing off removes the exported file and requests a widget refresh; iOS controls when a displayed widget redraws."
          )
          .font(.footnote)
        }
        StackSettingsSection()
        Section("Units") {
          Picker("Weight", selection: $runtime.settings.massUnit) {
            ForEach(MassUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          .accessibilityIdentifier("settingsWeightUnit")
          Picker("Length", selection: $runtime.settings.distanceUnit) {
            ForEach(DistanceUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          Picker("Energy", selection: $runtime.settings.energyUnit) {
            ForEach(EnergyUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          .accessibilityIdentifier("settingsEnergyUnit")
          Picker("Volume", selection: $runtime.settings.volumeUnit) {
            ForEach(VolumeUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          Picker("Temperature", selection: $runtime.settings.temperatureUnit) {
            ForEach(TemperatureUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          Text(
            "Weight applies to Progress. Energy applies to Today, Diary and food previews. Food editors, nutrition labels and Health activity allowance stay in kcal."
          ).font(.footnote)
        }
        Section("Formatting") {
          Picker("Week Starts", selection: $runtime.settings.weekStart) {
            Text("Monday").tag(WeekStart.monday)
            Text("Sunday").tag(WeekStart.sunday)
            Text("Saturday").tag(WeekStart.saturday)
          }
          Picker("Number and Date Format", selection: $runtime.settings.localeIdentifier) {
            Text("Device Format").tag(Locale.current.identifier)
            if Locale.current.identifier != "en_US" { Text("English (United States)").tag("en_US") }
            if Locale.current.identifier != "en_GB" {
              Text("English (United Kingdom)").tag("en_GB")
            }
            if Locale.current.identifier != "fr_FR" { Text("French (France)").tag("fr_FR") }
            if Locale.current.identifier != "de_DE" { Text("German (Germany)").tag("de_DE") }
          }
          .accessibilityIdentifier("settingsNumberFormat")
          Text(
            "Interface language is English. These settings change formatting, not the entered values."
          ).font(.footnote)
        }
        Section("Demo") {
          Button("Explore Demo") { Task { await runtime.showDemo() } }.disabled(
            runtime.isLoadingDemo
          ).frame(minHeight: 48)
        }
        Section("Storage and Sync") {
          Label("Your logs are on this device", systemImage: "iphone")
          NavigationLink {
            HostedAccountView()
          } label: {
            Text("Account").frame(minHeight: 48)
          }.accessibilityIdentifier("openAccount")
          Text("Cloud backup is not active. No diary, photo, or health value is uploaded.").font(
            .footnote)
          Text(
            "Existing logs continue using their original store. Foundation migration tests run on separate copies."
          ).font(.footnote)
        }
        Section("About") {
          NavigationLink {
            ScrollView {
              Text(Self.thirdPartyNotices).font(.footnote).textSelection(.enabled).padding()
            }.navigationTitle("Open-source Notices")
          } label: {
            Text("Open-source Notices").frame(minHeight: 48)
          }
          Text(
            "Caliber is a logging and education tool, not medical advice, diagnosis, or treatment. Consult a licensed clinician for medical decisions."
          )
          Text(
            "Stack is off until you turn it on under Modules. Other advanced features remain off until their implementations and release checks pass."
          ).font(.footnote)
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .onChange(of: sharesWidgetNutrition) { _, enabled in
      if !enabled { sharesWidgetMacroGoals = false }
    }
    .caliberScreen()
    .navigationTitle("Settings")
    .toolbarBackground(theme.palette.opaque.base.color, for: .navigationBar)
    .toolbarBackground(.visible, for: .navigationBar)
  }
}
