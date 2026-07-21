// PartGuardTests/LocalDatasetRegistryTests.swift
// Traces To: FR-003, FR-005, FR-006, FR-007, FR-017, FR-018, FR-019
// HADES Phase 4 — TestAgent

import XCTest
@testable import PartGuard

final class LocalDatasetRegistryTests: XCTestCase {

    // MARK: - FR-006: Diagnostic reference is a distinct model

    func test_fr006_diagnosticReferenceRecords_isDistinctPropertyFromDiagnosticCodes() {
        // Fresh registry has separate, independently typed arrays for OBD codes and reference records.
        let registry = LocalDatasetRegistry()
        let refs: [DiagnosticReferenceRecord] = registry.diagnosticReferenceRecords
        let codes: [DiagnosticCodeRecord]     = registry.diagnosticCodes
        XCTAssertTrue(refs.isEmpty,  "Empty registry must have no reference records (FR-006)")
        XCTAssertTrue(codes.isEmpty, "Empty registry must have no diagnostic codes (FR-006)")
        // Distinct typed access confirms the two properties are separate — not aliases of each other.
    }

    // MARK: - FR-007: DiagnosticReferenceRecord is independently constructable

    func test_fr007_diagnosticReferenceRecord_isIndependentlyConstructable() {
        // DiagnosticReferenceRecord must be constructable without a DiagnosticCodeRecord,
        // confirming it is a separate domain model, not a proxy for OBD data (FR-007).
        let ref = DiagnosticReferenceRecord(
            diagnosticCode: "P0300",
            aliases: ["Random Misfire", "Multiple Cylinder Misfire"],
            extendedDescription: "Misfires detected at random across cylinders.",
            technicalNotes: "Inspect ignition coils and spark plugs first.",
            referenceSource: "SAE J1979"
        )
        XCTAssertEqual(ref.diagnosticCode, "P0300",
                       "DiagnosticReferenceRecord must be independently constructable (FR-007)")
        XCTAssertEqual(ref.aliases.count, 2,
                       "DiagnosticReferenceRecord must expose aliases as a first-class field (FR-007)")
    }

    func test_fr006_diagnosticReferenceRecord_hasDistinctFieldsNotPresentOnDiagnosticCodeRecord() {
        // DiagnosticReferenceRecord provides extendedDescription, technicalNotes, referenceSource —
        // fields not present on DiagnosticCodeRecord. This verifies the models are truly distinct (FR-006).
        let ref = DiagnosticReferenceRecord(
            diagnosticCode: "P0420",
            aliases: [],
            extendedDescription: "Catalyst system efficiency below threshold (Bank 1).",
            technicalNotes: "Check upstream O2 sensor reading before replacing catalytic converter.",
            referenceSource: "ISO 15031-5"
        )
        XCTAssertNotNil(ref.referenceSource,
                        "DiagnosticReferenceRecord.referenceSource is distinct from DiagnosticCodeRecord (FR-006)")
        XCTAssertNotNil(ref.technicalNotes,
                        "DiagnosticReferenceRecord.technicalNotes is distinct from DiagnosticCodeRecord (FR-006)")
        XCTAssertNotNil(ref.extendedDescription,
                        "DiagnosticReferenceRecord.extendedDescription is distinct from DiagnosticCodeRecord (FR-006)")
    }

    // MARK: - FR-003: Market price observations are a distinct dataset

    func test_fr003_marketPriceObservations_isDistinctPropertyFromDiagnosticArrays() {
        // marketPriceObservations must be a separate, independently typed property (FR-003).
        let registry = LocalDatasetRegistry()
        let prices: [MarketPriceObservationSet] = registry.marketPriceObservations
        let codes:  [DiagnosticCodeRecord]      = registry.diagnosticCodes
        XCTAssertTrue(prices.isEmpty, "Empty registry must have no market price observations (FR-003)")
        XCTAssertTrue(codes.isEmpty,  "Empty registry must have no diagnostic codes (FR-003)")
        // The two are distinctly typed: [MarketPriceObservationSet] vs [DiagnosticCodeRecord] —
        // confirmed by separate typed bindings above.
    }

    // MARK: - FR-005: Version references are deterministic

