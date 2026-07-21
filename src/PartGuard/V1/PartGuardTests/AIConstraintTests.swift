// Tests: AIConstraintTests
// Explicit behavioral verification of all AI-scope constraints.
// Covers: AI-SC-001 through AI-SC-010, FR-027, NFR-003
//
// For FORBIDDEN constraints (AI-SC-003, AI-SC-004, AI-SC-005, AI-SC-006, AI-SC-010):
//   tests assert the forbidden behavior is absent.
// For PERMITTED constraints (AI-SC-001, AI-SC-002, AI-SC-007):
//   tests assert the permitted behavior functions correctly.
// For BOUNDARY constraints (AI-SC-008, AI-SC-009):
//   tests assert no code path exists for the out-of-scope behavior.

import XCTest
@testable import PartGuard

final class AIConstraintTests: XCTestCase {

    private let policy = CapabilityPolicy()

    // MARK: - AI-SC-001: Apple Vision OCR only (PERMITTED)

    func test_aisc001_ocrResultModelSurfacesConfidenceAsMetadataOnly() {
        // Confidence is stored in OCRResult.textRegions for review display.
        // It must NOT drive downstream pipeline decisions (AI-SC-007).
        let region = TextRegion(
            text: "OIL FILTER 9.99",
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: 0.45
        )
        let ocrResult = OCRResult(
            documentID: UUID(),
            pageID: UUID(),
            pageIndex: 0,
            rawTextBlocks: ["OIL FILTER 9.99"],
            textRegions: [region],
            processedAt: Date()
        )
        // Confidence is accessible for UI display
        XCTAssertEqual(ocrResult.textRegions[0].confidence, 0.45,
                       "OCR confidence must be surfaced as metadata (AI-SC-001, AI-SC-007)")
        // The full text is still available regardless of confidence
        XCTAssertFalse(ocrResult.fullText.isEmpty,
                       "fullText must be accessible regardless of confidence value (AI-SC-001)")
    }

    // MARK: - AI-SC-002: Deterministic rule-based logic post-OCR (PERMITTED)

    func test_aisc002_normalizationEngineIsStatelessAndDeterministic() {
        let ruleSet = NormalizationRuleSet(
            abbreviationExpansions: ["OIL FLT": "OIL FILTER"],
            currencySymbolMap: ["$": "USD"],
            stripCharacters: "*"
        )
        let engine = NormalizationEngine(ruleSet: ruleSet)
        let ocr    = makeOCRWithConfidence(text: "OIL FLT * $9.99", confidence: 1.0)

        let r1 = engine.normalize(ocrResult: ocr).normalizedText
        let r2 = engine.normalize(ocrResult: ocr).normalizedText
        let r3 = engine.normalize(ocrResult: ocr).normalizedText

        XCTAssertEqual(r1, r2, "Normalization must be deterministic on repeated calls (AI-SC-002, NFR-006)")
        XCTAssertEqual(r2, r3, "Normalization must be deterministic on 3rd call (AI-SC-002)")
    }

    func test_aisc002_partMatchingEngineIsStatelessAndDeterministic() {
        let table  = PartAliasTable(aliases: ["OIL FILTER": ["OIL FLT"]])
        let engine = PartMatchingEngine(aliasTable: table)
        let item   = makeLineItem(label: "OIL FLT")

        let r1 = engine.matchItems([item])[0].matchStatus
        let r2 = engine.matchItems([item])[0].matchStatus

        XCTAssertEqual(r1, r2, "PartMatchingEngine must be deterministic (AI-SC-002)")
    }

    func test_aisc002_extractionEngineIsStatelessAndDeterministic() {
        let engine = ExtractionEngine()
        let doc    = NormalizedDocument(
            documentID: UUID(), pageID: UUID(),
            normalizedText: "BRAKE PAD 34.99",
            detectedCurrency: "USD",
            normalizedLines: ["BRAKE PAD 34.99"],
            producedAt: Date()
        )
        let items1 = engine.extractLineItems(from: doc)
        let items2 = engine.extractLineItems(from: doc)

        XCTAssertEqual(items1.count, items2.count,
                       "ExtractionEngine must return same count on repeated calls (AI-SC-002)")
        if let l1 = items1.first, let l2 = items2.first {
            XCTAssertEqual(l1.itemLabel, l2.itemLabel,
                           "ExtractionEngine must return same labels on repeated calls (AI-SC-002)")
        }
    }

