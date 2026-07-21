// Domain Model: PartMatchRecord — DM-006
// Traces To: FR-013, FR-025, FR-027, AI-SC-006

import Foundation

/// Result of deterministic part matching against canonical dictionaries.
enum MatchStatus: String, Codable {
    case matched
    case partialMatch   = "partial_match"
    case unmatched
    case insufficientData = "insufficient_data"
}

/// Method used to arrive at the match. All methods are deterministic (AI-SC-006).
enum MatchMethod: String, Codable {
    case exactToken     = "exact_token"
    case normalizedAlias = "normalized_alias"
    case ruleBasedToken = "rule_based_token"
    case noMatch        = "no_match"
}

/// Handoff from PartMatchingEngine to VerificationResultAssembler.
struct PartMatchRecord: Codable, Identifiable {
    let matchRecordID: UUID
    let lineItemID: UUID
    let canonicalPartRepresentation: String?
    let matchStatus: MatchStatus
    let matchMethod: MatchMethod
    /// Evidence fragment describing why this match decision was made.
    let traceabilityNote: String

    var id: UUID { matchRecordID }
}
