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
            title: "Documented Observations",
            disclaimer: "Decision-support only. This screen organizes documented findings, evidence strength, conflicts, and gaps for the supplements you explicitly selected. It does not provide recommendations, safety verdicts, dosing instructions, or treatment advice.",
            selectedRecords: result.request.selectedRecords,
            findings: result.findings,
            globalUncertaintyNotes: result.globalUncertaintyNotes,
            provenanceFooter: "Source labels are preserved from the personal library and bundled reference database throughout selection and analysis."
        )
        logger.log(component: "EvidenceSummaryComposer", event: "compose_complete", metadata: [
            "sessionID": result.request.sessionID.uuidString
        ])
        return presentation
    }
}
