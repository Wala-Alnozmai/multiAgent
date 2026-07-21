// Application: AppEnvironment
// Traces To: FR-001, FR-026, NFR-004, DD-001, DD-002

import Foundation
import SwiftUI

/// Single shared environment object injected at the root.
/// Owns all service lifetimes and wires dependencies.
@Observable
@MainActor
final class AppEnvironment {

    let sessionCoordinator: SessionCoordinator
    let directLookupCoordinator: DirectLookupCoordinator
    let capabilityPolicy: CapabilityPolicy
    let datasetRegistry: LocalDatasetRegistry
    let componentCache: SQLiteComponentCacheStore

    private(set) var isReady: Bool = false
    private(set) var startupError: String?

    init() {
        let policy   = CapabilityPolicy()
        let registry = LocalDatasetRegistry()
        let repo     = SessionArtifactRepository()
        let ocr      = VisionOCRService()
        let render   = DocumentRenderGateway()
        let cache    = SQLiteComponentCacheStore()

        self.capabilityPolicy   = policy
        self.datasetRegistry    = registry
        self.componentCache     = cache
        self.sessionCoordinator = SessionCoordinator(
            registry: registry,
            repository: repo,
            ocrService: ocr,
            renderGateway: render,
            policy: policy,
            cache: cache
        )
        self.directLookupCoordinator = DirectLookupCoordinator(
            registry: registry,
            policy: policy,
            cache: cache
        )
    }

    /// Load all local datasets at app startup (FR-031, NFR-007).
    func bootstrap() async {
        do {
            try datasetRegistry.loadAll()
            let fingerprint = ComponentCacheSchema.datasetFingerprint(
                from: datasetRegistry.currentVersionReferences()
            )
            componentCache.prepare(
                currentFingerprint: fingerprint,
                schemaVersion: ComponentCacheSchema.currentSchemaVersion
            )
            directLookupCoordinator.loadEngineIfNeeded()
            isReady = true
        } catch {
            startupError = "Failed to load required datasets: \(error.localizedDescription)"
            isReady = false
        }
    }
}
