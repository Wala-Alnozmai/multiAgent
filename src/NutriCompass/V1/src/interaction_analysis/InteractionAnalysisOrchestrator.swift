import Foundation

struct InteractionAnalysisOrchestrator {
    private let evidenceService: ScientificEvidenceIntegrationService
    private let logger: BoundaryLogger

    init(evidenceService: ScientificEvidenceIntegrationService, logger: BoundaryLogger) {
        self.evidenceService = evidenceService
        self.logger = logger
    }

    func analyze(request: AnalysisRequest) -> InteractionAnalysisResult {
        logger.log(component: "InteractionAnalysisOrchestrator", event: "analysis_start", metadata: [
            "sessionID": request.sessionID.uuidString,
            "selectionCount": String(request.selectedRecords.count)
        ])

        let evidenceRecords = evidenceService.retrieveEvidence(for: request)
        let findings = evidenceRecords.map { evidenceRecord in
            InteractionFinding(
                id: evidenceRecord.id,
                relatedRecords: request.selectedRecords.filter { evidenceRecord.relatedCanonicalNames.contains($0.canonicalName) },
                observedEffect: evidenceRecord.observedEffect,
                summary: evidenceRecord.summary,
                evidenceLevel: evidenceRecord.evidenceLevel,
                conflictingFindings: evidenceRecord.conflictingFindings,
                uncertaintyNotes: evidenceRecord.uncertaintyNotes,
                provenanceCitations: evidenceRecord.provenanceCitations
            )
        }

        let result: InteractionAnalysisResult
        if findings.isEmpty {
            result = InteractionAnalysisResult(
                request: request,
                findings: [InteractionFinding(
                    id: UUID().uuidString,
                    relatedRecords: request.selectedRecords,
                    observedEffect: "No direct bundled evidence record matched the full selected set.",
                    summary: "The local baseline dataset did not contain a documented interaction record for this exact combination.",
                    evidenceLevel: .inconclusive,
                    conflictingFindings: [],
                    uncertaintyNotes: ["This reflects a bundled-data gap rather than a safety or efficacy conclusion.", "No recommendation is generated."],
                    provenanceCitations: ["Local bundled evidence dataset"]
                )],
                globalUncertaintyNotes: ["Analysis is limited to the selected supplements and locally bundled evidence records.", "The app surfaces gaps instead of inferring unsupported conclusions."],
                generatedAt: Date()
            )
        } else {
            result = InteractionAnalysisResult(
                request: request,
                findings: findings,
                globalUncertaintyNotes: ["Findings summarize bundled reference evidence only.", "No personalized safety, dosing, or treatment guidance is generated."],
                generatedAt: Date()
            )
        }

        logger.log(component: "InteractionAnalysisOrchestrator", event: "analysis_complete", metadata: [
            "sessionID": request.sessionID.uuidString,
            "findingCount": String(result.findings.count)
        ])
        return result
    }
}