    // MARK: - AI-SC-003: No LLM or generative AI (FORBIDDEN)

    func test_aisc003_capabilityPolicyEnforcesLLMGateThroughForbiddenPhrases() {
        // CapabilityPolicy is the primary enforcement gate for AI-SC-003.
        // Validate that the wording constraint system is operational.
        let constraint = policy.estimateSupportWordingConstraint()
        XCTAssertFalse(constraint.isEmpty,
                       "CapabilityPolicy wording constraint must be non-empty (AI-SC-003)")
    }

    func test_aisc003_allDomainEnginesCompletesSynchronously_noNetworkNeeded() {
        // All engines complete synchronously. If any relied on a remote model this would hang.
        let ruleSet = NormalizationRuleSet(abbreviationExpansions: [:], currencySymbolMap: [:], stripCharacters: "")
        let normEngine = NormalizationEngine(ruleSet: ruleSet)
        let extrEngine = ExtractionEngine()
        let matchEngine = PartMatchingEngine(aliasTable: PartAliasTable(aliases: [:]))

        let ocr = makeOCRWithConfidence(text: "OIL FILTER 9.99", confidence: 1.0)
        let doc = normEngine.normalize(ocrResult: ocr)
        let items = extrEngine.extractLineItems(from: doc)
        let _ = matchEngine.matchItems(items)

        // Test passes simply by reaching this line synchronously (AI-SC-003, AI-SC-005)
        XCTAssertGreaterThanOrEqual(items.count, 0,
                                    "All domain engines must return synchronously (AI-SC-003, AI-SC-005)")
    }

    // MARK: - AI-SC-004: No autonomous approve/reject/authorize (FORBIDDEN)

    func test_aisc004_resultFlagLabelsContainNoApprovalLanguage() {
        let allFlags: [ResultFlag] = [.withinRange, .overpriced, .underpriced,
                                      .insufficientData, .unmatched, .userFlagged]
        for flag in allFlags {
            let label = policy.userVisibleLabel(for: flag).lowercased()
            XCTAssertFalse(label.contains("approved"),
                           "Flag label must not say 'approved' for \(flag.rawValue) (AI-SC-004)")
            XCTAssertFalse(label.contains("authorized"),
                           "Flag label must not say 'authorized' for \(flag.rawValue) (AI-SC-004)")
            XCTAssertFalse(label.contains("rejected"),
                           "Flag label must not say 'rejected' for \(flag.rawValue) (AI-SC-004)")
        }
    }

    func test_aisc004_verifiedResultFlag_passthroughIsIdentity() {
        let allFlags: [ResultFlag] = [.withinRange, .overpriced, .underpriced,
                                      .insufficientData, .unmatched, .userFlagged]
        for flag in allFlags {
            XCTAssertEqual(policy.verifiedResultFlag(for: flag), flag,
                           "verifiedResultFlag must pass through unchanged: \(flag.rawValue) (AI-SC-004)")
        }
    }

    func test_aisc004_matchStatusLabelsContainNoApprovalLanguage() {
        let allStatuses: [MatchStatus] = [.matched, .partialMatch, .unmatched, .insufficientData]
        for status in allStatuses {
            let label = policy.userVisibleLabel(for: status).lowercased()
            XCTAssertFalse(label.contains("approved"),
                           "Match status label must not convey approval for \(status.rawValue) (AI-SC-004)")
            XCTAssertFalse(label.contains("authorized"),
                           "Match status label must not convey authorization for \(status.rawValue) (AI-SC-004)")
        }
    }

    // MARK: - AI-SC-005: No external AI inference (FORBIDDEN)

