// Domain Model: EstimateSupportResult — DM-011
// Traces To: FR-017, FR-022, FR-023, FR-024, FR-028, FR-029, AI-SC-010, UX-005

import Foundation

/// Estimate-support output. Represents interpretive reference support ONLY.
/// Must NOT be presented as a confirmed diagnosis or guaranteed repair recommendation (AI-SC-010).
struct EstimateSupportResult: Codable, Identifiable {
    let resultID: UUID
    /// Reference to the estimate line item this result supports.
    let estimateLineItemID: UUID
    let estimateLineItemLabel: String
    /// Diagnostic codes related to this line item from local datasets.
    let relatedDiagnosticCodes: [DiagnosticCodeRecord]
    /// Symptom signals related to this line item from local datasets.
    let relatedSymptomSignals: [SymptomSignalRecord]
    /// Systems or components mapped from diagnostic and symptom references.
    let relatedSystemsOrComponents: [String]
    /// Deterministic rationale — assembled from dataset evidence only. Never free-form generated.
    let deterministicRationale: String
    /// Whether this result represents a partial (incomplete reference data) state.
    let isPartialResult: Bool

    var id: UUID { resultID }
}

/// Session-level estimate support summary.
struct EstimateSupportSummary: Codable {
    let sessionID: UUID
    let totalLineItems: Int
    let itemsWithReferenceData: Int
    let itemsWithPartialData: Int
    let itemsWithNoData: Int
    let producedAt: Date
}
