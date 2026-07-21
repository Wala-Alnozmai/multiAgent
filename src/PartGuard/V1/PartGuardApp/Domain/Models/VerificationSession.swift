// Domain Model: VerificationSession — DM-001
// Traces To: FR-001, FR-005, FR-017, FR-025, FR-026, NFR-004, NFR-008

import Foundation

/// Distinct workflows the app supports. All downstream logic branches on this value.
enum WorkflowType: String, Codable, CaseIterable {
    case receiptVerification = "receipt_verification"
    case estimateSupport     = "estimate_support"
}

/// Explicit stage enum for pipeline progression. Stage artifacts are immutable after write.
enum PipelineStage: String, Codable, CaseIterable {
    case initiated
    case ingested
    case ocrComplete      = "ocr_complete"
    case normalized
    case extracted
    case reviewConfirmed  = "review_confirmed"
    case verified
    case estimateSupported = "estimate_supported"
    case partialOrFailed  = "partial_or_failed"
}

/// Single active session for a document-driven workflow. — NFR-006: same inputs + same datasets → same output.
struct VerificationSession: Codable, Identifiable {
    let sessionID: UUID
    let workflowType: WorkflowType
    let createdAt: Date
    var updatedAt: Date
    var pipelineStage: PipelineStage
    /// Snapshot of dataset versions used. Enables deterministic re-run proof.
    var datasetVersionReferences: [String: String]
    /// Ordered list of document IDs ingested into this session.
    var documentReferences: [UUID]

    var id: UUID { sessionID }

    init(
        sessionID: UUID = UUID(),
        workflowType: WorkflowType,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        pipelineStage: PipelineStage = .initiated,
        datasetVersionReferences: [String: String] = [:],
        documentReferences: [UUID] = []
    ) {
        self.sessionID = sessionID
        self.workflowType = workflowType
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.pipelineStage = pipelineStage
        self.datasetVersionReferences = datasetVersionReferences
        self.documentReferences = documentReferences
    }
}
