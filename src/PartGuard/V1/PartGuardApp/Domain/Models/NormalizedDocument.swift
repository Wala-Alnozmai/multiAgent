// Domain Model: NormalizedDocument — DM-004
// Traces To: FR-007, FR-025, FR-027, FR-028

import Foundation

/// Deterministically normalized representation of one OCR page.
struct NormalizedDocument: Codable, Identifiable {
    let documentID: UUID
    let pageID: UUID
    /// Full text after casing, spacing, abbreviation, and character normalization rules.
    let normalizedText: String
    /// Detected currency symbol, if any (e.g. "USD").
    let detectedCurrency: String?
    /// Individual normalized line representations extracted from text.
    let normalizedLines: [String]
    let producedAt: Date

    var id: UUID { pageID }
}
