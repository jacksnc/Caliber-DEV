import HeliosDesign
import SwiftData
import SwiftUI

struct BarcodeFoodLookupView: View {
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.modelContext) private var modelContext
  let mealType: MealType
  let date: Date
  init(mealType: MealType = .snack, date: Date = .now) {
    self.mealType = mealType
    self.date = date
  }
  @State private var coordinator: BarcodeLookupCoordinator?
  var body: some View {
    Group {
      if let coordinator {
        BarcodeLookupContent(coordinator: coordinator, mealType: mealType, date: date)
      } else {
        ProgressView("Opening barcode tools…")
      }
    }
    .navigationTitle("Barcode")
    .task {
      if coordinator == nil {
        let configured = await BarcodeLookupCoordinator.configured(runtime: runtime)
        // Saved labels are checked on this device before any catalog, including in the camera.
        configured.personalLookup = { [modelContext] code in
          PersonalBarcodeFoodStore.find(code, in: modelContext)?.product
        }
        coordinator = configured
      }
    }
  }
}

private struct BarcodeLookupContent: View {
  @ObservedObject var coordinator: BarcodeLookupCoordinator
  let mealType: MealType
  let date: Date
  @State private var code = ""
  @State private var showsScanner = false
  @State private var showsManualFood = false
  @State private var showsReview = false
  /// The amount chosen on the result sheet or panel; nil opens the review on its default.
  @State private var reviewPortion: ScannedPortion?
  /// The camera's sheet asked for the review; it opens once the camera has closed.
  @State private var reviewAfterScanner = false
  /// The exact code the camera's sheet asked to correct; its form opens once the camera has closed.
  @State private var correctAfterScanner: String?
  @State private var switchedMode: FoodCaptureMode?
  @Environment(\.dismiss) private var dismiss
  @State private var lookupTask: Task<Void, Never>?
  @FocusState private var codeHasFocus: Bool
  /// The exact code the saved-label form was opened for.
  @State private var rememberTarget: RememberedCode?
  /// The camera handed back the code it just looked up; keep that finished lookup.
  @State private var keepsScannerLookup = false
  @State private var personalStatus: String?

  /// The finished lookup's code, only while the field still holds that same code.
  private var rememberableCode: String? {
    guard let completed = coordinator.completedCode, !coordinator.isBusy,
      (try? BarcodeValue.normalize(code)) == completed
    else { return nil }
    return completed
  }