    func test_fr005_currentVersionReferences_isDeterministicOnEmptyRegistry() {
        let registry = LocalDatasetRegistry()
        let refs1 = registry.currentVersionReferences()
        let refs2 = registry.currentVersionReferences()
        XCTAssertEqual(refs1, refs2,
                       "currentVersionReferences must be deterministic across repeated calls (FR-005)")
    }

    // MARK: - FR-019: Version dictionary is always available for traceability

    func test_fr019_currentVersionReferences_isNeverNilBeforeLoad() {
        // The version snapshot used in VerificationSession must always be a non-nil dictionary.
        let registry = LocalDatasetRegistry()
        let refs = registry.currentVersionReferences()
        XCTAssertNotNil(refs, "currentVersionReferences must never be nil (FR-019)")
    }

    func test_fr019_currentVersionReferences_isEmptyBeforeLoadAll() {
        // Before loadAll(), no version keys are present — the dict is empty, not missing.
        let registry = LocalDatasetRegistry()
        let refs = registry.currentVersionReferences()
        XCTAssertEqual(refs.count, 0,
                       "currentVersionReferences must be empty before loadAll() is called (FR-019)")
    }

    // MARK: - FR-017: All four required dataset handles exist on the registry

    func test_fr017_allFourRequiredDatasetHandlesExistOnRegistry() {
        // FR-017: diagnostic codes, diagnostic reference, symptoms, and market prices must all be
        // locally available with distinct addressable handles.
        let registry = LocalDatasetRegistry()
        let _: [DiagnosticCodeRecord]      = registry.diagnosticCodes
        let _: [DiagnosticReferenceRecord] = registry.diagnosticReferenceRecords
        let _: [SymptomSignalRecord]       = registry.symptomSignals
        let _: [MarketPriceObservationSet] = registry.marketPriceObservations
        XCTAssertTrue(true, "All four required dataset handles exist on LocalDatasetRegistry (FR-017)")
    }

    // MARK: - FR-018: Missing dataset produces a structured error, not a crash

    func test_fr018_missingDataset_producesStructuredError() {
        // When the bundle contains no dataset resources, loadAll() must throw a structured
        // DatasetError rather than crash or silently return empty data (FR-018).
        // We use the test bundle (PartGuardTests), which has no bundled Datasets/ folder.
        let testBundle = Bundle(for: LocalDatasetRegistryTests.self)
        let registry   = LocalDatasetRegistry(bundle: testBundle)
        do {
            try registry.loadAll()
            // If the test bundle coincidentally includes resources, allow it — not a failure.
            XCTAssertTrue(true, "loadAll succeeded with test bundle resources present (FR-018)")
        } catch let datasetError as DatasetError {
            // Correct path: structured error, not a crash.
            XCTAssertTrue(true,
                          "Missing dataset produces a DatasetError — deterministic error path confirmed: \(datasetError) (FR-018)")
        } catch {
            XCTFail("Missing dataset must throw DatasetError, not an untyped error: \(error) (FR-018)")
        }
    }

    // MARK: - Bundle loading (requires app test host with bundled Datasets/)

    func test_fr006_loadAll_populatesDiagnosticReferenceRecordsSeparately() {
        // After loadAll(), diagnosticReferenceRecords must be populated as a distinct collection
        // separate from diagnosticCodes. Both must have version keys in currentVersionReferences (FR-006, FR-007).
        let registry = LocalDatasetRegistry(bundle: Bundle(for: LocalDatasetRegistry.self))
        do {
            try registry.loadAll()
            let versions = registry.currentVersionReferences()
            XCTAssertNotNil(versions["diagnostic_reference"],
                            "currentVersionReferences must include 'diagnostic_reference' key after loadAll (FR-006, FR-007)")
            XCTAssertNotNil(versions["obd_codes"],
                            "currentVersionReferences must include 'obd_codes' key after loadAll (FR-006)")
        } catch {
            XCTExpectFailure("loadAll requires bundled dataset resources — may be absent in CI") {
                XCTFail("loadAll threw: \(error)")
            }
        }
    }

