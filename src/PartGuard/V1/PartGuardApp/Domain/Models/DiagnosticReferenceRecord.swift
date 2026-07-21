// Domain Model: DiagnosticReferenceRecord
// Traces To: FR-006, FR-007, FR-008, FR-016, DATA-001, DHP-007

import Foundation

/// Distinct diagnostic reference dataset record keyed by normalized diagnostic code.
/// Independent from DiagnosticCodeRecord — loaded from diagnostic_reference/records.json (FR-006, FR-007).
/// Never a proxy for OBD standardized definitions; provides supplemental explanatory reference only.
struct DiagnosticReferenceRecord: Codable, Identifiable {
    /// Normalized diagnostic code this record supplements (e.g. "P0300").
    let diagnosticCode: String
    /// Alternate names, codes, or labels for this diagnostic context.
    let aliases: [String]
    /// Explanatory reference text beyond the OBD standardized definition.
    let extendedDescription: String?
    /// Optional technical notes from reference sources.
    let technicalNotes: String?
    /// Source attribution for this reference entry (e.g. "SAE J1979", "ISO 15031-5").
    let referenceSource: String?

    var id: String { diagnosticCode }
}
