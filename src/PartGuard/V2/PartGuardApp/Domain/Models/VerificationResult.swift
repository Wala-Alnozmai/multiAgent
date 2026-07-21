// Domain Model: VerificationResult — DM-008
// Traces To: FR-015, FR-016, FR-017, FR-028, FR-029, AI-SC-004, AI-SC-010

import Foundation

/// Per-part result flags indicating verification outcome.
enum ResultFlag: String, Codable {
    case withinRange     = "within_range"
    case overpriced
    case underpriced
    case insufficientData = "insufficient_data"
    case unmatched
    case userFlagged     = "user_flagged"
}

/// Per-part verification result. No autonomous repair/purchase decisions (AI-SC-004).
struct VerificationResult: Codable, Identifiable {
    let resultID: UUID
    let lineItemID: UUID
    let matchStatus: MatchStatus
    let canonicalPartRepresentation: String?
    /// Deterministic metric used for comparison, e.g. "median" or "mean".
    let comparisonBasis: String?
    let expectedPriceMetric: Decimal?
    let expectedPriceRangeLow: Decimal?
    let expectedPriceRangeHigh: Decimal?
    let observedDocumentPrice: Decimal?
    /// Fractional deviation: (observed - expected) / expected. Nil when no basis.
    let deviationMeasure: Decimal?
    let resultFlag: ResultFlag
    /// Deterministic rationale assembled from rule outputs and dataset evidence only.
    let rationale: String

    var id: UUID { resultID }
}

/// Receipt-level aggregate summary for the verification workflow.
struct ReceiptVerificationSummary: Codable {
    let sessionID: UUID
    let totalLineItems: Int
    let matchedCount: Int
    let flaggedCount: Int
    let unmatchedCount: Int
    let insufficientDataCount: Int
    let producedAt: Date
}