  var body: some View {
    Form {
      Group {
        Section {
          Button {
            codeHasFocus = false
            showsScanner = true
          } label: {
            Label("Scan Barcode", systemImage: "barcode.viewfinder").frame(minHeight: 48)
          }.accessibilityIdentifier("barcodeOpenCamera")
          TextField("Barcode Numbers", text: $code)
            .focused($codeHasFocus)
            .keyboardType(.numberPad).textInputAutocapitalization(.never).autocorrectionDisabled()
            .font(.body)
            .frame(minHeight: 48)
            .accessibilityIdentifier("barcodeLookupCode")
          Text(
            "Camera images stay on your device. Offline products are checked on this device."
          )
          .font(.footnote)
        }
        if let count = coordinator.offlineFoodCount {
          Section("Offline Products") {
            Text(
              "\(count.formatted()) USDA packaged foods are available without an internet connection."
            )
            .accessibilityIdentifier("barcodeOfflineCoverage")
            Text(
              "This is a starting collection, not every product. Check your current package, serving and preparation before logging."
            )
            .font(.footnote)
          }
        }
        if let message = coordinator.offlineMessage { Section { Text(message) } }
        if coordinator.isConfigured {
          Section("Optional Online Lookup") {
            Toggle(
              "Allow Online Barcode Lookup",
              isOn: Binding(
                get: { coordinator.hasPermission },
                set: {
                  lookupTask?.cancel()
                  coordinator.setPermission($0)
                })
            )
            .accessibilityIdentifier("barcodePermission")
            Text(
              "The barcode and normal connection information go to Open Food Facts. No photos, diary, account token or personal health record is sent. You can turn this permission off here."
            )
            .font(.footnote)
          }
        } else if coordinator.offlineFoodCount == nil && coordinator.offlineMessage == nil {
          Section {
            Text(
              "Online product lookup is being set up. You can scan a code and enter its nutrition from the label."
            )
          }
        }
        Section {
          Button("Look Up Food") {
            codeHasFocus = false
            personalStatus = nil
            lookupTask?.cancel()
            lookupTask = Task { await coordinator.lookup(code) }
          }.disabled(!BarcodeValue.isValid(code) || coordinator.isBusy)
            .frame(minHeight: 48).accessibilityIdentifier("barcodeLookup")
          if coordinator.isBusy { ProgressView("Looking up food…") }
          if let message = coordinator.message {
            Text(message).accessibilityIdentifier("barcodeLookupMessage")
          }
          if let personalStatus {
            Text(personalStatus).accessibilityIdentifier("barcodePersonalStatus")
          }
        }
        if let product = coordinator.product {
          Section(product.isPersonal ? PersonalBarcodeFood.sourceName : "Product Found") {
            // Look book: the camera's product sheet, here as a card, so a typed code and a
            // scanned one read alike. It only opens the editable review; saving happens there.
            ScannedProductPanel(
              product: product, mealType: mealType, idPrefix: "found",
              reviewIdentifier: "barcodeReview",
              onReview: { portion in
                reviewPortion = portion
                showsReview = true
              },
              // Only for the exact code the field still holds; the form saves to that code.
              correction: rememberableCode.map { exact in
                ScanCorrection(
                  foundIdentifier: "barcodeCorrect", savedLabelIdentifier: "barcodeEditSaved"
                ) { rememberTarget = RememberedCode(id: exact) }
              }
            )
            .caliberCardRow()
            .id(product.barcode + (product.isPersonal ? ":personal" : ""))
          }
        }
        // A finished lookup that found nothing; a found product offers its correction in its card.
        if coordinator.product == nil, let rememberable = rememberableCode {
          Section {
            Button("Remember This Barcode") {
              rememberTarget = RememberedCode(id: rememberable)
            }
            .frame(minHeight: 48).accessibilityIdentifier("barcodeRemember")
            Text(
              "Wrong or missing product? Check the label on your package and save it for this code. Nothing is logged."
            )
            .font(.footnote)
          }
        }
        Section {
          Button("Enter Food from Label") { showsManualFood = true }
            .frame(minHeight: 48).accessibilityIdentifier("barcodeManualFood")
          Text("Missing product? Manual entry stays available offline.").font(.footnote)
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .scrollDismissesKeyboard(.interactively)
    .toolbar {
      ToolbarItem(placement: .keyboard) {
        Button("Done") { codeHasFocus = false }
          .frame(minWidth: 48, minHeight: 48).accessibilityIdentifier("barcodeKeyboardDone")
      }
    }
    .fullScreenCover(isPresented: $showsScanner, onDismiss: openRequestedAfterScanner) {
      BarcodeScannerView(
        onScanned: { value in adoptScannerCode(value) },
        onSwitchMode: { mode in
          if mode == .search {
            // Back to food search, which this screen was opened from.
            Task { @MainActor in dismiss() }
          } else {
            switchedMode = mode
          }
        },
        coordinator: coordinator, mealType: mealType,
        onReview: { portion in
          reviewPortion = portion
          reviewAfterScanner = true
        },
        onCorrect: { completed in
          // The field takes the camera's code now, before the camera closes, so this screen
          // never shows the camera's product beside a code typed earlier.
          adoptScannerCode(completed)
          correctAfterScanner = completed
        })
    }
    .sheet(isPresented: $showsManualFood) {
      AddFoodView(mealType: mealType, date: date)
    }
    .navigationDestination(item: $switchedMode) { mode in
      switch mode {
      case .label: LabelScannerView(mealType: mealType, date: date)
      case .photo: PhotoEstimateView(mealType: mealType, date: date)
      case .barcode, .search: EmptyView()
      }
    }
    .navigationDestination(isPresented: $showsReview) {
      if let product = coordinator.product {
        FoodNutritionReviewView(
          reference: .barcode(product), meal: mealType, date: date,
          portion: reviewPortion.map { (choiceID: $0.choiceID, amount: $0.amount) })
      }
    }
    .sheet(item: $rememberTarget) { target in
      NavigationStack {
        PersonalBarcodeFoodView(
          barcode: target.id, mealType: mealType, date: date,
          onSaved: { personalLabelChanged(target.id, removed: false) },
          onRemoved: { personalLabelChanged(target.id, removed: true) })
      }
      .defersExternalWidgetNavigation()
    }
    .onChange(of: code) { _, _ in
      personalStatus = nil
      if keepsScannerLookup {
        keepsScannerLookup = false
        return
      }
      lookupTask?.cancel()
      coordinator.cancel()
    }
    .onDisappear {
      lookupTask?.cancel()
      // A found result stays while its review is open; every request still has a cancellation guard.
      if coordinator.isBusy { coordinator.cancel() }
    }
  }

  /// Puts a code from the camera in the field. A code the camera already looked up keeps that
  /// result, so it can be reviewed, remembered or corrected.
  private func adoptScannerCode(_ value: String) {
    if value != code, coordinator.completedCode != nil,
      (try? BarcodeValue.normalize(value)) == coordinator.completedCode
    {
      keepsScannerLookup = true
    }
    code = value
  }

  /// The camera's result sheet asked for the review or the saved-label form. It opens here once
  /// the camera is gone: the review on the same editable screen as a typed code, the form for
  /// the exact code the camera finished on.
  private func openRequestedAfterScanner() {
    if let target = correctAfterScanner {
      correctAfterScanner = nil
      reviewAfterScanner = false
      // The same exact-code guard as the card's own action.
      guard rememberableCode == target else { return }
      rememberTarget = RememberedCode(id: target)
      return
    }
    guard reviewAfterScanner else { return }
    reviewAfterScanner = false
    showsReview = true
  }

  /// A saved label for `savedCode` changed. Only the screen still showing that same code
  /// refreshes; a saved label is found on this device, so the refresh never goes online.
  private func personalLabelChanged(_ savedCode: String, removed: Bool) {
    guard (try? BarcodeValue.normalize(code)) == savedCode else { return }
    lookupTask?.cancel()
    coordinator.cancel()
    if removed {
      // Looking up again is the person's choice, so a removal never sends the code anywhere.
      personalStatus = "Saved label removed. Look up the code again to check the product sources."
    } else {
      personalStatus = nil
      lookupTask = Task { await coordinator.lookup(savedCode) }
    }
  }
}

/// The code a saved-label form was opened for, as the item its sheet presents.
private struct RememberedCode: Identifiable {
  let id: String
}
