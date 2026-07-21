import Foundation

struct EvidenceSummaryComposer {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func compose(result: InteractionAnalysisResult) -> AnalysisPresentation {
        logger.log(component: "EvidenceSummaryComposer", event: "compose_start", metadata: [
            "sessionID": result.request.sessionID.uuidString,
            "findingCount": String(result.findings.count)
        ])
        let presentation = AnalysisPresentation(
            title: result.reviewedPresentation.title,
            disclaimer: result.reviewedPresentation.disclaimer,
            selectedRecords: result.reviewedPresentation.selectedRecords,
            findings: result.reviewedPresentation.findings,
            globalUncertaintyNotes: result.reviewedPresentation.globalUncertaintyNotes,
            provenanceFooter: result.reviewedPresentation.provenanceFooter,
            datasetManifestSummary: result.reviewedPresentation.datasetManifestSummary,
            stageNotes: result.reviewedPresentation.stageNotes,
            policyNotes: result.reviewedPresentation.policyNotes
        )
        logger.log(component: "EvidenceSummaryComposer", event: "compose_complete", metadata: [
            "sessionID": result.request.sessionID.uuidString
        ])
        return presentation
    }
}
