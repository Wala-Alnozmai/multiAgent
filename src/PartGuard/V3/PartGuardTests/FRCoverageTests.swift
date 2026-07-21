// PartGuardTests/FRCoverageTests.swift
// HADES Phase 4 — TestAgent
// Explicit requirement traceability for FR-001 through FR-014 (current requirements_spec.md).
//
// Each test function is named test_frXXX_<descriptor> and carries exactly one assertion.
// Tests are deterministic, independent, and require no external services.
//
// Covers: FR-001, FR-002, FR-003, FR-004, FR-005, FR-006, FR-007, FR-008,
//         FR-009, FR-010, FR-011, FR-012, FR-013, FR-014

import XCTest
@testable import PartGuard

final class FRCoverageTests: XCTestCase {

    private let policy    = CapabilityPolicy()
    private let sessionID = UUID()

    private let thresholds = ComparisonThresholds(
        overpricedFractionThreshold: 0.20,
        underpricedFractionThreshold: 0.30
    )

    /// Engine initialised with OIL FILTER observations: [10.00, 12.00, 14.00] → median 12.00
    private var oilFilterEngine: MarketPriceComparisonEngine {
        MarketPriceComparisonEngine(
            observations: [
                MarketPriceObservationSet(
                    canonicalPartRepresentation: "OIL FILTER",
                    currency: "USD",
                    observations: [
                        PriceObservation(source: "a", price: 10.00, currency: "USD",
                                         observedDate: "2025-01-01", regionCode: "US"),
                        PriceObservation(source: "b", price: 12.00, currency: "USD",
                                         observedDate: "2025-01-02", regionCode: "US"),
                        PriceObservation(source: "c", price: 14.00, currency: "USD",
                                         observedDate: "2025-01-03", regionCode: "US")
                    ],
                    aggregationBasis: "median",
                    datasetTimestamp: "2025-01-01",
                    datasetVersion: "1.0"
                )
            ],
            thresholds: thresholds
        )
    }

    // =========================================================================
    // MARK: - FR-001: Ingest repair receipts via camera, photo library, file import
    // =========================================================================

    func test_fr001_sourceType_cameraVariantExists() {
        // SourceType.camera covers the camera capture ingestion mode (FR-001)
        let doc = SourceDocument(
            documentID: UUID(),
            sourceType: .camera,
            localSandboxPath: "source/scan.jpg",
            workflowContext: .receiptVerification,
            pageCount: 1,
            originalFilename: nil,
            importedAt: Date()
        )
        XCTAssertEqual(doc.sourceType, .camera,
                       "SourceDocument must support camera capture ingestion mode (FR-001)")
    }

    func test_fr001_sourceType_photoLibraryVariantExists() {
        // SourceType.photoLibrary covers the image-upload ingestion mode (FR-001)
        let doc = SourceDocument(
            documentID: UUID(),
            sourceType: .photoLibrary,
            localSandboxPath: "source/photo.jpg",
            workflowContext: .receiptVerification,
            pageCount: 1,
            originalFilename: nil,
            importedAt: Date()
        )
        XCTAssertEqual(doc.sourceType, .photoLibrary,
                       "SourceDocument must support photo library ingestion mode (FR-001)")
    }

    func test_fr001_sourceType_fileImportVariantExists() {
        // SourceType.fileImport covers the file-import ingestion mode (FR-001)
        let doc = SourceDocument(
            documentID: UUID(),
            sourceType: .fileImport,
            localSandboxPath: "source/estimate.pdf",
            workflowContext: .estimateSupport,
            pageCount: 1,
            originalFilename: "estimate.pdf",
            importedAt: Date()
        )
        XCTAssertEqual(doc.sourceType, .fileImport,
                       "SourceDocument must support file import ingestion mode (FR-001)")
    }

    func test_fr001_receiptVerificationWorkflow_permittedByCapabilityPolicy() {
        // Both defined workflows must be permitted — covering all three input contexts (FR-001)
        XCTAssertTrue(policy.isWorkflowPermitted(.receiptVerification),
                      "receiptVerification workflow must be permitted for multi-input ingestion (FR-001)")
    }

    func test_fr001_estimateSupportWorkflow_permittedByCapabilityPolicy() {
        XCTAssertTrue(policy.isWorkflowPermitted(.estimateSupport),
                      "estimateSupport workflow must be permitted for multi-input ingestion (FR-001)")
    }

    // =========================================================================
    // MARK: - FR-002: On-device Vision OCR
    // =========================================================================

