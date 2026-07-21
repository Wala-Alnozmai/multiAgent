// Domain Model: SourceDocument — DM-002
// Traces To: FR-002, FR-003, FR-004, FR-025, API-002, API-003, API-004

import Foundation

/// How the document entered the app.
enum SourceType: String, Codable {
    case camera
    case photoLibrary = "photo_library"
    case fileImport   = "file_import"
}

/// Handoff artifact from IngestionFlow to OCR. References a locally staged asset only.
struct SourceDocument: Codable, Identifiable {
    let documentID: UUID
    let sourceType: SourceType
    /// Relative path inside the session sandbox folder, e.g. "source/original.jpg".
    let localSandboxPath: String
    let workflowContext: WorkflowType
    let pageCount: Int
    let originalFilename: String?
    let importedAt: Date

    var id: UUID { documentID }
}
