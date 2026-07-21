import Foundation

@MainActor
final class ScanReviewViewModel: ObservableObject {
    private let scanProcessingOrchestrator: ScanProcessingOrchestrator
    private let analysisSessionManager: AnalysisSessionManager
    private let logger: BoundaryLogger

    init(scanProcessingOrchestrator: ScanProcessingOrchestrator, analysisSessionManager: AnalysisSessionManager, logger: BoundaryLogger) {
        self.scanProcessingOrchestrator = scanProcessingOrchestrator
        self.analysisSessionManager = analysisSessionManager
        self.logger = logger
    }

    func saveDraft() throws -> SupplementRecord {
        let record = try scanProcessingOrchestrator.saveActiveDraft()
        logger.log(component: "DiscoveryAndSearchPresentationLayer", event: "save_draft_from_review", metadata: [
            "recordID": record.id
        ])
        return record
    }

    func saveDraftAndAddToAnalysis() throws -> SupplementRecord {
        let record = try saveDraft()
        analysisSessionManager.add(record: record)
        logger.log(component: "DiscoveryAndSearchPresentationLayer", event: "save_draft_and_add_to_analysis", metadata: [
            "recordID": record.id
        ])
        return record
    }
}
