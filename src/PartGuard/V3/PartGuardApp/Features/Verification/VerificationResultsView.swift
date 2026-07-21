// Feature: Verification Results
// Traces To: FR-015, FR-016, FR-017, FR-028, FR-029, UI-006, UI-007, UI-010, UX-004, UX-007

import SwiftUI

// MARK: - Verification Results View (UI-006)

struct VerificationResultsView: View {
    @Environment(SessionCoordinator.self) private var coordinator
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Group {
            if coordinator.isBusy {
                LoadingView(message: "Verifying…")
            } else if coordinator.verificationResults.isEmpty {
                EmptyStateView(
                    title: "No Verification Results",
                    message: "No parts could be verified. The document may not contain recognizable part lines.",
                    systemImage: "tray",
                    retryAction: nil
                )
            } else {
                resultsContent
            }
        }
        .navigationTitle("Receipt Verification")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var resultsContent: some View {
        List {
            if let summary = coordinator.verificationSummary {
                SummarySection(summary: summary, policy: env.capabilityPolicy)
            }
            Section("Per-Part Results") {
                ForEach(coordinator.verificationResults) { result in
                    NavigationLink(destination: PartResultDetailView(result: result)) {
                        VerificationResultRow(result: result, policy: env.capabilityPolicy)
                    }
                }
            }
        }
    }
}

// MARK: - Summary Section

private struct SummarySection: View {
    let summary: ReceiptVerificationSummary
    let policy: CapabilityPolicy

    var body: some View {
        Section("Summary") {
            LabeledContent("Total Line Items", value: "\(summary.totalLineItems)")
            LabeledContent("Matched", value: "\(summary.matchedCount)")
            if summary.flaggedCount > 0 {
                LabeledContent("Flagged", value: "\(summary.flaggedCount)")
                    .foregroundStyle(.orange)
            }
            if summary.unmatchedCount > 0 {
                LabeledContent("Unmatched", value: "\(summary.unmatchedCount)")
                    .foregroundStyle(.secondary)
            }
            if summary.insufficientDataCount > 0 {
                LabeledContent("Insufficient Data", value: "\(summary.insufficientDataCount)")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Per-Part Row

private struct VerificationResultRow: View {
    let result: VerificationResult
    let policy: CapabilityPolicy

    var body: some View {
        HStack {
            flagIcon
            VStack(alignment: .leading, spacing: 2) {
                Text(result.canonicalPartRepresentation ?? "Unknown Part")
                    .font(.subheadline.weight(.medium))
                Text(policy.userVisibleLabel(for: result.resultFlag))
                    .font(.caption)
                    .foregroundStyle(flagColor)
            }
            Spacer()
            if let price = result.observedDocumentPrice {
                Text(price, format: .currency(code: "USD"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var flagIcon: some View {
        Image(systemName: iconName)
            .foregroundStyle(flagColor)
            .frame(width: 22)
    }

    private var iconName: String {
        switch result.resultFlag {
        case .withinRange:       return "checkmark.circle"
        case .overpriced:        return "exclamationmark.circle"
        case .underpriced:       return "arrow.down.circle"
        case .insufficientData:  return "questionmark.circle"
        case .unmatched:         return "minus.circle"
        case .userFlagged:       return "flag.circle"
        }
    }

    private var flagColor: Color {
        switch result.resultFlag {
        case .withinRange:       return .green
        case .overpriced:        return .red
        case .underpriced:       return .orange
        case .insufficientData, .unmatched, .userFlagged: return .secondary
        }
    }
}

// MARK: - Part Result Detail View (UI-007)

struct PartResultDetailView: View {
    let result: VerificationResult
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        List {
            Section("Part") {
                LabeledContent("Label", value: result.canonicalPartRepresentation ?? "—")
                LabeledContent("Match Status", value: env.capabilityPolicy.userVisibleLabel(for: result.matchStatus))
                LabeledContent("Result", value: env.capabilityPolicy.userVisibleLabel(for: result.resultFlag))
            }

            Section("Price Comparison") {
                if let docPrice = result.observedDocumentPrice {
                    LabeledContent("Document Price", value: docPrice, format: .currency(code: "USD"))
                }
                if let expected = result.expectedPriceMetric {
                    LabeledContent(result.comparisonBasis?.capitalized ?? "Observed Market Median", value: expected, format: .currency(code: "USD"))
                }
                if let low = result.expectedPriceRangeLow, let high = result.expectedPriceRangeHigh {
                    LabeledContent("Expected Range", value: "\(formatPrice(low)) – \(formatPrice(high))")
                }
                if let dev = result.deviationMeasure {
                    LabeledContent("Deviation", value: "\(String(format: "%+.1f%%", Double(truncating: (dev * 100) as NSDecimalNumber)))")
                        .foregroundStyle(result.resultFlag == .withinRange ? Color.primary : Color.orange)
                }
            }

            Section("Deterministic Rationale") {
                Text(result.rationale)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Part Detail")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func formatPrice(_ price: Decimal) -> String {
        (price as NSDecimalNumber).stringValue.hasPrefix("NaN") ? "—" : "$\(String(format: "%.2f", Double(truncating: price as NSDecimalNumber)))"
    }
}
