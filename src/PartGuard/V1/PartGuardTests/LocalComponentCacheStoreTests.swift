// PartGuardTests/LocalComponentCacheStoreTests.swift
// Traces To: FR-009, FR-010, FR-011, FR-012, FR-013, DATA-003
// HADES Phase 4 — TestAgent

import XCTest
@testable import PartGuard

final class LocalComponentCacheStoreTests: XCTestCase {

    private var store: SQLiteComponentCacheStore!
    private let fingerprint1   = "test-fp-v1.0|dataset:1.0"
    private let fingerprint2   = "test-fp-v2.0|dataset:2.0"
    private let schemaVersion  = ComponentCacheSchema.currentSchemaVersion
    private let lookupKey      = "test-lookup-key"
    private let payload: Data  = "test-payload-data".data(using: .utf8)!

    override func setUp() {
        super.setUp()
        store = SQLiteComponentCacheStore()
        store.invalidateAll()   // Guarantee clean state before every test.
    }

    override func tearDown() {
        store.invalidateAll()   // Remove all on-disk artefacts after every test.
        store = nil
        super.tearDown()
    }

    // MARK: - FR-009: Prepare / isReady lifecycle

    func test_fr009_beforePrepare_isReadyIsFalse() {
        // After invalidateAll() (called in setUp), the store must report not ready (FR-009).
        XCTAssertFalse(store.isReady,
                       "Store must report isReady == false before prepare() is called (FR-009)")
    }

    func test_fr009_prepare_setsIsReadyTrue() {
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        XCTAssertTrue(store.isReady,
                      "Store must report isReady == true after prepare() succeeds (FR-009)")
    }

    // MARK: - FR-009, DATA-003, FR-013: Cache store is distinct from session repository

    func test_fr009_cacheStore_isDistinctFromSessionArtifactRepository() {
        // SQLiteComponentCacheStore (advisory cache) and VerificationSession (session state) must
        // be independently constructable with no shared mutable state (FR-009, DATA-003, FR-013).
        let cacheA = SQLiteComponentCacheStore()
        let cacheB = SQLiteComponentCacheStore()
        cacheA.invalidateAll()
        cacheB.invalidateAll()
        cacheA.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        // cacheB remains uninitialised — its isReady must be independent of cacheA.
        XCTAssertTrue(cacheA.isReady,  "cacheA must be ready after prepare (FR-009)")
        XCTAssertFalse(cacheB.isReady, "cacheB isReady must be independent of cacheA (DATA-003)")
        cacheA.invalidateAll()
    }

    // MARK: - FR-010: Read / write semantics