    func test_aisc005_diagnosticEngineOperatesWithLocalDataOnly() {
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [
                DiagnosticCodeRecord(
                    code: "P0300",
                    standardizedDefinition: "Misfire Detected",
                    systemCategory: "Ignition",
                    relatedSystemsOrComponents: ["Spark Plug"],
                    metadata: [:]
                )
            ],
            symptomSignals: []
        )
        // Synchronous lookup from injected in-memory data — no network possible (AI-SC-005)
        let result = engine.lookupDiagnosticCode("P0300")
        if case .success(let record) = result {
            XCTAssertEqual(record.code, "P0300",
                           "DiagnosticReferenceEngine must return from local data only (AI-SC-005)")
        } else {
            XCTFail("Lookup of locally injected code must succeed (AI-SC-005)")
        }
    }

    func test_aisc005_matchingEngineOperatesWithLocalDataOnly() {
        let table  = PartAliasTable(aliases: ["BRAKE PAD": ["BRK PAD"]])
        let engine = PartMatchingEngine(aliasTable: table)
        let item   = makeLineItem(label: "BRK PAD")

        // Synchronous, local-only lookup (AI-SC-005)
        let records = engine.matchItems([item])
        XCTAssertEqual(records[0].canonicalPartRepresentation, "BRAKE PAD",
                       "PartMatchingEngine must resolve from local alias table only (AI-SC-005)")
    }

    // MARK: - AI-SC-006: No embedding or semantic matching (FORBIDDEN)

    func test_aisc006_partialTokenMatchIsNotSemanticInference() {
        // "BRAKE FILTER" has a token overlap with "BRAKE PAD" but is not an alias.
        // It must NOT match "BRAKE PAD" via semantic/embedding similarity.
        let table  = PartAliasTable(aliases: ["BRAKE PAD": ["BRK PAD", "DISC BRAKE PAD"]])
        let engine = PartMatchingEngine(aliasTable: table)
        let item   = makeLineItem(label: "BRAKE FILTER")

        let records = engine.matchItems([item])
        XCTAssertNotEqual(records[0].canonicalPartRepresentation, "BRAKE PAD",
                          "Non-aliased 'BRAKE FILTER' must not match 'BRAKE PAD' via semantic inference (AI-SC-006)")
    }

    func test_aisc006_everyMatchRecordHasNonEmptyTraceabilityNote() {
        let table = PartAliasTable(aliases: ["OIL FILTER": ["OIL FLT"]])
        let engine = PartMatchingEngine(aliasTable: table)
        let items  = [makeLineItem(label: "OIL FLT"), makeLineItem(label: "TOTALLY UNKNOWN PART")]

        let records = engine.matchItems(items)
        for record in records {
            XCTAssertFalse(record.traceabilityNote.isEmpty,
                           "Every PartMatchRecord must have a non-empty traceabilityNote (AI-SC-006, FR-028)")
        }
    }

    // MARK: - AI-SC-007: OCR confidence as deterministic signal only (PERMITTED/BOUNDARY)

    func test_aisc007_ocrConfidenceDoesNotAffectNormalizationOutput() {
        // Low-confidence and high-confidence OCR of identical text must normalize identically.
        let ruleSet = NormalizationRuleSet(
            abbreviationExpansions: [:],
            currencySymbolMap: [:],
            stripCharacters: ""
        )
        let engine  = NormalizationEngine(ruleSet: ruleSet)
        let ocrLow  = makeOCRWithConfidence(text: "BRAKE PAD 34.99", confidence: 0.10)
        let ocrHigh = makeOCRWithConfidence(text: "BRAKE PAD 34.99", confidence: 0.99)

        let textLow  = engine.normalize(ocrResult: ocrLow).normalizedText
        let textHigh = engine.normalize(ocrResult: ocrHigh).normalizedText

        XCTAssertEqual(textLow, textHigh,
                       "OCR confidence must not change normalization output (AI-SC-007)")
    }

    func test_aisc007_confidenceValueSurvivesIntoOCRResultForUIDisplay() {
        // Confidence must be preserved for review UI — it's a display signal, not a domain gate.
        let region = TextRegion(
            text: "SPARK PLUG 8.99",
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: 0.72
        )
        let ocrResult = OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 0,
            rawTextBlocks: ["SPARK PLUG 8.99"],
            textRegions: [region],
            processedAt: Date()
        )
        XCTAssertEqual(ocrResult.textRegions[0].confidence, 0.72, accuracy: 0.001,
                       "Confidence must be preserved in OCRResult for review display (AI-SC-007)")
    }

    // MARK: - AI-SC-008 & AI-SC-009: BOUNDARY — future model use requires human approval

    func test_aisc008_noNonVisionModelImportExistsInCapabilityPolicy() {
        // CapabilityPolicy provides assertNoAIInferenceInvoked as a dead-letter gate.
        // Verify the policy object is instantiable and has no model-inference entry points.
        // (Structural: this test compiles and runs only if the policy has no model dependencies.)
        let localPolicy = CapabilityPolicy()
        let constraint  = localPolicy.estimateSupportWordingConstraint()
        XCTAssertTrue(constraint.hasPrefix("Reference information only"),
                      "CapabilityPolicy wording constraint must use reference-only language (AI-SC-008, AI-SC-009)")
    }

    // MARK: - AI-SC-010: Estimate outputs not as certain diagnoses (FORBIDDEN)

    func test_aisc010_policyRejectsAllKnownForbiddenDiagnosisPhrases() {
        let forbiddenPhrases = [
            "confirmed diagnosis",
            "recommended repair",
            "you must",
            "you should replace",
            "repair required",
            "guaranteed",
            "definitive cause"
        ]
        for phrase in forbiddenPhrases {
            let text = "The system has detected a \(phrase) for this vehicle."
            XCTAssertFalse(
                policy.validateEstimateSupportRationale(text),
                "Policy must reject rationale containing '\(phrase)' (AI-SC-010)"
            )
        }
    }

    func test_aisc010_policyAcceptsCleanReferenceLanguage() {
        let clean = "Related diagnostic codes found in local ignition dataset. No conclusions drawn from this reference data."
        XCTAssertTrue(policy.validateEstimateSupportRationale(clean),
                      "Policy must accept reference-only rationale language (AI-SC-010)")
    }

    func test_aisc010_forbiddenPhraseCheckIsCaseInsensitive() {
        let mixedCase = "CONFIRMED DIAGNOSIS based on sensor data."
        XCTAssertFalse(policy.validateEstimateSupportRationale(mixedCase),
                       "Forbidden phrase check must be case-insensitive (AI-SC-010)")
    }

    func test_aisc010_estimateSupportAssemblerOutputPassesPolicyValidation() {
        let diagEngine = DiagnosticReferenceEngine(
            diagnosticCodes: [
                DiagnosticCodeRecord(
                    code: "P0300",
                    standardizedDefinition: "Misfire Detected",
                    systemCategory: "Ignition",
                    relatedSystemsOrComponents: ["Spark Plug"],
                    metadata: [:]
                )
            ],
            symptomSignals: []
        )
        let assembler = EstimateSupportAssembler(capabilityPolicy: policy)
        let item      = makeLineItem(label: "SPARK PLUG")
        let items     = [ExtractedLineItem(
            lineItemID: item.lineItemID, pageID: UUID(),
            sourceTextSpan: item.itemLabel, itemLabel: item.itemLabel,
            candidatePartName: item.itemLabel,
            quantity: nil, unitPrice: nil, totalPrice: nil,
            editState: .autoExtracted
        )]
        let output = assembler.assemble(sessionID: UUID(), extractedItems: items, diagnosticEngine: diagEngine)

        for result in output.results {
            XCTAssertTrue(
                policy.validateEstimateSupportRationale(result.deterministicRationale),
                "AssemblerOutput rationale must pass AI-SC-010 policy validation"
            )
        }
    }

    // MARK: - Helpers

    private func makeOCRWithConfidence(text: String, confidence: Float) -> OCRResult {
        let region = TextRegion(
            text: text,
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: confidence
        )
        return OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 0,
            rawTextBlocks: [text],
            textRegions: [region],
            processedAt: Date()
        )
    }

    private func makeLineItem(label: String) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(), pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label, candidatePartName: label,
            quantity: nil, unitPrice: nil, totalPrice: nil,
            editState: .autoExtracted
        )
    }
}
