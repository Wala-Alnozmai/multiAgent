// Domain Model: DiagnosticJoinResult
// Traces To: FR-018, FR-019, FR-022, FR-023, FR-030, FR-032

import Foundation

/// Deterministic composite output joining an OBD code record with its optional
/// supplemental diagnostic reference record and related symptom mappings.
/// Both the OBD section and the reference section are separately attributable
/// per the architecture update delta (architecture-update.md).
/// MUST NOT be presented as a confirmed diagnosis (AI-SC-010).
struct DiagnosticJoinResult: Codable, Identifiable {
    /// OBD standardized code record from the obd_codes dataset.
    let codeRecord: DiagnosticCodeRecord
    /// Supplemental reference record from the diagnostic_reference dataset.
    /// Nil when no matching entry exists in the reference dataset for this code.
    let referenceRecord: DiagnosticReferenceRecord?
    /// Related symptom signals whose mapped components intersect this code's
    /// related systems or components, derived from the symptoms dataset.
    let relatedSymptoms: [SymptomSignalRecord]

    var id: String { codeRecord.code }
}