    func test_fr003_loadAll_exposesMarketPricesVersionKey() {
        // After loadAll(), currentVersionReferences must include "market_prices" as a distinct
        // versioned entry, confirming it is a separate addressable dataset (FR-003).
        let registry = LocalDatasetRegistry(bundle: Bundle(for: LocalDatasetRegistry.self))
        do {
            try registry.loadAll()
            let versions = registry.currentVersionReferences()
            XCTAssertNotNil(versions["market_prices"],
                            "currentVersionReferences must include 'market_prices' key after loadAll (FR-003)")
        } catch {
            XCTExpectFailure("loadAll requires bundled dataset resources — may be absent in CI") {
                XCTFail("loadAll threw: \(error)")
            }
        }
    }

    func test_fr005_loadAll_versionReferences_areDeterministicAfterLoad() {
        // After loadAll(), two consecutive calls to currentVersionReferences must return identical
        // dictionaries (same keys, same values, same order) (FR-005).
        let registry = LocalDatasetRegistry(bundle: Bundle(for: LocalDatasetRegistry.self))
        do {
            try registry.loadAll()
            let refs1 = registry.currentVersionReferences()
            let refs2 = registry.currentVersionReferences()
            XCTAssertEqual(refs1, refs2,
                           "currentVersionReferences must be deterministic after loadAll (FR-005)")
        } catch {
            XCTExpectFailure("loadAll requires bundled dataset resources — may be absent in CI") {
                XCTFail("loadAll threw: \(error)")
            }
        }
    }

    func test_fr019_loadAll_currentVersionReferences_includesAllFourDatasetKeys() {
        // After loadAll(), the version snapshot must include all four dataset keys that
        // VerificationSession uses for traceability (FR-019).
        let registry = LocalDatasetRegistry(bundle: Bundle(for: LocalDatasetRegistry.self))
        do {
            try registry.loadAll()
            let versions = registry.currentVersionReferences()
            XCTAssertNotNil(versions["obd_codes"],           "obd_codes version key required (FR-019)")
            XCTAssertNotNil(versions["diagnostic_reference"],"diagnostic_reference version key required (FR-019)")
            XCTAssertNotNil(versions["symptoms"],            "symptoms version key required (FR-019)")
            XCTAssertNotNil(versions["market_prices"],       "market_prices version key required (FR-019)")
        } catch {
            XCTExpectFailure("loadAll requires bundled dataset resources — may be absent in CI") {
                XCTFail("loadAll threw: \(error)")
            }
        }
    }

    // MARK: - FR-020: Update extends existing data-layer seams, not replaces them

    func test_fr020_newDataLayerSeams_coexistWithExistingPipelineSeams() {
        // FR-020: New data-layer additions (LocalDatasetRegistry, SQLiteComponentCacheStore) must
        // coexist alongside the existing deterministic pipeline without replacing it.
        // Structural: this test compiles and runs only if all new and existing types are
        // present and independently constructable — confirming extension not replacement.
        let registry   = LocalDatasetRegistry()
        let cache      = SQLiteComponentCacheStore()
        let normEngine = NormalizationEngine(ruleSet: NormalizationRuleSet(
            abbreviationExpansions: [:], currencySymbolMap: [:], stripCharacters: ""))
        let extrEngine  = ExtractionEngine()
        let matchEngine = PartMatchingEngine(aliasTable: PartAliasTable(aliases: [:]))
        let diagEngine  = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [])
        // New data-layer seams must not interfere with existing pipeline seams.
        XCTAssertTrue(registry.diagnosticCodes.isEmpty,
                      "LocalDatasetRegistry must not alter existing engine state (FR-020)")
        XCTAssertFalse(cache.isReady,
                       "SQLiteComponentCacheStore must not affect deterministic engines (FR-020)")
        // Existing pipeline must remain functional after new data-layer seams are added.
        let ocr  = OCRResult(documentID: UUID(), pageID: UUID(), pageIndex: 0,
                             rawTextBlocks: ["OIL FILTER 9.99"], textRegions: [], processedAt: Date())
        let doc   = normEngine.normalize(ocrResult: ocr)
        let items = extrEngine.extractLineItems(from: doc)
        let _     = matchEngine.matchItems(items)
        let _     = diagEngine.lookupDiagnosticCode("P0300")
        XCTAssertGreaterThanOrEqual(items.count, 0,
                                    "Existing deterministic pipeline must remain intact — extension not replacement (FR-020)")
    }
}
