// Tests: EstimateSupportAssemblerTests
// Validates estimate-support result assembly from line items and diagnostic references.
// Covers: FR-017, FR-022, FR-023, FR-024, FR-029, AI-SC-010, UX-005, NFR-006

import XCTest
@testable import PartGuard

final class EstimateSupportAssemblerTests: XCTestCase {

    private let policy    = CapabilityPolicy()
    private var assembler: EstimateSupportAssembler!
    private var engine:   DiagnosticReferenceEngine!
    private let sessionID = UUID()

    private let sampleCodes: [DiagnosticCodeRecord] = [
        DiagnosticCodeRecord(
            code: "P0300",
            standardizedDefinition: "Random/Multiple Cylinder Misfire Detected",
            systemCategory: "Ignition",
            relatedSystemsOrComponents: ["Spark Plug", "Ignition Coil"],
            metadata: ["severity": "high"]
        ),
        DiagnosticCodeRecord(
            code: "P0420",
            standardizedDefinition: "Catalyst System Efficiency Below Threshold",
            systemCategory: "Emissions",
            relatedSystemsOrComponents: ["Catalytic Converter", "Oxygen Sensor"],
            metadata: ["severity": "moderate"]
        )
    ]

    private let sampleSymptoms: [SymptomSignalRecord] = [
        SymptomSignalRecord(
            symptomID: "SYM001",
            symptomLabel: "Rough idle",
            mappedSystemsOrComponents: ["Fuel Injector", "Throttle Body"],
            complaintDerivedMetadata: ["nhtsa_category": "ENGINE AND ENGINE COOLING"]
        )
    ]

    override func setUp() {
        super.setUp()
        engine    = DiagnosticReferenceEngine(diagnosticCodes: sampleCodes, symptomSignals: sampleSymptoms)
        assembler = EstimateSupportAssembler(capabilityPolicy: policy)
    }

    // MARK: - Reference Data Presence (FR-023, FR-024)

    func test_fr023_sparkPlugItem_relatedCodesContainP0300() {
        // "SPARK PLUG" appears in P0300's relatedSystemsOrComponents
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        let codes  = output.results.flatMap(\.relatedDiagnosticCodes).map(\.code)
        XCTAssertTrue(codes.contains("P0300"),
                      "SPARK PLUG line item must reference P0300 diagnostic code (FR-023)")
    }

    func test_fr023_resultHasNonEmptyDeterministicRationale() {
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertFalse(output.results[0].deterministicRationale.isEmpty,
                       "Estimate support result must have non-empty deterministic rationale (FR-023)")
    }

    func test_fr023_rationaleIncludesWordingConstraint() {
        let item       = makeItem(label: "SPARK PLUG")
        let output     = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        let constraint = policy.estimateSupportWordingConstraint()
        XCTAssertTrue(output.results[0].deterministicRationale.contains(constraint),
                      "Rationale must include the CapabilityPolicy wording constraint (AI-SC-010, UX-005)")
    }

    func test_fr023_relatedSystemsOrComponentsNonEmpty_forKnownItem() {
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        // SPARK PLUG → P0300 → relatedSystemsOrComponents includes "Spark Plug", "Ignition Coil"
        XCTAssertFalse(output.results[0].relatedSystemsOrComponents.isEmpty,
                       "Known item must populate relatedSystemsOrComponents (FR-023)")
    }

    func test_fr024_resultPreservesLineItemLabel() {
        let label  = "IGNITION COIL"
        let item   = makeItem(label: label)
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertEqual(output.results[0].estimateLineItemLabel, label,
                       "Result must preserve estimate line item label (FR-024)")
    }

    func test_fr024_resultLineItemIDMatchesInput() {
        let item   = makeItem(label: "OXYGEN SENSOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertEqual(output.results[0].estimateLineItemID, item.lineItemID,
                       "Result must preserve lineItemID from input (FR-024)")
    }

    func test_fr024_multipleItemsProduceOneResultEach() {
        let items  = [makeItem(label: "SPARK PLUG"), makeItem(label: "CATALYTIC CONVERTER")]
        let output = assembler.assemble(sessionID: sessionID, extractedItems: items, diagnosticEngine: engine)
        XCTAssertEqual(output.results.count, 2,
                       "assemble must produce one result per extracted item (FR-024)")
    }

    // MARK: - Partial / No Reference Data (FR-029)

    func test_fr029_unknownLineItem_isMarkedPartialResult() {
        let item   = makeItem(label: "FLUX CAPACITOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertTrue(output.results[0].isPartialResult,
                      "Item with no matching reference data must be marked isPartialResult (FR-029)")
    }

    func test_fr029_unknownLineItem_hasEmptyDiagnosticCodes() {
        let item   = makeItem(label: "FLUX CAPACITOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertTrue(output.results[0].relatedDiagnosticCodes.isEmpty,
                      "Unknown item must have empty relatedDiagnosticCodes (FR-029)")
    }

