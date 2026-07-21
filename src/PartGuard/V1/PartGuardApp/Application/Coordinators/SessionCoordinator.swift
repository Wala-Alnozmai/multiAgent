// Application: SessionCoordinator
// Traces To: FR-001, FR-005, FR-010, FR-012, FR-017, FR-025, FR-026, FR-027, FR-028, FR-029, FR-031
// DM-001, NFR-004, NFR-005, NFR-006, NFR-008, NFR-010

import Foundation
import UIKit
import Observation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "SessionCoordinator")

// MARK: - Session State (Observation-based, Swift 5.9+)

@Observable
@MainActor
final class SessionCoordinator {

    // MARK: - Published State

    var activeSession: VerificationSession?
    var activeDocument: SourceDocument?
    var ocrResults: [OCRResult] = []
    var normalizedDocuments: [NormalizedDocument] = []
    var extractedItems: [ExtractedLineItem] = []
    var confirmedItems: [ExtractedLineItem] = []
    var userOverrides: [UserOverride] = []

    // Receipt Verification outputs
    var verificationResults: [VerificationResult] = []
    var verificationSummary: ReceiptVerificationSummary?

    // Estimate Support outputs
    var estimateSupportResults: [EstimateSupportResult] = []
    var estimateSupportSummary: EstimateSupportSummary?

    var isBusy: Bool = false
    var lastError: String?

    // MARK: - Dependencies

    private let registry: LocalDatasetRegistry
    private let repository: SessionArtifactRepository
    private let ocrService: VisionOCRService
    private let renderGateway: DocumentRenderGateway
    private let policy: CapabilityPolicy
    private let overrideEngine: ReviewOverrideEngine
    private let cache: SQLiteComponentCacheStore

    // MARK: - Init

    init(
        registry: LocalDatasetRegistry,
        repository: SessionArtifactRepository,
        ocrService: VisionOCRService,
        renderGateway: DocumentRenderGateway,
        policy: CapabilityPolicy,
        cache: SQLiteComponentCacheStore
    ) {
        self.registry       = registry
        self.repository     = repository
        self.ocrService     = ocrService
        self.renderGateway  = renderGateway
        self.policy         = policy
        self.overrideEngine = ReviewOverrideEngine()
        self.cache          = cache
    }

    // MARK: - Workflow Start (FR-001, FR-005, INPUT-004)

    func startSession(workflow: WorkflowType) async {
        log.info("[SessionCoordinator] ENTER startSession — workflow=\(workflow.rawValue)")
        guard policy.isWorkflowPermitted(workflow) else {
            lastError = "Workflow '\(workflow.rawValue)' is not permitted by capability policy."
            return
        }

        clearState()
        isBusy = true
        defer { isBusy = false }

        let session = VerificationSession(
            workflowType: workflow,
            datasetVersionReferences: registry.currentVersionReferences()
        )

        do {
            try await repository.createSessionFolder(for: session.sessionID)
            try await repository.saveManifest(session)
            activeSession = session
            log.info("[SessionCoordinator] EXIT startSession — sessionID=\(session.sessionID)")
        } catch {
            lastError = "Failed to initialize session: \(error.localizedDescription)"
            log.error("[SessionCoordinator] startSession failed — \(error.localizedDescription)")
        }
    }

    // MARK: - Document Ingestion (FR-002, FR-003, FR-004)

