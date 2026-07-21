// Domain Model: ExtractedLineItem — DM-005
// Traces To: FR-008, FR-009, FR-025, FR-027, FR-028

import Foundation

/// Whether a field has been user-confirmed, auto-extracted, or overridden.
enum EditState: String, Codable {
    case autoExtracted = "auto_extracted"
    case userConfirmed = "user_confirmed"
    case userCorrected = "user_corrected"
}

/// A candidate line item parsed from a normalized document page.
struct ExtractedLineItem: Codable, Identifiable {
    let lineItemID: UUID
    let pageID: UUID
    /// Original text span from normalized document used for traceability.
    let sourceTextSpan: String
    /// Human-readable label (e.g. "Air Filter", "Labor - Oil Change").
    var itemLabel: String
    /// Candidate normalized part name, if deterministic extraction could identify one.
    var candidatePartName: String?
    var quantity: Double?
    var unitPrice: Decimal?
    var totalPrice: Decimal?
    var editState: EditState

    var id: UUID { lineItemID }
}

/// User override record. Stored separately from raw OCR (DHP-006, AC-008).
struct UserOverride: Codable, Identifiable {
    let overrideID: UUID
    let lineItemID: UUID
    let fieldName: String
    let originalValue: String
    let correctedValue: String
    let overriddenAt: Date

    var id: UUID { overrideID }
}