    func test_fr029_unknownLineItem_hasEmptySymptomSignals() {
        let item   = makeItem(label: "FLUX CAPACITOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertTrue(output.results[0].relatedSymptomSignals.isEmpty,
                      "Unknown item must have empty relatedSymptomSignals (FR-029)")
    }

    func test_fr029_summaryNoDataCountForUnknownItem() {
        let item   = makeItem(label: "FLUX CAPACITOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertGreaterThanOrEqual(output.summary.itemsWithNoData, 1,
                                    "Summary itemsWithNoData must count items with no reference data (FR-029)")
    }

    func test_fr029_emptyItemList_summaryTotalIsZero() {
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [], diagnosticEngine: engine)
        XCTAssertEqual(output.summary.totalLineItems, 0,
                       "Empty input must produce zero total items in summary (FR-029)")
    }

    // MARK: - Workflow Distinction from Receipt Verification (FR-017, FR-022)

    func test_fr017_estimateSupportRationale_containsNoVerificationLanguage() {
        let item     = makeItem(label: "SPARK PLUG")
        let output   = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        let rationale = output.results[0].deterministicRationale.lowercased()
        XCTAssertFalse(rationale.contains("overpriced"),
                       "Estimate support rationale must not contain price-comparison language (FR-017)")
        XCTAssertFalse(rationale.contains("within expected range"),
                       "Estimate support rationale must not contain receipt-verification language (FR-017)")
    }

    func test_fr022_isPartialResult_falseForItemWithReferenceData() {
        // SPARK PLUG has reference data → must NOT be a partial result
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertFalse(output.results[0].isPartialResult,
                       "Item with reference data must NOT be marked partial (FR-022)")
    }

    // MARK: - AI-SC-010: Not a Confirmed Diagnosis

    func test_aisc010_rationalePassesPolicyValidation() {
        let items = [makeItem(label: "SPARK PLUG"), makeItem(label: "CATALYTIC CONVERTER"), makeItem(label: "UNKNOWN X")]
        let output = assembler.assemble(sessionID: sessionID, extractedItems: items, diagnosticEngine: engine)
        for result in output.results {
            XCTAssertTrue(
                policy.validateEstimateSupportRationale(result.deterministicRationale),
                "Assembled rationale must pass CapabilityPolicy validation (AI-SC-010): '\(result.deterministicRationale.prefix(80))'"
            )
        }
    }

    func test_aisc010_rationaleNeverContainsConfirmedDiagnosis() {
        let item   = makeItem(label: "OXYGEN SENSOR")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        for result in output.results {
            XCTAssertFalse(result.deterministicRationale.lowercased().contains("confirmed diagnosis"),
                           "Rationale must never say 'confirmed diagnosis' (AI-SC-010)")
        }
    }

    func test_aisc010_rationaleNeverContainsRecommendedRepair() {
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        for result in output.results {
            XCTAssertFalse(result.deterministicRationale.lowercased().contains("recommended repair"),
                           "Rationale must never say 'recommended repair' (AI-SC-010)")
        }
    }

    // MARK: - Summary Integrity (FR-023)

    func test_fr023_summarySessionIDPreserved() {
        let item   = makeItem(label: "SPARK PLUG")
        let output = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertEqual(output.summary.sessionID, sessionID,
                       "Summary must preserve sessionID (FR-023)")
    }

    func test_fr023_summaryTotalLineItemsMatchesInput() {
        let items  = [makeItem(label: "SPARK PLUG"), makeItem(label: "OIL FILTER"), makeItem(label: "UNKNOWN")]
        let output = assembler.assemble(sessionID: sessionID, extractedItems: items, diagnosticEngine: engine)
        XCTAssertEqual(output.summary.totalLineItems, 3,
                       "Summary totalLineItems must equal input count (FR-023)")
    }

    // MARK: - Determinism (NFR-006)

    func test_nfr006_sameInputProducesSamePartialFlag() {
        let item = makeItem(label: "SPARK PLUG")
        let out1 = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        let out2 = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertEqual(out1.results[0].isPartialResult, out2.results[0].isPartialResult,
                       "Same input must produce same isPartialResult (NFR-006)")
    }

    func test_nfr006_sameInputProducesSameRelatedCodeCount() {
        let item = makeItem(label: "SPARK PLUG")
        let out1 = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        let out2 = assembler.assemble(sessionID: sessionID, extractedItems: [item], diagnosticEngine: engine)
        XCTAssertEqual(out1.results[0].relatedDiagnosticCodes.count,
                       out2.results[0].relatedDiagnosticCodes.count,
                       "Same input must produce same related code count (NFR-006)")
    }

    // MARK: - Helpers

    private func makeItem(label: String) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(),
            pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label,
            candidatePartName: label,
            quantity: nil,
            unitPrice: nil,
            totalPrice: nil,
            editState: .autoExtracted
        )
    }
}
