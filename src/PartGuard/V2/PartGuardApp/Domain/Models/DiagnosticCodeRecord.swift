// Domain Model: DiagnosticCodeRecord — DM-009
// Traces To: FR-018, FR-019, FR-022, FR-023, FR-031, FR-032, DHP-008, DHP-010

import Foundation

/// Local OBD diagnostic code record from bundled dataset.
struct DiagnosticCodeRecord: Codable, Identifiable {
    let code: String
    let standardizedDefinition: String
    let systemCategory: String?
    let relatedSystemsOrComponents: [String]
    /// Additional deterministic metadata from diagnostic reference dataset.
    let metadata: [String: String]

    var id: String { code }
}
