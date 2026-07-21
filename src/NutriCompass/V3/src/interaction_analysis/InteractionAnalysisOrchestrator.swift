import Foundation

struct InteractionAnalysisOrchestrator {
    private let normalizationStage: IngredientNormalizationStage
    private let groundingStage: TerminologyGroundingStage
    private let evidenceService: ScientificEvidenceIntegrationService
    private let compositionService: EvidenceCompositionService
    private let policyService: PolicyEnforcementService
    private let logger: BoundaryLogger

    init(normalizationStage: IngredientNormalizationStage, groundingStage: TerminologyGroundingStage, evidenceService: ScientificEvidenceIntegrationService, compositionService: EvidenceCompositionService, policyService: PolicyEnforcementService, logger: BoundaryLogger) {
        self.normalizationStage = normalizationStage
        self.groundingStage = groundingStage
        self.evidenceService = evidenceService
        self.compositionService = compositionService
        self.policyService = policyService
        self.logger = logger
    }

    func analyze(request: AnalysisRequest) -> InteractionAnalysisResult {
        logger.log(component: "AnalysisOrchestrationCoordinator", event: "analysis_start", metadata: [
            "sessionID": request.sessionID.uuidString,
            "selectionCount": String(request.selectedRecords.count)
        ])

        let normalizedIngredients = normalizationStage.normalize(records: request.selectedRecords)
        let grounding = groundingStage.ground(normalizedIngredients: normalizedIngredients)
        let retrievalBundle = evidenceService.retrieveEvidence(for: request, normalizedIngredients: normalizedIngredients, grounding: grounding)
        let composedAnalysis = compositionService.compose(request: request, retrievalBundle: retrievalBundle)
        let reviewedPresentation = policyService.review(composed: composedAnalysis)

        let result = InteractionAnalysisResult(
            request: request,
            findings: reviewedPresentation.findings,
            globalUncertaintyNotes: reviewedPresentation.globalUncertaintyNotes,
            normalizedIngredients: normalizedIngredients,
            terminologyGrounding: grounding,
            retrievalBundle: retrievalBundle,
            composedAnalysis: composedAnalysis,
            reviewedPresentation: reviewedPresentation,
            generatedAt: Date()
        )

        logger.log(component: "AnalysisOrchestrationCoordinator", event: "analysis_complete", metadata: [
            "sessionID": request.sessionID.uuidString,
            "findingCount": String(result.findings.count),
            "normalizedCount": String(normalizedIngredients.count),
            "groundingCount": String(grounding.count)
        ])
        return result
    }
}