    func ingestImage(_ image: UIImage, workflow: WorkflowType) async {
        guard var session = activeSession else {
            lastError = "No active session. Call startSession first."
            return
        }
        log.info("[SessionCoordinator] ENTER ingestImage — sessionID=\(session.sessionID)")
        isBusy = true
        defer { isBusy = false }

        do {
            let sessionRoot = await repository.sessionRoot(for: session.sessionID)
            let relativePath = try await repository.stageSourceImage(image, for: session.sessionID)
            let doc = SourceDocument(
                documentID: UUID(),
                sourceType: .camera,
                localSandboxPath: relativePath,
                workflowContext: workflow,
                pageCount: 1,
                originalFilename: "capture.jpg",
                importedAt: Date()
            )
            activeDocument = doc
            session.documentReferences.append(doc.documentID)
            session.pipelineStage = .ingested
            session.updatedAt = Date()
            activeSession = session
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] EXIT ingestImage — documentID=\(doc.documentID)")
        } catch {
            lastError = "Ingestion failed: \(error.localizedDescription)"
            log.error("[SessionCoordinator] ingestImage failed — \(error.localizedDescription)")
        }
    }

    // MARK: - OCR Execution (FR-006, FR-025)

    func runOCR() async {
        guard var session = activeSession,
              let document = activeDocument else {
            lastError = "Cannot run OCR: no active session or document."
            return
        }
        log.info("[SessionCoordinator] ENTER runOCR — sessionID=\(session.sessionID)")
        isBusy = true
        defer { isBusy = false }

        do {
            let sessionRoot = await repository.sessionRoot(for: session.sessionID)
            let pages = try await renderGateway.renderPages(for: document, sessionRoot: sessionRoot)
            guard !pages.isEmpty else {
                await transitionToPartialFailure(&session, reason: "No renderable pages found in document.")
                return
            }

            var results: [OCRResult] = []
            for (index, page) in pages.enumerated() {
                let result = try await ocrService.recognizeText(in: page, documentID: document.documentID, pageIndex: index)
                results.append(result)
            }

            ocrResults = results
            session.pipelineStage = .ocrComplete
            session.updatedAt = Date()
            activeSession = session
            try await repository.saveOCRResults(results, for: session.sessionID)
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] EXIT runOCR — pages=\(results.count)")
        } catch {
            lastError = "OCR failed: \(error.localizedDescription)"
            log.error("[SessionCoordinator] runOCR failed — \(error.localizedDescription)")
        }
    }

    // MARK: - Normalization and Extraction (FR-007, FR-008, FR-009)

    func runNormalizationAndExtraction() async {
        guard var session = activeSession,
              !ocrResults.isEmpty else {
            lastError = "Cannot normalize: no OCR results available."
            return
        }
        log.info("[SessionCoordinator] ENTER runNormalizationAndExtraction")
        isBusy = true
        defer { isBusy = false }

        do {
            let ruleSet = registry.normalizationRuleSet ?? defaultNormalizationRuleSet()
            let normEngine = NormalizationEngine(ruleSet: ruleSet)
            let extractEngine = ExtractionEngine()

            var normDocs: [NormalizedDocument] = []
            var allItems: [ExtractedLineItem] = []

            for result in ocrResults {
                let normDoc = normEngine.normalize(ocrResult: result)
                normDocs.append(normDoc)
                let items = extractEngine.extractLineItems(from: normDoc)
                allItems.append(contentsOf: items)
            }

            normalizedDocuments = normDocs
            extractedItems = allItems
            session.pipelineStage = allItems.isEmpty ? .partialOrFailed : .extracted
            session.updatedAt = Date()
            activeSession = session
            try await repository.saveNormalizedDocuments(normDocs, for: session.sessionID)
            try await repository.saveExtractedLineItems(allItems, for: session.sessionID)
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] EXIT runNormalizationAndExtraction — items=\(allItems.count)")
        } catch {
            lastError = "Normalization/extraction failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Review Override (FR-010, FR-011, FR-012)

    func applyUserCorrection(toItemID itemID: UUID, field: String, newValue: String) {
        guard let index = extractedItems.firstIndex(where: { $0.lineItemID == itemID }) else { return }
        let (updated, override) = overrideEngine.applyCorrection(to: extractedItems[index], field: field, newValue: newValue)
        extractedItems[index] = updated
        userOverrides.append(override)
        log.info("[SessionCoordinator] user correction applied — itemID=\(itemID) field=\(field)")
    }

    func confirmAllItems() async {
        guard var session = activeSession else { return }
        confirmedItems = extractedItems.map { overrideEngine.confirmItem($0) }
        session.pipelineStage = .reviewConfirmed
        session.updatedAt = Date()
        activeSession = session

        do {
            try await repository.saveUserOverrides(self.userOverrides, for: session.sessionID)
            try await repository.saveExtractedLineItems(self.confirmedItems, for: session.sessionID)
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] all items confirmed — count=\(self.confirmedItems.count)")
        } catch {
            lastError = "Failed to persist confirmed items: \(error.localizedDescription)"
        }
    }

    // MARK: - Receipt Verification (FR-013, FR-014, FR-015, FR-016, FR-017)

    func runReceiptVerification() async {
        guard var session = activeSession,
              session.workflowType == .receiptVerification,
              session.pipelineStage == .reviewConfirmed else {
            lastError = "Verification requires a confirmed receipt-verification session."
            return
        }
        log.info("[SessionCoordinator] ENTER runReceiptVerification")
        isBusy = true
        defer { isBusy = false }

        do {
            let aliasTable = registry.partAliasTable ?? PartAliasTable(aliases: [:])
            let observations = registry.marketPriceObservations
            let thresholds = registry.comparisonThresholds ?? ComparisonThresholds(
                overpricedFractionThreshold: 0.20,
                underpricedFractionThreshold: 0.30
            )

            let matchEngine   = PartMatchingEngine(aliasTable: aliasTable)
            let priceEngine   = MarketPriceComparisonEngine(observations: observations, thresholds: thresholds)
            let assembler     = VerificationResultAssembler()

            let matchRecords  = matchEngine.matchItems(confirmedItems)
            let compOutputs   = priceEngine.compare(matchRecords: matchRecords, extractedItems: confirmedItems)
            let output        = assembler.assemble(
                sessionID: session.sessionID,
                extractedItems: confirmedItems,
                matchRecords: matchRecords,
                comparisonOutputs: compOutputs
            )

            verificationResults = output.results
            verificationSummary = output.summary
            session.pipelineStage = .verified
            session.updatedAt = Date()
            activeSession = session
            try await repository.saveVerificationResults(output.results, summary: output.summary, for: session.sessionID)
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] EXIT runReceiptVerification — results=\(output.results.count) flagged=\(output.summary.flaggedCount)")
        } catch {
            lastError = "Receipt verification failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Estimate Support (FR-017, FR-022, FR-023, FR-024)

    func runEstimateSupport() async {
        guard var session = activeSession,
              session.workflowType == .estimateSupport,
              session.pipelineStage == .reviewConfirmed else {
            lastError = "Estimate support requires a confirmed estimate-support session."
            return
        }
        log.info("[SessionCoordinator] ENTER runEstimateSupport")
        isBusy = true
        defer { isBusy = false }

        do {
            let diagEngine = DiagnosticReferenceEngine(
                diagnosticCodes: registry.diagnosticCodes,
                diagnosticReferenceRecords: registry.diagnosticReferenceRecords,
                symptomSignals: registry.symptomSignals
            )
            let assembler = EstimateSupportAssembler(capabilityPolicy: policy)
            let output = assembler.assemble(
                sessionID: session.sessionID,
                extractedItems: confirmedItems,
                diagnosticEngine: diagEngine
            )

            estimateSupportResults = output.results
            estimateSupportSummary = output.summary
            session.pipelineStage = .estimateSupported
            session.updatedAt = Date()
            activeSession = session
            try await repository.saveEstimateSupportResults(output.results, summary: output.summary, for: session.sessionID)
            try await repository.saveManifest(session)
            log.info("[SessionCoordinator] EXIT runEstimateSupport — results=\(output.results.count)")
        } catch {
            lastError = "Estimate support failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Helpers

    private func transitionToPartialFailure(_ session: inout VerificationSession, reason: String) async {
        session.pipelineStage = .partialOrFailed
        session.updatedAt = Date()
        activeSession = session
        lastError = reason
        try? await repository.saveManifest(session)
        log.warning("[SessionCoordinator] partial/failure state — reason=\(reason)")
    }

    private func clearState() {
        activeSession = nil
        activeDocument = nil
        ocrResults = []
        normalizedDocuments = []
        extractedItems = []
        confirmedItems = []
        userOverrides = []
        verificationResults = []
        verificationSummary = nil
        estimateSupportResults = []
        estimateSupportSummary = nil
        lastError = nil
    }

    private func defaultNormalizationRuleSet() -> NormalizationRuleSet {
        NormalizationRuleSet(
            abbreviationExpansions: [
                "OIL FLT": "OIL FILTER",
                "BRK PAD": "BRAKE PAD",
                "SPK PLG": "SPARK PLUG",
                "A/F": "AIR FILTER",
                "T/B": "TIMING BELT"
            ],
            currencySymbolMap: ["$": "USD", "€": "EUR", "£": "GBP"],
            stripCharacters: "\u{FFFD}\u{00AD}"
        )
    }
}
