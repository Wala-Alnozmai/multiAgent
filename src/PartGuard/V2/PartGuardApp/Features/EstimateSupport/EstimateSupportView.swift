// Feature: Estimate Support
// Traces To: FR-017, FR-022, FR-023, FR-024, FR-029, UI-009, UI-010, UX-005, AI-SC-010

import SwiftUI

// MARK: - Estimate Support View (UI-009)

struct EstimateSupportView: View {
    @Environment(SessionCoordinator.self) private var coordinator
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Group {
            if coordinator.isBusy {
                LoadingView(message: "Building reference support…")
            } else if coordinator.estimateSupportResults.isEmpty {
                EmptyStateView(
                    title: "No Reference Data Found",
                    message: "No diagnostic references could be matched to the extracted estimate lines.",
                    systemImage: "doc.questionmark",
                    retryAction: nil
                )
            } else {
                supportContent
            }
        }
        .navigationTitle("Estimate Support")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var supportContent: some View {
        List {
            // Mandatory disclaimer — UX-005, AI-SC-010
            Section {
                DisclaimerBanner()
            }

            if let summary = coordinator.estimateSupportSummary {
                SupportSummarySection(summary: summary)
            }

            Section("Line Items with References") {
                ForEach(coordinator.estimateSupportResults) { result in
                    NavigationLink(destination: EstimateLineItemDetailView(result: result)) {
                        EstimateSupportResultRow(result: result)
                    }
                }
            }
        }
    }
}

// MARK: - Disclaimer Banner (UX-005, AI-SC-010)

private struct DisclaimerBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .foregroundStyle(.orange)
            Text("Reference information only. This is not a diagnosis, repair recommendation, or authorization. Consult a qualified mechanic for repair decisions.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Summary Section

private struct SupportSummarySection: View {
    let summary: EstimateSupportSummary

    var body: some View {
        Section("Summary") {
            LabeledContent("Total Line Items", value: "\(summary.totalLineItems)")
            LabeledContent("Items with References", value: "\(summary.itemsWithReferenceData)")
            if summary.itemsWithPartialData > 0 {
                LabeledContent("Partial Data", value: "\(summary.itemsWithPartialData)")
                    .foregroundStyle(.orange)
            }
            if summary.itemsWithNoData > 0 {
                LabeledContent("No Reference Data", value: "\(summary.itemsWithNoData)")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Result Row

private struct EstimateSupportResultRow: View {
    let result: EstimateSupportResult

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(result.estimateLineItemLabel)
                    .font(.subheadline.weight(.medium))
                Spacer()
                if result.isPartialResult {
                    Text("No data")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if !result.relatedDiagnosticCodes.isEmpty {
                HStack(spacing: 4) {
                    ForEach(result.relatedDiagnosticCodes.prefix(3)) { code in
                        Text(code.code)
                            .font(.caption2.monospaced())
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
            }
        }
    }
}

// MARK: - Line Item Detail View (FR-024)

struct EstimateLineItemDetailView: View {
    let result: EstimateSupportResult

    var body: some View {
        List {
            // Mandatory disclaimer on detail view too (AI-SC-010)
            Section {
                DisclaimerBanner()
            }

            Section("Estimate Line Item") {
                LabeledContent("Label", value: result.estimateLineItemLabel)
            }

            if !result.relatedDiagnosticCodes.isEmpty {
                Section("Related Diagnostic Codes (\(result.relatedDiagnosticCodes.count))") {
                    ForEach(result.relatedDiagnosticCodes) { code in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(code.code)
                                .font(.subheadline.weight(.semibold).monospaced())
                            Text(code.standardizedDefinition)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if !code.relatedSystemsOrComponents.isEmpty {
                                Text("Systems: \(code.relatedSystemsOrComponents.joined(separator: ", "))")
                                    .font(.caption2)
                                    .foregroundStyle(Color.secondary.opacity(0.8))
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            } else {
                Section("Related Diagnostic Codes") {
                    Text("None found in local dataset.").font(.caption).foregroundStyle(.secondary)
                }
            }

            if !result.relatedSymptomSignals.isEmpty {
                Section("Related Symptom Signals (\(result.relatedSymptomSignals.count))") {
                    ForEach(result.relatedSymptomSignals) { symptom in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(symptom.symptomLabel).font(.subheadline)
                            Text("Components: \(symptom.mappedSystemsOrComponents.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if !result.relatedSystemsOrComponents.isEmpty {
                Section("Vehicle Systems / Components") {
                    ForEach(result.relatedSystemsOrComponents, id: \.self) { component in
                        Text(component).font(.subheadline)
                    }
                }
            }

            Section("Reference Rationale") {
                Text(result.deterministicRationale)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Line Item Detail")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Dummy DisclaimerBanner redeclaration guard — already declared above
private extension DisclaimerBanner {}
