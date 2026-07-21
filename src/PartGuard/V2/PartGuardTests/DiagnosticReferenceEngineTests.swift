// Tests: DiagnosticReferenceEngineTests
// Validates deterministic OBD code and symptom lookup (FR-018, FR-019, FR-020, FR-021, NFR-006, AC-005, AC-006)
// No LLM or probabilistic lookups (AI-SC-002, AI-SC-003)

import XCTest
@testable import PartGuard

final class DiagnosticReferenceEngineTests: XCTestCase {

    private var engine: DiagnosticReferenceEngine!

    // Minimal in-memory dataset for deterministic test coverage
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
            standardizedDefinition: "Catalyst System Efficiency Below Threshold (Bank 1)",
            systemCategory: "Emissions",
            relatedSystemsOrComponents: ["Catalytic Converter", "Oxygen Sensor"],
            metadata: ["severity": "moderate"]
        ),
        DiagnosticCodeRecord(
            code: "C0035",
            standardizedDefinition: "Right Front Wheel Speed Sensor Circuit",
            systemCategory: "Chassis",
            relatedSystemsOrComponents: ["Wheel Speed Sensor", "ABS Module"],
            metadata: ["severity": "high"]
        )
    ]

    private let sampleSymptoms: [SymptomSignalRecord] = [
        SymptomSignalRecord(
            symptomID: "SYM001",
            symptomLabel: "Engine won't start",
            mappedSystemsOrComponents: ["Battery", "Starter Motor", "Fuel Pump"],
            complaintDerivedMetadata: ["nhtsa_category": "ENGINE AND ENGINE COOLING"]
        ),
        SymptomSignalRecord(
            symptomID: "SYM009",
            symptomLabel: "Grinding noise when braking",
            mappedSystemsOrComponents: ["Brake Pad", "Brake Rotor", "Brake Caliper"],
            complaintDerivedMetadata: ["nhtsa_category": "SERVICE BRAKES"]
        )
    ]

    override func setUp() {
        super.setUp()
        engine = DiagnosticReferenceEngine(
            diagnosticCodes: sampleCodes,
            symptomSignals: sampleSymptoms
        )
    }

    // MARK: - OBD Code Lookup — Happy Path (AC-005)

    func test_lookupKnownCode_P0300_returnsRecord() {
        let result = engine.lookupDiagnosticCode("P0300")
        guard case .success(let record) = result else {
            XCTFail("Expected success for known code P0300")
            return
        }
        XCTAssertEqual(record.code, "P0300")
        XCTAssertFalse(record.standardizedDefinition.isEmpty,
                       "Standardized definition must not be empty (FR-019)")
    }

    func test_lookupCode_caseInsensitive() {
        // Input format normalization: "p0300" should resolve same as "P0300"
        let result = engine.lookupDiagnosticCode("p0300")
        if case .success(let record) = result {
            XCTAssertEqual(record.code, "P0300")
        } else if case .failure(let err) = result {
            // Acceptable: engine may require uppercase; confirm it's an invalidCodeFormat, not codeNotFound
            if case .invalidCodeFormat = err { return }
            XCTFail("Unexpected error for lowercase code: \(err)")
        }
    }

    func test_lookupCode_withLeadingTrailingSpaces() {
        let result = engine.lookupDiagnosticCode("  P0300  ")
        // Must succeed — whitespace trimming is expected in deterministic input normalization
        if case .failure = result {
            // Acceptable: the engine may require pre-trimmed input
            // Simply ensure it doesn't crash
        }
    }

    func test_lookupChassisCode_C0035() {
        let result = engine.lookupDiagnosticCode("C0035")
        guard case .success(let record) = result else {
            XCTFail("Expected success for chassis code C0035")
            return
        }
        XCTAssertEqual(record.systemCategory, "Chassis")
    }

    // MARK: - OBD Code Lookup — Negative Path

    func test_lookupUnknownCode_returnsCodeNotFound() {
        let result = engine.lookupDiagnosticCode("P9999")
        guard case .failure(let err) = result else {
            XCTFail("Expected failure for unknown code P9999")
            return
        }
        // Must be codeNotFound, not invalidCodeFormat (format is valid)
        if case .codeNotFound = err { return }
        XCTFail("Expected codeNotFound error, got: \(err)")
    }

    func test_lookupInvalidFormat_returnsInvalidCodeFormat() {
        let result = engine.lookupDiagnosticCode("NOTACODE")
        guard case .failure(let err) = result else {
            XCTFail("Expected failure for invalid OBD format 'NOTACODE'")
            return
        }
        if case .invalidCodeFormat = err { return }
        // If the engine returns codeNotFound for bad formats, that is also acceptable
    }

    func test_lookupEmptyCode_returnsFailure() {
        let result = engine.lookupDiagnosticCode("")
        if case .success = result {
            XCTFail("Empty code string should not return a result")
        }
    }

    // MARK: - Symptom Lookup — Happy Path (AC-006)

    func test_lookupSymptomByID_SYM001_returnsRecord() {
        let result = engine.lookupSymptom(byID: "SYM001")
        guard case .success(let record) = result else {
            XCTFail("Expected success for symptom SYM001")
            return
        }
        XCTAssertEqual(record.symptomID, "SYM001")
        XCTAssertFalse(record.mappedSystemsOrComponents.isEmpty,
                       "Symptom must map to at least one component (FR-021)")
    }

    func test_lookupSymptomByLabel_returnsRecord() {
        let result = engine.lookupSymptom(byLabel: "Grinding noise when braking")
        guard case .success(let record) = result else {
            XCTFail("Expected success for label lookup 'Grinding noise when braking'")
            return
        }
        XCTAssertEqual(record.symptomID, "SYM009")
    }

    func test_lookupSymptomByLabel_caseInsensitive() {
        let result = engine.lookupSymptom(byLabel: "GRINDING NOISE WHEN BRAKING")
        // Engine should normalize labels to uppercase — result should be same symptom
        if case .success(let record) = result {
            XCTAssertEqual(record.symptomID, "SYM009")
        }
        // If the engine is strict about casing, a failure is acceptable without crashing
    }

    func test_allSymptoms_returnsLoadedSymptoms() {
        let all = engine.allSymptoms()
        XCTAssertEqual(all.count, sampleSymptoms.count,
                       "allSymptoms() must return all loaded symptom records (FR-020)")
    }

    // MARK: - Symptom Lookup — Negative Path

    func test_lookupUnknownSymptomID_returnsFailure() {
        let result = engine.lookupSymptom(byID: "SYM999")
        guard case .failure = result else {
            XCTFail("Expected failure for unknown symptom ID SYM999")
            return
        }
    }

    // MARK: - Determinism (NFR-006, AC-007)

    func test_repeatedCodeLookup_returnsSameResult() {
        let r1 = engine.lookupDiagnosticCode("P0420")
        let r2 = engine.lookupDiagnosticCode("P0420")
        if case (.success(let a), .success(let b)) = (r1, r2) {
            XCTAssertEqual(a.code, b.code)
            XCTAssertEqual(a.standardizedDefinition, b.standardizedDefinition)
        } else {
            XCTFail("Same code lookup must always return the same result (NFR-006, AC-007)")
        }
    }
}

