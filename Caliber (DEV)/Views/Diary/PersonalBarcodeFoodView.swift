import HeliosDesign
import SwiftData
import SwiftUI

/// Remember This Barcode: the person checks the label on the package in their hand and saves its
/// name, serving and four nutrition values for one exact code on this device. Nothing is logged
/// here; a later lookup of the code opens the saved label in the normal portion review.
/// The code is fixed when the form opens, so a later change elsewhere can't receive these values.
struct PersonalBarcodeFoodView: View {
  /// The normalized code this form saves to. Never changes while the form is open.
  let barcode: String
  let mealType: MealType
  let date: Date
  let onSaved: () -> Void
  let onRemoved: () -> Void
  @Environment(\.modelContext) private var context
  @Environment(\.locale) private var locale
  @Environment(\.dismiss) private var dismiss
  @Environment(\.heliosTheme) private var theme
  @State private var draft = PersonalBarcodeFoodDraft()
  @State private var hasSavedLabel = false
  @State private var loaded = false
  @State private var showsLabelScanner = false
  @State private var confirmsRemoval = false
  @State private var errorText: String?
  @State private var readNote: String?
  @FocusState private var focusedField: String?

  var body: some View {
    Form {
      Group {
        Section {
          LabeledContent("Barcode", value: barcode)
            .frame(minHeight: 48)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Barcode")
            .accessibilityValue(Text(barcode))
            .accessibilityIdentifier("personalBarcodeCode")
          Text(
            "Use the label on the package you have. Saving remembers these values for this exact barcode on this device only. Nothing is logged until you choose a portion."
          )
          .font(.footnote)
          .fixedSize(horizontal: false, vertical: true)
        } header: {
          Text(hasSavedLabel ? "Edit Saved Label" : "Remember This Barcode")
        }

        Section {
          Button {
            showsLabelScanner = true
          } label: {
            Label("Read Label on This Package", systemImage: "text.viewfinder")
              .frame(minHeight: 48)
          }
          .accessibilityIdentifier("personalBarcodeReadLabel")
          if let readNote {
            Text(readNote).font(.footnote)
              .fixedSize(horizontal: false, vertical: true)
              .accessibilityIdentifier("personalBarcodeReadNote")
          }
        } footer: {
          Text("The photo is read on this device. You can also type every value below.")
        }

        Section("Label") {
          TextField("Food Name", text: $draft.name)
            .focused($focusedField, equals: "name")
            .frame(minHeight: 48)
            .accessibilityIdentifier("personalBarcodeName")
          TextField("Serving, as printed (1 bottle, 340 ml)", text: $draft.servingDescription)
            .focused($focusedField, equals: "serving")
            .frame(minHeight: 48)
            .accessibilityIdentifier("personalBarcodeServing")
          numberField(
            "Grams per Serving (optional)", text: $draft.servingGrams, unit: "g",
            id: "personalBarcodeGrams")
        }

        Section {
          numberField(
            "Calories", text: $draft.calories, unit: "kcal", id: "personalBarcodeCalories")
          numberField("Protein", text: $draft.protein, unit: "g", id: "personalBarcodeProtein")
          numberField("Carbs", text: $draft.carbs, unit: "g", id: "personalBarcodeCarbs")
          numberField("Fat", text: $draft.fat, unit: "g", id: "personalBarcodeFat")
        } header: {
          Text("Per Serving")
        } footer: {
          Text(
            "Enter the grams only if the label prints them for this serving. Millilitres are never converted to grams."
          )
        }

        if let errorText {
          Section {
            Text(errorText)
              .fixedSize(horizontal: false, vertical: true)
              .accessibilityIdentifier("personalBarcodeError")
          }
        }

        Section {
          Button(hasSavedLabel ? "Replace Saved Label" : "Save for This Barcode") { save() }
            .frame(minHeight: 48)
            .accessibilityIdentifier("personalBarcodeSave")
          if hasSavedLabel {
            Button("Remove Saved Label", role: .destructive) { confirmsRemoval = true }
              .frame(minHeight: 48)
              .accessibilityIdentifier("personalBarcodeRemove")
          }
        } footer: {
          Text("Past diary entries keep the nutrition they were logged with.")
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle(hasSavedLabel ? "Saved Label" : "Remember Barcode")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel") { dismiss() }.accessibilityIdentifier("personalBarcodeCancel")
      }
      ToolbarItem(placement: .keyboard) {
        Button("Done") { focusedField = nil }
          .accessibilityIdentifier("personalBarcodeKeyboardDone")
      }
    }
    .navigationDestination(isPresented: $showsLabelScanner) {
      LabelScannerView(mealType: mealType, date: date) { prefill in
        draft.apply(prefill)
        readNote = "Values read from the label. Check each one against the package."
        errorText = nil
        showsLabelScanner = false
      }
    }
    .confirmationDialog(
      "Remove the saved label for this barcode?", isPresented: $confirmsRemoval,
      titleVisibility: .visible
    ) {
      Button("Remove Saved Label", role: .destructive) { remove() }
        .accessibilityIdentifier("personalBarcodeConfirmRemove")
    } message: {
      Text("Past diary entries keep their nutrition.")
    }
    .onAppear(perform: load)
  }

  private func numberField(_ title: String, text: Binding<String>, unit: String, id: String)
    -> some View
  {
    LabeledContent {
      HStack(spacing: HeliosTokens.space(1)) {
        TextField("0", text: text)
          .keyboardType(.decimalPad)
          .focused($focusedField, equals: id)
          .multilineTextAlignment(.trailing)
          .accessibilityLabel(title)
          .accessibilityIdentifier(id)
        Text(unit).foregroundStyle(theme.palette.text.secondary.color)
          .accessibilityHidden(true)
      }
    } label: {
      Text(title)
    }
    .frame(minHeight: 48)
  }

  private func load() {
    guard !loaded else { return }
    loaded = true
    if let food = PersonalBarcodeFoodStore.find(barcode, in: context) {
      draft = PersonalBarcodeFoodDraft(food, locale: locale)
      hasSavedLabel = true
    }
  }

  private func save() {
    do {
      try PersonalBarcodeFoodStore.save(draft, for: barcode, in: context, locale: locale)
      errorText = nil
      onSaved()
      dismiss()
    } catch {
      errorText =
        (error as? PersonalBarcodeFoodError)?.errorDescription
        ?? PersonalBarcodeFoodError.storeFailed.errorDescription
    }
  }

  private func remove() {
    do {
      try PersonalBarcodeFoodStore.remove(barcode, in: context)
      onRemoved()
      dismiss()
    } catch {
      errorText = PersonalBarcodeFoodError.storeFailed.errorDescription
    }
  }
}