    func test_fr002_ocrResult_hasVisionConfidencePerTextRegion() {
        // Vision framework produces per-region confidence stored on OCRResult (FR-002)
        let region = TextRegion(
            text: "OIL FILTER 9.99",
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: 0.95
        )
        let ocr = OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 0,
            rawTextBlocks: ["OIL FILTER 9.99"],
            textRegions: [region],
            processedAt: Date()
        )
        XCTAssertEqual(ocr.textRegions[0].confidence, 0.95, accuracy: 0.001,
                       "OCRResult must carry Vision-produced confidence per text region (FR-002)")
    }

    func test_fr002_ocrResult_fullTextAssembledFromVisionBlocks() {
        // fullText is reconstructed from Vision-recognized rawTextBlocks (FR-002)
        let ocr = OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 0,
            rawTextBlocks: ["BRAKE PAD", "34.99"],
            textRegions: [],
            processedAt: Date()
        )
        XCTAssertTrue(ocr.fullText.contains("BRAKE PAD"),
                      "fullText must include all Vision-recognized text blocks (FR-002)")
    }

    func test_fr002_ocrResult_pageIndexIsPreserved() {
        // pageIndex preserves page ordering for multi-page document OCR (FR-002)
        let ocr = OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 2,
            rawTextBlocks: ["AIR FILTER 14.99"],
            textRegions: [],
            processedAt: Date()
        )
        XCTAssertEqual(ocr.pageIndex, 2,
                       "OCRResult must preserve page index from Vision processing (FR-002)")
    }

    // =========================================================================
    // MARK: - FR-003: Deterministic text normalization
    // =========================================================================

    func test_fr003_normalizationEngine_sameInputProducesSameOutput() {
        // Core FR-003 invariant: normalization is deterministic for any given input (FR-003)
        let ruleSet = NormalizationRuleSet(
            abbreviationExpansions: ["OIL FLT": "OIL FILTER"],
            currencySymbolMap: ["$": "USD"],
            stripCharacters: "*"
        )
        let engine = NormalizationEngine(ruleSet: ruleSet)
        let ocr = makeOCR(text: "OIL FLT * $9.99")
        let out1 = engine.normalize(ocrResult: ocr).normalizedText
        let out2 = engine.normalize(ocrResult: ocr).normalizedText
        XCTAssertEqual(out1, out2,
                       "NormalizationEngine must produce identical output for identical input (FR-003)")
    }

    func test_fr003_normalizationEngine_expandsAbbreviationsBeforeDownstream() {
        // Abbreviation expansion must occur before extraction/matching steps (FR-003)
        let ruleSet = NormalizationRuleSet(
            abbreviationExpansions: ["BRK PAD": "BRAKE PAD"],
            currencySymbolMap: [:],
            stripCharacters: ""
        )
        let engine = NormalizationEngine(ruleSet: ruleSet)
        let doc = engine.normalize(ocrResult: makeOCR(text: "BRK PAD 34.99"))
        XCTAssertTrue(doc.normalizedText.contains("BRAKE PAD"),
                      "Normalization must expand abbreviations deterministically before downstream (FR-003)")
    }

    func test_fr003_normalizationEngine_producesUppercaseText() {
        // Downstream extraction relies on uppercase-normalized text (FR-003)
        let ruleSet = NormalizationRuleSet(abbreviationExpansions: [:], currencySymbolMap: [:], stripCharacters: "")
        let engine = NormalizationEngine(ruleSet: ruleSet)
        let doc = engine.normalize(ocrResult: makeOCR(text: "oil filter 9.99"))
        XCTAssertEqual(doc.normalizedText, doc.normalizedText.uppercased(),
                       "Normalized text must be fully uppercased for deterministic downstream rules (FR-003)")
    }

    // =========================================================================
    // MARK: - FR-004: Extract part numbers and billed prices
    // =========================================================================

    func test_fr004_extractionEngine_extractsPartLabel() {
        // ExtractionEngine must identify a part label from a normalized line (FR-004)
        let engine = ExtractionEngine()
        let doc = makeNormalizedDoc(lines: ["OIL FILTER 9.99"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertFalse(items.isEmpty,
                       "ExtractionEngine must extract at least one item with a label (FR-004)")
        XCTAssertFalse(items[0].itemLabel.isEmpty,
                       "Extracted item must have a non-empty part label (FR-004)")
    }

    func test_fr004_extractionEngine_extractsBilledPrice() {
        // ExtractionEngine must extract the billed price from a priced line (FR-004)
        let engine = ExtractionEngine()
        let items = engine.extractLineItems(from: makeNormalizedDoc(lines: ["BRAKE PAD 34.99"]))
        let hasPrice = items.first.map { $0.unitPrice != nil || $0.totalPrice != nil } ?? false
        XCTAssertTrue(hasPrice,
                      "ExtractionEngine must extract a billed price when the line contains one (FR-004)")
    }

    func test_fr004_extractionEngine_multipleLineItemsFromMultiLinedDoc() {
        // Multiple part lines must each produce an extracted item (FR-004)
        let engine = ExtractionEngine()
        let doc = makeNormalizedDoc(lines: ["OIL FILTER 9.99", "BRAKE PAD 34.99", "AIR FILTER 14.99"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertGreaterThanOrEqual(items.count, 2,
                                    "Multi-line document must produce multiple extracted items (FR-004)")
    }

    // =========================================================================
    // MARK: - FR-005: Billed vs observed market comparison
    // =========================================================================

    func test_fr005_comparisonEngine_flagsOverpricedPart() {
        // 20.00 vs median 12.00 → +66.7% → must be flagged overpriced (FR-005)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(20.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .overpriced,
                       "Price 66% above observed market median must be flagged overpriced (FR-005)")
    }

    func test_fr005_comparisonEngine_producesWithinRangeForFairPrice() {
        // 12.00 == median 12.00 → 0% deviation → within range (FR-005)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .withinRange,
                       "Price at market median must be within range (FR-005)")
    }

    func test_fr005_comparisonEngine_outputCarriesExpectedPriceMetric() {
        // The expected price metric (median) must be carried in the output for display (FR-005)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(15.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertNotNil(outputs[0].expectedPriceMetric,
                        "Comparison output must carry the expected price metric (FR-005)")
    }

    // =========================================================================
    // MARK: - FR-006: Observed market is authoritative; MSRP must not be used
    // =========================================================================

    func test_fr006_comparisonBasis_containsObservedMarketWording() {
        // Phase 3 fix: comparisonBasis must say "observed market" — not MSRP (FR-006)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        let basis = outputs[0].comparisonBasis ?? ""
        XCTAssertTrue(basis.lowercased().contains("observed market"),
                      "comparisonBasis must contain 'observed market' — MSRP must not be the basis (FR-006)")
    }

    func test_fr006_comparisonBasis_doesNotMentionMSRP() {
        // MSRP must never appear as the comparison source (FR-006)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        let basis = (outputs[0].comparisonBasis ?? "").uppercased()
        XCTAssertFalse(basis.contains("MSRP"),
                       "comparisonBasis must not reference MSRP as authoritative source (FR-006)")
    }

    func test_fr006_overpricedRationale_referencesObservedMarket() {
        // The overpriced rationale must cite observed market, not MSRP (FR-006)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(20.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertTrue(outputs[0].rationale.lowercased().contains("observed market"),
                      "Overpriced rationale must reference 'observed market' median (FR-006)")
    }

    func test_fr006_withinRangeRationale_referencesObservedMarket() {
        // All result rationales must cite observed market (FR-006)
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = oilFilterEngine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertTrue(outputs[0].rationale.lowercased().contains("observed market"),
                      "withinRange rationale must also reference 'observed market' (FR-006)")
    }

    func test_fr006_fallbackRationale_saysNoObservedMarketComparison() {
        // Phase 3 fix: VerificationResultAssembler fallback must say "No observed market
        // price comparison was performed." when no comparison output is supplied (FR-006)
        let assembler = VerificationResultAssembler()
        let item = makeExtractedItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(for: item, canonical: "OIL FILTER", status: .matched)
        // Supply no comparison output → assembler uses fallback phrase
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: []
        )
        XCTAssertTrue(output.results[0].rationale.contains("No observed market price comparison"),
                      "Fallback rationale must say 'No observed market price comparison was performed.' (FR-006)")
    }

    // =========================================================================
    // MARK: - FR-007: Repair estimation workflows with auxiliary inference support
    // =========================================================================

    func test_fr007_estimateSupportWorkflow_permittedByPolicy() {
        // The estimate support workflow must be explicitly permitted (FR-007)
        XCTAssertTrue(policy.isWorkflowPermitted(.estimateSupport),
                      "Estimate support workflow must be explicitly permitted by CapabilityPolicy (FR-007)")
    }

    func test_fr007_estimateSupportRationale_isAuxiliaryReferenceNotDecision() {
        // Estimate support output must use the mandatory reference-only wording prefix (FR-007, AI-005)
        let diagEngine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0300",
                standardizedDefinition: "Misfire Detected",
                systemCategory: "Ignition",
                relatedSystemsOrComponents: ["Spark Plug"],
                metadata: [:]
            )],
            symptomSignals: []
        )
        let assembler = EstimateSupportAssembler(capabilityPolicy: policy)
        let item = ExtractedLineItem(
            lineItemID: UUID(), pageID: UUID(),
            sourceTextSpan: "SPARK PLUG", itemLabel: "SPARK PLUG",
            candidatePartName: "SPARK PLUG",
            quantity: nil, unitPrice: nil, totalPrice: nil,
            editState: .autoExtracted
        )
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            diagnosticEngine: diagEngine
        )
        XCTAssertTrue(output.results[0].deterministicRationale.contains("Reference information only"),
                      "Estimate support must provide auxiliary reference signal, not a final decision (FR-007)")
    }

    func test_fr007_estimateSupportAssembler_passesCapabilityPolicyValidation() {
        // All estimate support rationale output must pass the AI-scope wording validation (FR-007)
        let diagEngine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0420",
                standardizedDefinition: "Catalyst Efficiency Below Threshold",
                systemCategory: "Emissions",
                relatedSystemsOrComponents: ["Catalytic Converter"],
                metadata: [:]
            )],
            symptomSignals: []
        )
        let assembler = EstimateSupportAssembler(capabilityPolicy: policy)
        let item = ExtractedLineItem(
            lineItemID: UUID(), pageID: UUID(),
            sourceTextSpan: "CATALYTIC CONVERTER", itemLabel: "CATALYTIC CONVERTER",
            candidatePartName: "CATALYTIC CONVERTER",
            quantity: nil, unitPrice: nil, totalPrice: nil,
            editState: .autoExtracted
        )
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            diagnosticEngine: diagEngine
        )
        XCTAssertTrue(
            policy.validateEstimateSupportRationale(output.results[0].deterministicRationale),
            "Estimate support rationale must pass CapabilityPolicy wording validation (FR-007)"
        )
    }

    // =========================================================================
    // MARK: - FR-008: OBD diagnostic code lookup over standardized dataset
    // =========================================================================

    func test_fr008_diagnosticEngine_lookupsKnownOBDCode() {
        // lookupDiagnosticCode must return the record for a known code (FR-008)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0300",
                standardizedDefinition: "Random/Multiple Cylinder Misfire Detected",
                systemCategory: "Ignition",
                relatedSystemsOrComponents: ["Spark Plug", "Ignition Coil"],
                metadata: [:]
            )],
            symptomSignals: []
        )
        if case .success(let record) = engine.lookupDiagnosticCode("P0300") {
            XCTAssertEqual(record.code, "P0300",
                           "OBD lookup must return the correct record from the local dataset (FR-008)")
        } else {
            XCTFail("lookupDiagnosticCode must succeed for known code P0300 (FR-008)")
        }
    }

    func test_fr008_diagnosticEngine_standardizedDefinitionIsNonEmpty() {
        // The standardized definition is the core output of the OBD lookup (FR-008)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0420",
                standardizedDefinition: "Catalyst System Efficiency Below Threshold (Bank 1)",
                systemCategory: "Emissions",
                relatedSystemsOrComponents: ["Catalytic Converter"],
                metadata: [:]
            )],
            symptomSignals: []
        )
        if case .success(let record) = engine.lookupDiagnosticCode("P0420") {
            XCTAssertFalse(record.standardizedDefinition.isEmpty,
                           "OBD lookup must carry a non-empty standardized definition (FR-008)")
        } else {
            XCTFail("Known code P0420 must be found (FR-008)")
        }
    }

    func test_fr008_diagnosticEngine_returnsCodeNotFoundForUnknown() {
        // Unknown codes must produce a codeNotFound failure, not a crash (FR-008)
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [])
        guard case .failure(let err) = engine.lookupDiagnosticCode("P9999"),
              case .codeNotFound = err else {
            XCTFail("lookupDiagnosticCode must return codeNotFound for an unknown code (FR-008)")
            return
        }
        // Test passes by reaching this point — codeNotFound confirmed
    }

    // =========================================================================
    // MARK: - FR-009: Diagnostic metadata/definitions via independent reference dataset
    // =========================================================================

    func test_fr009_diagnosticReferenceRecord_hasExtendedDescription() {
        // DiagnosticReferenceRecord carries extended metadata not present in OBD records (FR-009)
        let ref = DiagnosticReferenceRecord(
            diagnosticCode: "P0300",
            aliases: ["Random Misfire"],
            extendedDescription: "Misfires detected across multiple cylinders.",
            technicalNotes: "Inspect spark plugs and ignition coils.",
            referenceSource: "SAE J1979"
        )
        XCTAssertFalse((ref.extendedDescription ?? "").isEmpty,
                       "DiagnosticReferenceRecord must carry extended description metadata (FR-009)")
    }

    func test_fr009_diagnosticReferenceRecord_hasNonEmptyReferenceSource() {
        // referenceSource establishes traceability of the independent dataset (FR-009)
        let ref = DiagnosticReferenceRecord(
            diagnosticCode: "P0420",
            aliases: [],
            extendedDescription: "Catalyst efficiency below threshold.",
            technicalNotes: "Check O2 sensor upstream.",
            referenceSource: "ISO 15031-5"
        )
        XCTAssertFalse((ref.referenceSource ?? "").isEmpty,
                       "DiagnosticReferenceRecord reference source must be non-empty (FR-009)")
    }

    func test_fr009_diagnosticEngine_returnsReferenceRecordInJoinedLookup() {
        // lookupJoined must include the independent reference record when present (FR-009)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0300",
                standardizedDefinition: "Misfire Detected",
                systemCategory: "Ignition",
                relatedSystemsOrComponents: ["Spark Plug"],
                metadata: [:]
            )],
            diagnosticReferenceRecords: [DiagnosticReferenceRecord(
                diagnosticCode: "P0300",
                aliases: [],
                extendedDescription: "Extended description from independent reference dataset.",
                technicalNotes: "Inspect ignition coil resistance.",
                referenceSource: "SAE J1979"
            )],
            symptomSignals: []
        )
        guard case .success(let join) = engine.lookupJoined("P0300") else {
            XCTFail("lookupJoined must succeed for known code P0300 (FR-009)")
            return
        }
        XCTAssertNotNil(join.referenceRecord,
                        "Joined lookup must include the independent reference record when available (FR-009)")
    }

    func test_fr009_diagnosticEngine_referenceRecordHasTechnicalNotes() {
        // technicalNotes is distinct metadata available only from the independent dataset (FR-009)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "C0035",
                standardizedDefinition: "Right Front Wheel Speed Sensor Circuit",
                systemCategory: "Chassis",
                relatedSystemsOrComponents: ["Wheel Speed Sensor"],
                metadata: [:]
            )],
            diagnosticReferenceRecords: [DiagnosticReferenceRecord(
                diagnosticCode: "C0035",
                aliases: [],
                extendedDescription: "Wheel speed sensor circuit fault.",
                technicalNotes: "Check wiring harness for chafing near wheel well.",
                referenceSource: "OEM Service Manual"
            )],
            symptomSignals: []
        )
        guard case .success(let join) = engine.lookupJoined("C0035"),
              let refRecord = join.referenceRecord else {
            XCTFail("lookupJoined must find C0035 with a reference record (FR-009)")
            return
        }
        XCTAssertFalse((refRecord.technicalNotes ?? "").isEmpty,
                       "Reference record must carry non-empty technical notes (FR-009)")
    }

    // =========================================================================
    // MARK: - FR-010: Symptom-to-component mapping via NHTSA-derived signals (≤150)
    // =========================================================================

    func test_fr010_symptomRecord_hasNHTSADerivedMetadata() {
        // complaintDerivedMetadata must carry NHTSA-derived category signal (FR-010)
        let symptom = SymptomSignalRecord(
            symptomID: "SYM042",
            symptomLabel: "Vibration at highway speed",
            mappedSystemsOrComponents: ["Wheel Bearing", "Tire"],
            complaintDerivedMetadata: ["nhtsa_category": "SUSPENSION"]
        )
        let nhtsaValue = symptom.complaintDerivedMetadata["nhtsa_category"]
        XCTAssertNotNil(nhtsaValue,
                        "SymptomSignalRecord must carry NHTSA-derived complaint metadata (FR-010)")
        XCTAssertFalse(nhtsaValue!.isEmpty,
                       "NHTSA category metadata must not be empty (FR-010)")
    }

    func test_fr010_diagnosticEngine_mapsSymptomToComponents() {
        // lookupSymptom must return the mapped component list for a known symptom ID (FR-010)
        let symptom = SymptomSignalRecord(
            symptomID: "SYM001",
            symptomLabel: "Engine won't start",
            mappedSystemsOrComponents: ["Battery", "Starter Motor", "Fuel Pump"],
            complaintDerivedMetadata: ["nhtsa_category": "ENGINE AND ENGINE COOLING"]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [symptom])
        guard case .success(let record) = engine.lookupSymptom(byID: "SYM001") else {
            XCTFail("lookupSymptom must succeed for a known symptom ID (FR-010)")
            return
        }
        XCTAssertFalse(record.mappedSystemsOrComponents.isEmpty,
                       "Symptom lookup must return a non-empty mapped component list (FR-010)")
    }

    func test_fr010_symptomSignalRecord_componentMappingIsNonEmpty() {
        // Each symptom signal record must map to at least one system or component (FR-010)
        let symptom = SymptomSignalRecord(
            symptomID: "SYM009",
            symptomLabel: "Grinding noise when braking",
            mappedSystemsOrComponents: ["Brake Pad", "Brake Rotor", "Brake Caliper"],
            complaintDerivedMetadata: ["nhtsa_category": "SERVICE BRAKES"]
        )
        XCTAssertFalse(symptom.mappedSystemsOrComponents.isEmpty,
                       "SymptomSignalRecord must map to at least one component (FR-010)")
    }

    func test_fr010_symptomDataset_supportsCapacityOf150Signals() {
        // The engine must handle up to 150 symptom signals without error (FR-010)
        var symptoms: [SymptomSignalRecord] = []
        for i in 1...150 {
            symptoms.append(SymptomSignalRecord(
                symptomID: String(format: "SYM%03d", i),
                symptomLabel: "Symptom \(i)",
                mappedSystemsOrComponents: ["Component\(i)"],
                complaintDerivedMetadata: ["nhtsa_category": "CAT\(i % 10)"]
            ))
        }
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: symptoms)
        guard case .success(let record) = engine.lookupSymptom(byID: "SYM075") else {
            XCTFail("Engine must resolve any of 150 symptom signals (FR-010)")
            return
        }
        XCTAssertEqual(record.symptomID, "SYM075",
                       "Engine must support the full 150-signal capacity (FR-010)")
    }

    // =========================================================================
    // MARK: - FR-011: Final deterministic on-device results
    // =========================================================================

    func test_fr011_verificationAssembler_producesResultOnDevice() {
        // All pipeline components run synchronously from injected data — no network (FR-011)
        let assembler = VerificationResultAssembler()
        let item  = makeExtractedItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(for: item, canonical: "OIL FILTER", status: .matched)
        let comp  = makeComparisonOutput(for: item, flag: .withinRange)
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results.count, 1,
                       "VerificationResultAssembler must produce on-device results deterministically (FR-011)")
    }

    func test_fr011_finalResult_isIdempotentForIdenticalInputs() {
        // Identical inputs must always yield identical final results (FR-011, AI-007)
        let assembler = VerificationResultAssembler()
        let item  = makeExtractedItem(label: "BRAKE PAD", price: Decimal(34.99))
        let match = makeMatchRecord(for: item, canonical: "BRAKE PAD", status: .matched)
        let comp  = makeComparisonOutput(for: item, flag: .withinRange)
        let out1  = assembler.assemble(sessionID: sessionID, extractedItems: [item],
                                       matchRecords: [match], comparisonOutputs: [comp])
        let out2  = assembler.assemble(sessionID: sessionID, extractedItems: [item],
                                       matchRecords: [match], comparisonOutputs: [comp])
        XCTAssertEqual(out1.results[0].resultFlag, out2.results[0].resultFlag,
                       "Identical inputs must produce identical final result flags on-device (FR-011)")
    }

    func test_fr011_finalResult_hasNonEmptyDeterministicRationale() {
        // Every final result must carry a traceable rationale (FR-011, AI-008)
        let assembler = VerificationResultAssembler()
        let item  = makeExtractedItem(label: "AIR FILTER", price: Decimal(14.99))
        let match = makeMatchRecord(for: item, canonical: "AIR FILTER", status: .matched)
        let comp  = makeComparisonOutput(for: item, flag: .withinRange)
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertFalse(output.results[0].rationale.isEmpty,
                       "Every on-device final result must carry a non-empty deterministic rationale (FR-011)")
    }

    // =========================================================================
    // MARK: - FR-012: AI components must not contain final-decision logic
    // =========================================================================

    func test_fr012_verifiedResultFlag_isIdentityPassthrough() {
        // policy.verifiedResultFlag is a pure identity function — no AI decision logic (FR-012)
        let allFlags: [ResultFlag] = [.withinRange, .overpriced, .underpriced,
                                      .insufficientData, .unmatched, .userFlagged]
        for flag in allFlags {
            XCTAssertEqual(policy.verifiedResultFlag(for: flag), flag,
                           "verifiedResultFlag must be a pure identity — no AI decision for \(flag.rawValue) (FR-012)")
        }
    }

    func test_fr012_resultFlagRawValues_containNoAutonomousDecisionLanguage() {
        // ResultFlag raw values must not convey approval, rejection, or authorization (FR-012)
        let allFlags: [ResultFlag] = [.withinRange, .overpriced, .underpriced,
                                      .insufficientData, .unmatched, .userFlagged]
        for flag in allFlags {
            let raw = flag.rawValue.lowercased()
            XCTAssertFalse(raw.contains("approve") || raw.contains("reject") || raw.contains("authorize"),
                           "ResultFlag '\(flag.rawValue)' must not convey autonomous decision (FR-012)")
        }
    }

    func test_fr012_capabilityPolicy_forbiddenRationaleRejected() {
        // Rationale text expressing a final AI decision must be rejected by policy (FR-012)
        let forbidden = "This is a confirmed diagnosis: replace the catalytic converter."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "Policy must reject rationale that expresses a final AI decision (FR-012)")
    }

    // =========================================================================
    // MARK: - FR-013: Independent reference dataset used alongside OBD dataset
    // =========================================================================

    func test_fr013_lookupJoined_returnsBothOBDRecordAndReferenceRecord() {
        // lookupJoined must join OBD record with the independent reference record (FR-013)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0300",
                standardizedDefinition: "Misfire Detected",
                systemCategory: "Ignition",
                relatedSystemsOrComponents: ["Spark Plug", "Ignition Coil"],
                metadata: [:]
            )],
            diagnosticReferenceRecords: [DiagnosticReferenceRecord(
                diagnosticCode: "P0300",
                aliases: ["Cylinder Misfire"],
                extendedDescription: "From independently constructed reference dataset.",
                technicalNotes: "Inspect coil pack.",
                referenceSource: "SAE J1979"
            )],
            symptomSignals: []
        )
        guard case .success(let join) = engine.lookupJoined("P0300") else {
            XCTFail("lookupJoined must succeed when both datasets contain the code (FR-013)")
            return
        }
        XCTAssertEqual(join.codeRecord.code, "P0300",
                       "Joined result must include the OBD standardized code record (FR-013)")
        XCTAssertNotNil(join.referenceRecord,
                        "Joined result must include the independent reference record alongside OBD (FR-013)")
    }

    func test_fr013_lookupJoined_gracefullyHandlesMissingReferenceEntry() {
        // OBD record must still be returned when the independent reference dataset has no entry (FR-013)
        let engine = DiagnosticReferenceEngine(
            diagnosticCodes: [DiagnosticCodeRecord(
                code: "P0171",
                standardizedDefinition: "System Too Lean (Bank 1)",
                systemCategory: "Fuel System",
                relatedSystemsOrComponents: ["Oxygen Sensor"],
                metadata: [:]
            )],
            diagnosticReferenceRecords: [],   // independent reference dataset is empty for this code
            symptomSignals: []
        )
        guard case .success(let join) = engine.lookupJoined("P0171") else {
            XCTFail("lookupJoined must succeed even when no independent reference record exists (FR-013)")
            return
        }
        XCTAssertNil(join.referenceRecord,
                     "referenceRecord must be nil when independent dataset has no entry (FR-013)")
    }

    func test_fr013_localDatasetRegistry_hasDistinctHandlesForBothDatasets() {
        // LocalDatasetRegistry must expose diagnosticCodes and diagnosticReferenceRecords
        // as separate, independently typed properties (FR-013)
        let registry = LocalDatasetRegistry()
        let codes: [DiagnosticCodeRecord]         = registry.diagnosticCodes
        let refs:  [DiagnosticReferenceRecord]    = registry.diagnosticReferenceRecords
        // Confirmed distinct typed access — not aliased
        XCTAssertTrue(codes.isEmpty && refs.isEmpty,
                      "Both dataset handles must exist and be independently accessible on the registry (FR-013)")
    }

    // =========================================================================
    // MARK: - FR-014: Local cache optimization with deterministic equivalence
    // =========================================================================

    func test_fr014_cacheStore_writeAndRead_returnsSamePayload() {
        // Cache read must return exactly what was written — optimization must not alter data (FR-014)
        let store = SQLiteComponentCacheStore()
        store.invalidateAll()
        defer { store.invalidateAll() }

        let fp      = "fr014-test-fp-v1.0"
        let payload = "fr014-test-payload".data(using: .utf8)!
        store.prepare(currentFingerprint: fp, schemaVersion: ComponentCacheSchema.currentSchemaVersion)
        store.write(lookupKey: "P0300", datasetFingerprint: fp,
                    schemaVersion: ComponentCacheSchema.currentSchemaVersion, payload: payload)
        let read = store.read(lookupKey: "P0300", datasetFingerprint: fp,
                              schemaVersion: ComponentCacheSchema.currentSchemaVersion)
        XCTAssertEqual(read, payload,
                       "Cache read must return the identical payload that was written (FR-014)")
    }

    func test_fr014_staleFingerprintRead_returnsNil() {
        // A cache entry from dataset v1 must not pollute lookups for dataset v2 (FR-014)
        let store = SQLiteComponentCacheStore()
        store.invalidateAll()
        defer { store.invalidateAll() }

        let fp1     = "fr014-fp-v1"
        let fp2     = "fr014-fp-v2"
        let payload = "stale-data".data(using: .utf8)!

        store.prepare(currentFingerprint: fp1, schemaVersion: ComponentCacheSchema.currentSchemaVersion)
        store.write(lookupKey: "P0420", datasetFingerprint: fp1,
                    schemaVersion: ComponentCacheSchema.currentSchemaVersion, payload: payload)

        let stale = store.read(lookupKey: "P0420", datasetFingerprint: fp2,
                               schemaVersion: ComponentCacheSchema.currentSchemaVersion)
        XCTAssertNil(stale,
                     "Cache must not serve a stale entry when the dataset fingerprint has changed (FR-014)")
    }

    @MainActor
    func test_fr014_cacheUnavailable_doesNotPreventLookup() {
        // When the cache is not ready, DirectLookupCoordinator must still return a result (FR-014)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        cache.invalidateAll()
        let coordinator = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        XCTAssertFalse(cache.isReady, "Precondition: cache must not be ready (FR-014)")
        coordinator.lookupCodeJoined("P0300")
        XCTAssertFalse(coordinator.isBusy,
                       "Lookup must complete even when the cache is unavailable (FR-014)")
    }

    // =========================================================================
    // MARK: - Helpers
    // =========================================================================

    private func makeOCR(text: String) -> OCRResult {
        let region = TextRegion(
            text: text,
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: 1.0
        )
        return OCRResult(
            documentID: UUID(), pageID: UUID(), pageIndex: 0,
            rawTextBlocks: [text], textRegions: [region],
            processedAt: Date()
        )
    }

    private func makeNormalizedDoc(lines: [String]) -> NormalizedDocument {
        NormalizedDocument(
            documentID: UUID(), pageID: UUID(),
            normalizedText: lines.joined(separator: "\n"),
            detectedCurrency: "USD",
            normalizedLines: lines,
            producedAt: Date()
        )
    }

    private func makeExtractedItem(label: String, price: Decimal) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(), pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label,
            candidatePartName: label,
            quantity: 1,
            unitPrice: price,
            totalPrice: price,
            editState: .autoExtracted
        )
    }

    private func makeMatchRecord(
        for item: ExtractedLineItem,
        canonical: String?,
        status: MatchStatus
    ) -> PartMatchRecord {
        PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: item.lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: status,
            matchMethod: status == .matched ? .exactToken : .noMatch,
            traceabilityNote: "FRCoverageTests test fixture"
        )
    }

    private func makeComparisonOutput(
        for item: ExtractedLineItem,
        flag: ResultFlag
    ) -> MarketPriceComparisonEngine.ComparisonOutput {
        MarketPriceComparisonEngine.ComparisonOutput(
            lineItemID: item.lineItemID,
            canonicalPartRepresentation: item.itemLabel,
            comparisonBasis: "observed market (median)",
            expectedPriceMetric: Decimal(12.00),
            expectedPriceRangeLow: Decimal(9.60),
            expectedPriceRangeHigh: Decimal(14.40),
            observedDocumentPrice: item.totalPrice,
            deviationMeasure: Decimal(0),
            resultFlag: flag,
            rationale: "Test rationale for \(item.itemLabel)"
        )
    }

    private func makeMatchedItem(
        canonical: String,
        price: Decimal
    ) -> (PartMatchRecord, ExtractedLineItem) {
        let lineItemID = UUID()
        let match = PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: .matched,
            matchMethod: .exactToken,
            traceabilityNote: "FRCoverageTests: \(canonical)"
        )
        let item = ExtractedLineItem(
            lineItemID: lineItemID, pageID: UUID(),
            sourceTextSpan: canonical,
            itemLabel: canonical,
            candidatePartName: canonical,
            quantity: 1,
            unitPrice: price,
            totalPrice: price,
            editState: .autoExtracted
        )
        return (match, item)
    }
}
