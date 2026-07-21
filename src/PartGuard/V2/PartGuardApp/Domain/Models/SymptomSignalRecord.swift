// Domain Model: SymptomSignalRecord — DM-010
// Traces To: FR-020, FR-021, FR-023, FR-031, FR-032, DHP-009

import Foundation

/// Symptom-to-component mapping record derived from NHTSA complaint records.
struct SymptomSignalRecord: Codable, Identifiable {
    let symptomID: String
    let symptomLabel: String
    let mappedSystemsOrComponents: [String]
    /// Complaint-derived metadata for deterministic reference.
    let complaintDerivedMetadata: [String: String]

    var id: String { symptomID }
}
