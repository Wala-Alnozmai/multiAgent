// Feature: OCR Review and Extracted Parts Review
// Traces To: FR-010, FR-011, FR-012, FR-028, UI-004, UI-005, INPUT-005, UX-003

import SwiftUI

// MARK: - OCR Review View (UI-004)

struct OCRReviewView: View {
    @Environment(SessionCoordinator.self) private var coordinator
    @State private var navigateToExtractedParts = false
    @State private var selectedPageIndex = 0

    var body: some View {
        Group {
            if coordinator.isBusy {
                LoadingView(message: "Extracting fields…")
            } else if coordinator.ocrResults.isEmpty {
                EmptyStateView(
                    title: "No Text Found",
                    message: "OCR could not extract any text. Try a clearer image or re-import.",
                    systemImage: "doc.text.magnifyingglass",
                    retryAction: nil
                )
            } else {
                ocrReviewContent
            }
        }
        .navigationTitle("OCR Review")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToExtractedParts) {
            ExtractedPartsReviewView()
        }
    }

    private var ocrReviewContent: some View {
        VStack(spacing: 0) {
            if coordinator.ocrResults.count > 1 {
                Picker("Page", selection: $selectedPageIndex) {
                    ForEach(coordinator.ocrResults.indices, id: \.self) { i in
                        Text("Page \(i + 1)").tag(i)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top)
            }

            List {
                if let result = coordinator.ocrResults[safe: selectedPageIndex] {
                    Section("Recognized Text — Page \(selectedPageIndex + 1)") {
                        ForEach(result.textRegions) { region in
                            OCRRegionRow(region: region)
                        }
                    }
                }

                Section("Extracted Line Items (\(coordinator.extractedItems.count))") {
                    if coordinator.extractedItems.isEmpty {
                        Text("No line items extracted. You can continue to add corrections manually.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(coordinator.extractedItems) { item in
                            ExtractedItemPreviewRow(item: item)
                        }
                    }
                }
            }

            confirmBar
        }
    }

    private var confirmBar: some View {
        Button {
            navigateToExtractedParts = true
        } label: {
            Text("Review Extracted Fields")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .padding()
    }
}

private struct OCRRegionRow: View {
    let region: TextRegion
    var body: some View {
        HStack {
            Text(region.text).font(.caption.monospaced())
            Spacer()
            // AI-SC-007: confidence shown as indicator only, never drives domain decisions
            ConfidenceBadge(confidence: region.confidence)
        }
    }
}

private struct ConfidenceBadge: View {
    let confidence: Float
    var body: some View {
        Text(String(format: "%.0f%%", confidence * 100))
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(confidence > 0.8 ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
            .clipShape(Capsule())
            .foregroundStyle(confidence > 0.8 ? Color.green : Color.orange)
    }
}

private struct ExtractedItemPreviewRow: View {
    let item: ExtractedLineItem
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.itemLabel).font(.subheadline.weight(.medium))
            HStack {
                if let qty = item.quantity { Text("Qty: \(qty, format: .number)").font(.caption) }
                if let price = item.totalPrice ?? item.unitPrice {
                    Text(price as NSDecimalNumber, formatter: currencyFormatter).font(.caption)
                }
            }
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Extracted Parts Review View (UI-005, INPUT-005)

struct ExtractedPartsReviewView: View {
    @Environment(SessionCoordinator.self) private var coordinator
    @State private var editingItem: ExtractedLineItem?
    @State private var navigateToResults = false

    var body: some View {
        Group {
            if coordinator.extractedItems.isEmpty {
                EmptyStateView(
                    title: "No Parts Extracted",
                    message: "No part lines could be parsed from the document. The document may not contain recognizable parts and prices.",
                    systemImage: "tray",
                    retryAction: nil
                )
            } else {
                extractedPartsContent
            }
        }
        .navigationTitle("Review Parts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingItem) { item in
            LineItemEditSheet(item: item) { field, value in
                coordinator.applyUserCorrection(toItemID: item.lineItemID, field: field, newValue: value)
                editingItem = nil
            }
        }
        .navigationDestination(isPresented: $navigateToResults) {
            resultsDestination
        }
    }

    @ViewBuilder
    private var resultsDestination: some View {
        if let session = coordinator.activeSession {
            if session.workflowType == .receiptVerification {
                VerificationResultsView()
            } else {
                EstimateSupportView()
            }
        }
    }

    private var extractedPartsContent: some View {
        VStack(spacing: 0) {
            List {
                Section("Confirm or Correct Extracted Fields") {
                    ForEach(coordinator.extractedItems) { item in
                        ExtractedItemDetailRow(item: item) {
                            editingItem = item
                        }
                    }
                }
                Section {
                    Text("Tap any item to correct extracted values. Changes are tracked separately from OCR output.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            confirmBar
        }
    }

    private var confirmBar: some View {
        Button {
            Task {
                await coordinator.confirmAllItems()
                if coordinator.activeSession?.workflowType == .receiptVerification {
                    await coordinator.runReceiptVerification()
                } else {
                    await coordinator.runEstimateSupport()
                }
                navigateToResults = true
            }
        } label: {
            Text(coordinator.isBusy ? "Processing…" : "Confirm & Continue")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .disabled(coordinator.isBusy)
        .padding()
    }
}

private struct ExtractedItemDetailRow: View {
    let item: ExtractedLineItem
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.itemLabel).font(.subheadline.weight(.medium))
                Spacer()
                editStateBadge
            }
            HStack(spacing: 12) {
                if let qty = item.quantity {
                    Label("\(qty, format: .number)", systemImage: "number")
                        .font(.caption)
                }
                if let price = item.totalPrice ?? item.unitPrice {
                    Label(
                        (price as NSDecimalNumber).stringValue,
                        systemImage: "dollarsign"
                    )
                    .font(.caption)
                }
            }
            .foregroundStyle(.secondary)
            Text("Source: \(item.sourceTextSpan.prefix(60))")
                .font(.caption2)
                .foregroundStyle(Color.secondary.opacity(0.7))
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onEdit)
    }

    private var editStateBadge: some View {
        Group {
            switch item.editState {
            case .autoExtracted:  Text("Auto").font(.caption2).foregroundStyle(.secondary)
            case .userConfirmed:  Text("Confirmed").font(.caption2).foregroundStyle(.green)
            case .userCorrected:  Text("Edited").font(.caption2).foregroundStyle(.orange)
            }
        }
    }
}

// MARK: - Line Item Edit Sheet (INPUT-005)

private struct LineItemEditSheet: View {
    let item: ExtractedLineItem
    let onSave: (String, String) -> Void

    @State private var label: String
    @State private var partName: String
    @State private var quantity: String
    @State private var unitPrice: String
    @State private var totalPrice: String
    @Environment(\.dismiss) private var dismiss

    init(item: ExtractedLineItem, onSave: @escaping (String, String) -> Void) {
        self.item = item
        self.onSave = onSave
        _label      = State(initialValue: item.itemLabel)
        _partName   = State(initialValue: item.candidatePartName ?? "")
        _quantity   = State(initialValue: item.quantity.map { String($0) } ?? "")
        _unitPrice  = State(initialValue: item.unitPrice.map { "\($0)" } ?? "")
        _totalPrice = State(initialValue: item.totalPrice.map { "\($0)" } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Source Text (read-only)") {
                    Text(item.sourceTextSpan)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Section("Edit Fields") {
                    LabeledContent("Label") {
                        TextField("Item label", text: $label)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Part Name") {
                        TextField("Part name", text: $partName)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Quantity") {
                        TextField("Qty", text: $quantity)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    LabeledContent("Unit Price") {
                        TextField("Unit price", text: $unitPrice)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    LabeledContent("Total Price") {
                        TextField("Total price", text: $totalPrice)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                }
            }
            .navigationTitle("Edit Line Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveChanges() }
                }
            }
        }
    }

    private func saveChanges() {
        if label != item.itemLabel { onSave("itemLabel", label) }
        if partName != (item.candidatePartName ?? "") { onSave("candidatePartName", partName) }
        if quantity != (item.quantity.map { String($0) } ?? "") { onSave("quantity", quantity) }
        if unitPrice != (item.unitPrice.map { "\($0)" } ?? "") { onSave("unitPrice", unitPrice) }
        if totalPrice != (item.totalPrice.map { "\($0)" } ?? "") { onSave("totalPrice", totalPrice) }
        dismiss()
    }
}

// MARK: - Helpers

private let currencyFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = "USD"
    return f
}()

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
