import Combine
import Foundation

@MainActor
final class AnalysisViewModel: ObservableObject {
    @Published private(set) var presentation: AnalysisPresentation?
    @Published private(set) var statusMessage = "Select at least two supplements to run a documented interaction summary."
    @Published private(set) var isRunning = false

    private let analysisSessionManager: AnalysisSessionManager
    private let orchestrator: InteractionAnalysisOrchestrator
    private let composer: EvidenceSummaryComposer
    private let logger: BoundaryLogger

    init(analysisSessionManager: AnalysisSessionManager, orchestrator: InteractionAnalysisOrchestrator, composer: EvidenceSummaryComposer, logger: BoundaryLogger) {
        self.analysisSessionManager = analysisSessionManager
        self.orchestrator = orchestrator
        self.composer = composer
        self.logger = logger
    }

    func runAnalysis() {
        guard let request = analysisSessionManager.makeRequest() else {
            statusMessage = "Choose at least two supplements before running analysis."
            return
        }

        isRunning = true
        let result = orchestrator.analyze(request: request)
        presentation = composer.compose(result: result)
        statusMessage = "Analysis updated for the current explicit selection set."
        isRunning = false
        logger.log(component: "AnalysisPresentationLayer", event: "run_analysis", metadata: [
            "sessionID": request.sessionID.uuidString,
            "selectionCount": String(request.selectedRecords.count)
        ])
    }
}