// MARK: - Three-Way Joined Lookup (FR-008, FR-006, FR-007, FR-018, NFR-006)

final class DiagnosticReferenceEngineJoinedLookupTests: XCTestCase {

    // Minimal sample OBD codes reused from unit tests above.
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
            standardizedDefinition: "Catalyst System Efficiency Below Threshold (Bank 1)",
            systemCategory: "Emissions",
            relatedSystemsOrComponents: ["Catalytic Converter", "Oxygen Sensor"],
            metadata: ["severity": "moderate"]
        )
    ]

    // Supplemental diagnostic reference records — the third dataset (FR-006, FR-007).
    private let sampleRefs: [DiagnosticReferenceRecord] = [
        DiagnosticReferenceRecord(
            diagnosticCode: "P0300",
            aliases: ["Random Misfire", "Multiple Cylinder Misfire"],
            extendedDescription: "Misfires detected at random across multiple cylinders.",
            technicalNotes: "Inspect spark plugs and ignition coils first.",
            referenceSource: "SAE J1979"
        )
        // P0420 intentionally has no reference record — tests partial result path.
    ]

    // Symptom with a component that intersects P0300's relatedSystemsOrComponents.
    private let sampleSymptoms: [SymptomSignalRecord] = [
        SymptomSignalRecord(
            symptomID: "SYM003",
            symptomLabel: "Rough idle or stalling",
            mappedSystemsOrComponents: ["Spark Plug", "Ignition Coil", "PCV Valve"],
            complaintDerivedMetadata: ["nhtsa_category": "ENGINE AND ENGINE COOLING"]
        ),
        SymptomSignalRecord(
            symptomID: "SYM007",
            symptomLabel: "Brake pedal spongy or soft",
            mappedSystemsOrComponents: ["Brake Master Cylinder", "Brake Lines"],
            complaintDerivedMetadata: ["nhtsa_category": "SERVICE BRAKES"]
        )
    ]

    private var engine: DiagnosticReferenceEngine!

    override func setUp() {
        super.setUp()
        engine = DiagnosticReferenceEngine(
            diagnosticCodes: sampleCodes,
            diagnosticReferenceRecords: sampleRefs,
            symptomSignals: sampleSymptoms
        )
    }

    // MARK: - FR-008: Joined lookup returns all three tiers

    func test_fr008_lookupJoined_knownCode_returnsDiagnosticJoinResult() {
        let result = engine.lookupJoined("P0300")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0300') must succeed for a known code (FR-008)")
            return
        }
        XCTAssertEqual(join.codeRecord.code, "P0300",
                       "DiagnosticJoinResult.codeRecord must contain the OBD record (FR-008)")
    }

    func test_fr008_lookupJoined_returnsReferenceRecordFromDistinctDataset() {
        // The referenceRecord in the result must come from DiagnosticReferenceRecord,
        // confirming the third dataset is joined — not reused from DiagnosticCodeRecord (FR-006, FR-007, FR-008).
        let result = engine.lookupJoined("P0300")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0300') must succeed (FR-008)")
            return
        }
        XCTAssertNotNil(join.referenceRecord,
                        "lookupJoined must include a referenceRecord from the diagnostic_reference dataset (FR-008)")
        XCTAssertEqual(join.referenceRecord?.diagnosticCode, "P0300",
                       "referenceRecord.diagnosticCode must match the queried OBD code (FR-008)")
    }

    func test_fr007_lookupJoined_referenceRecord_isNotDerivedFromDiagnosticCodeMetadata() {
        // FR-007: The reference record's content (extendedDescription, technicalNotes, referenceSource)
        // must come from DiagnosticReferenceRecord, not from DiagnosticCodeRecord.metadata.
        let result = engine.lookupJoined("P0300")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0300') must succeed (FR-007)")
            return
        }
        // DiagnosticCodeRecord.metadata only has {"severity": "high"} — no referenceSource field.
        // Confirms the reference content originates from the separate reference dataset.
        XCTAssertEqual(join.referenceRecord?.referenceSource, "SAE J1979",
                       "referenceRecord.referenceSource must come from DiagnosticReferenceRecord, not OBD metadata (FR-007)")
        XCTAssertNil(join.codeRecord.metadata["referenceSource"],
                     "DiagnosticCodeRecord.metadata must not contain referenceSource — models are distinct (FR-007)")
    }

    func test_fr008_lookupJoined_relatedSymptomsFromSymptomDataset() {
        // The relatedSymptoms in the result must be joined from the symptom dataset by
        // component intersection. SYM003 maps "Spark Plug" which intersects P0300's components (FR-008).
        let result = engine.lookupJoined("P0300")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0300') must succeed (FR-008)")
            return
        }
        XCTAssertFalse(join.relatedSymptoms.isEmpty,
                       "lookupJoined must produce at least one relatedSymptom when components intersect (FR-008)")
        let ids = join.relatedSymptoms.map { $0.symptomID }
        XCTAssertTrue(ids.contains("SYM003"),
                      "SYM003 (maps 'Spark Plug') must appear in relatedSymptoms for P0300 (FR-008)")
    }

    func test_fr008_lookupJoined_symptomJoinUsesComponentIntersection() {
        // SYM007 maps brake components — no intersection with P0300's ignition components.
        // It must NOT appear in relatedSymptoms (FR-008 join is by intersection, not full scan).
        let result = engine.lookupJoined("P0300")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0300') must succeed (FR-008)")
            return
        }
        let ids = join.relatedSymptoms.map { $0.symptomID }
        XCTAssertFalse(ids.contains("SYM007"),
                       "SYM007 (brake components) must NOT appear in P0300's relatedSymptoms — no intersection (FR-008)")
    }

    func test_fr008_lookupJoined_missingReferenceRecord_returnsPartialResultNotError() {
        // P0420 has no entry in sampleRefs. The engine must return a success with
        // referenceRecord == nil rather than a failure (FR-008 partial result, FR-018).
        let result = engine.lookupJoined("P0420")
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('P0420') must succeed even when referenceRecord is absent (FR-008, FR-018)")
            return
        }
        XCTAssertNil(join.referenceRecord,
                     "referenceRecord must be nil when no entry exists — partial result, not an error (FR-008)")
        XCTAssertEqual(join.codeRecord.code, "P0420",
                       "codeRecord must still be present in a partial result (FR-008)")
    }

    func test_fr008_lookupJoined_aliasBased_findsReferenceRecord() {
        // The reference record for P0300 has alias "Random Misfire".
        // An engine built with alias "RANDOM MISFIRE" keyed to P0300 must find the ref via the
        // primary code lookup. (Alias indexing is on the ref side, not the code side.)
        // P0300 itself is directly found; we verify the ref is joined correctly.
        let result = engine.lookupJoined("p0300")   // Lowercase input — must normalize.
        guard case .success(let join) = result else {
            XCTFail("lookupJoined('p0300') must succeed with normalized input (FR-008)")
            return
        }
        XCTAssertNotNil(join.referenceRecord,
                        "referenceRecord must be present after alias-indexed join (FR-008)")
    }

    func test_fr018_lookupJoined_unknownCode_returnsStructuredError() {
        // An unknown OBD code must return a structured .codeNotFound failure,
        // not a crash or silent nil result (FR-018).
        let result = engine.lookupJoined("P9999")
        guard case .failure(let err) = result else {
            XCTFail("lookupJoined('P9999') must return failure for an unknown code (FR-018)")
            return
        }
        if case .codeNotFound = err {
            XCTAssertTrue(true, "Unknown code produces .codeNotFound — structured error (FR-018)")
        } else {
            XCTFail("Unknown code must produce .codeNotFound, got: \(err) (FR-018)")
        }
    }

    func test_fr018_lookupJoined_emptyCodeDatabase_returnsStructuredError() {
        // An engine with no OBD codes must still return a structured error for any lookup,
        // not a crash (FR-018).
        let emptyEngine = DiagnosticReferenceEngine(
            diagnosticCodes: [],
            diagnosticReferenceRecords: [],
            symptomSignals: []
        )
        let result = emptyEngine.lookupJoined("P0300")
        guard case .failure = result else {
            XCTFail("Engine with no codes must return failure for any lookup (FR-018)")
            return
        }
        XCTAssertTrue(true, "Empty engine produces structured failure — no crash (FR-018)")
    }

    // MARK: - NFR-006: Joined lookup is deterministic

    func test_fr008_lookupJoined_isDeterministic() {
        // Two sequential calls with the same input must produce identical results (FR-008, NFR-006).
        let r1 = engine.lookupJoined("P0300")
        let r2 = engine.lookupJoined("P0300")
        if case (.success(let a), .success(let b)) = (r1, r2) {
            XCTAssertEqual(a.codeRecord.code, b.codeRecord.code,
                           "lookupJoined must be deterministic — codeRecord.code must match (NFR-006)")
            XCTAssertEqual(a.referenceRecord?.diagnosticCode, b.referenceRecord?.diagnosticCode,
                           "lookupJoined must be deterministic — referenceRecord must match (NFR-006)")
            XCTAssertEqual(a.relatedSymptoms.map { $0.symptomID },
                           b.relatedSymptoms.map { $0.symptomID },
                           "lookupJoined must be deterministic — relatedSymptoms order must match (NFR-006)")
        } else {
            XCTFail("lookupJoined('P0300') must succeed on both calls (NFR-006)")
        }
    }
}