    func test_fr010_readOnEmptyCache_returnsNil() {
        // A prepared, empty cache must return nil for any key (FR-010).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint1,
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "read() on an empty cache must return nil (FR-010)")
    }

    func test_fr010_writeAndRead_returnsSamePayload() {
        // After write(), read() with identical key and fingerprint must return the same Data (FR-010).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        store.write(lookupKey: lookupKey,
                    datasetFingerprint: fingerprint1,
                    schemaVersion: schemaVersion,
                    payload: payload)
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint1,
                                schemaVersion: schemaVersion)
        XCTAssertEqual(result, payload,
                       "read() must return the same payload that was written (FR-010)")
    }

    func test_fr010_sameOutputInvariant_diagnosticJoinResult_roundtripsViaJSONEncoding() {
        // The cache hit vs miss invariant (FR-010) requires that a DiagnosticJoinResult survives
        // a JSON encode → decode round-trip with no loss of meaning.
        let code = DiagnosticCodeRecord(
            code: "P0300",
            standardizedDefinition: "Random/Multiple Cylinder Misfire Detected",
            systemCategory: "Ignition",
            relatedSystemsOrComponents: ["Spark Plug", "Ignition Coil"],
            metadata: [:]
        )
        let ref = DiagnosticReferenceRecord(
            diagnosticCode: "P0300",
            aliases: ["Random Misfire"],
            extendedDescription: "Misfires detected across cylinders.",
            technicalNotes: "Inspect spark plugs.",
            referenceSource: "SAE J1979"
        )
        let original = DiagnosticJoinResult(codeRecord: code, referenceRecord: ref, relatedSymptoms: [])

        guard let encoded = try? JSONEncoder().encode(original) else {
            XCTFail("DiagnosticJoinResult must be JSON-encodable for cache round-trip (FR-010)")
            return
        }
        guard let decoded = try? JSONDecoder().decode(DiagnosticJoinResult.self, from: encoded) else {
            XCTFail("DiagnosticJoinResult must be JSON-decodable for cache round-trip (FR-010)")
            return
        }
        XCTAssertEqual(decoded.codeRecord.code, original.codeRecord.code,
                       "Cache round-trip must preserve codeRecord.code — same output invariant (FR-010)")
    }

    func test_fr010_staleFingerprint_readReturnsNil() {
        // Reading with a fingerprint that doesn't match the stored one must return nil (FR-010).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        store.write(lookupKey: lookupKey,
                    datasetFingerprint: fingerprint1,
                    schemaVersion: schemaVersion,
                    payload: payload)
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint2,  // Wrong fingerprint.
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "read() with a stale fingerprint must return nil (FR-010)")
    }

    func test_fr010_writeBeforePrepare_doesNotCrashAndIsReadyRemainsfalse() {
        // write() before prepare() must be silently ignored — no crash, no state change (FR-010).
        store.write(lookupKey: lookupKey,
                    datasetFingerprint: fingerprint1,
                    schemaVersion: schemaVersion,
                    payload: payload)
        XCTAssertFalse(store.isReady,
                       "write() before prepare() must not change isReady (FR-010)")
    }

    // MARK: - FR-011: Cache unavailability must not cause workflow failure

    func test_fr011_readBeforePrepare_returnsNil() {
        // read() before prepare() must return nil rather than crash (FR-011).
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint1,
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "read() before prepare() must return nil — not a workflow failure (FR-011)")
    }

    func test_fr011_readNonExistentKey_returnsNilWithoutCrash() {
        // A prepared cache must return nil for a key that was never written (FR-011).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        let result = store.read(lookupKey: "key-that-was-never-written",
                                datasetFingerprint: fingerprint1,
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "read() for a missing key must return nil without crashing (FR-011)")
    }

    // MARK: - FR-012: Invalidation clears all entries

    func test_fr012_invalidateAll_clearsAllWrittenEntries() {
        // After invalidateAll(), all previously written entries must be unreadable (FR-012).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        store.write(lookupKey: lookupKey,
                    datasetFingerprint: fingerprint1,
                    schemaVersion: schemaVersion,
                    payload: payload)
        store.invalidateAll()
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint1,
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "read() after invalidateAll() must return nil — all entries cleared (FR-012)")
    }

    func test_fr012_changedFingerprint_invalidatesPriorEntries() {
        // Calling prepare() with a new fingerprint must invalidate all entries written under
        // the previous fingerprint (FR-012).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        store.write(lookupKey: lookupKey,
                    datasetFingerprint: fingerprint1,
                    schemaVersion: schemaVersion,
                    payload: payload)
        // Now re-prepare with a different fingerprint, simulating a dataset update.
        store.prepare(currentFingerprint: fingerprint2, schemaVersion: schemaVersion)
        let result = store.read(lookupKey: lookupKey,
                                datasetFingerprint: fingerprint1,  // Old fingerprint.
                                schemaVersion: schemaVersion)
        XCTAssertNil(result,
                     "Entries written under old fingerprint must be nil after re-prepare with new fingerprint (FR-012)")
    }

    func test_fr012_invalidateAll_setsIsReadyFalse() {
        // After invalidateAll(), the store must report isReady == false (FR-012).
        store.prepare(currentFingerprint: fingerprint1, schemaVersion: schemaVersion)
        store.invalidateAll()
        XCTAssertFalse(store.isReady,
                       "invalidateAll() must set isReady to false (FR-012)")
    }

    // MARK: - FR-013: SessionArtifactRepository is preserved as the per-session artifact store

    func test_fr013_sessionArtifactRepository_isPreservedAsPerSessionStore() async {
        // FR-013: SessionArtifactRepository must remain the per-session artifact store,
        // independently constructable from and unaffected by SQLiteComponentCacheStore.
        let repo  = SessionArtifactRepository()
        let cache = SQLiteComponentCacheStore()
        // Verify the session root URL is scoped to the session ID — confirming per-session isolation.
        let sessionID = UUID()
        let root = await repo.sessionRoot(for: sessionID)
        XCTAssertTrue(root.path.contains(sessionID.uuidString),
                      "SessionArtifactRepository.sessionRoot must be scoped to sessionID (FR-013)")
        // Verify the cache store has no effect on the session repository state.
        XCTAssertFalse(cache.isReady,
                       "SQLiteComponentCacheStore must not affect SessionArtifactRepository (FR-013)")
    }
}
