// Application: DirectLookupCoordinator
// Traces To: FR-008 through FR-021, FR-030, FR-031, FR-032, NFR-003, NFR-007, NFR-010

// MARK: - Candidate code type (used by PossibleCodesView — FR-016, FR-017)

/// A ranked candidate code produced by referenceDataForLabel-based lookup.
/// Score is ordinal (higher = appeared earlier in deterministic dataset result).
/// AI-SC-002: only wraps existing DiagnosticCodeRecord fields; no new scoring or diagnosis logic.
struct DiagnosticCodeCandidate: Identifiable {
    let code: String
    let diagnosisTitle: String
    let score: Int
    var id: String { code }
}

import Foundation
import Observation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "DirectLookupCoordinator")

@Observable
@MainActor
final class DirectLookupCoordinator {

    // MARK: - Published State

    var codeResult: DiagnosticCodeRecord?
    var codeJoinResult: DiagnosticJoinResult?
    var symptomResult: SymptomSignalRecord?
    var allSymptoms: [SymptomSignalRecord] = []
    /// Candidate codes for Possible Codes screen (FR-016, FR-017).
    var candidateCodes: [DiagnosticCodeCandidate] = []
    var codeError: String?
    var symptomError: String?
    var isBusy: Bool = false

    // MARK: - Dependencies

    private let registry: LocalDatasetRegistry
    private let policy: CapabilityPolicy
    private let cache: SQLiteComponentCacheStore
    private var diagnosticEngine: DiagnosticReferenceEngine?

    init(registry: LocalDatasetRegistry, policy: CapabilityPolicy, cache: SQLiteComponentCacheStore) {
        self.registry = registry
        self.policy   = policy
        self.cache    = cache
    }

    // MARK: - Initialization

    func loadEngineIfNeeded() {
        guard diagnosticEngine == nil else { return }
        diagnosticEngine = DiagnosticReferenceEngine(
            diagnosticCodes: self.registry.diagnosticCodes,
            diagnosticReferenceRecords: self.registry.diagnosticReferenceRecords,
            symptomSignals: self.registry.symptomSignals
        )
        allSymptoms = diagnosticEngine?.allSymptoms() ?? []
        log.info("[DirectLookupCoordinator] engine loaded — codes=\(self.registry.diagnosticCodes.count) refs=\(self.registry.diagnosticReferenceRecords.count) symptoms=\(self.registry.symptomSignals.count)")
    }

    // MARK: - OBD Code Lookup (FR-018, FR-019, INPUT-006)

    func lookupCode(_ rawCode: String) {
        guard policy.isDiagnosticLookupEnabled else {
            codeError = "Diagnostic lookup is not available."
            return
        }
        loadEngineIfNeeded()
        guard let engine = diagnosticEngine else { return }

        log.info("[DirectLookupCoordinator] ENTER lookupCode — '\(rawCode)'")
        codeResult = nil
        codeJoinResult = nil
        codeError = nil
        isBusy = true

        let result = engine.lookupDiagnosticCode(rawCode)
        isBusy = false

        switch result {
        case .success(let record):
            codeResult = record
            log.info("[DirectLookupCoordinator] code found — \(record.code)")
        case .failure(let err):
            switch err {
            case .invalidCodeFormat(let msg): self.codeError = msg
            case .codeNotFound(let msg):      self.codeError = msg
            case .symptomNotFound(let msg):   self.codeError = msg
            }
            log.warning("[DirectLookupCoordinator] code lookup failed — \(self.codeError ?? "")")
        }
    }

    /// Joined lookup surfacing OBD record + diagnostic reference + related symptoms (FR-019, FR-032).
    /// Uses cache as an advisory read-through/write-through for deterministic join results.
    /// Cache hits and misses produce identical outcomes; a cache failure degrades to recompute (FR-010).
    func lookupCodeJoined(_ rawCode: String) {
        guard policy.isDiagnosticLookupEnabled else {
            codeError = "Diagnostic lookup is not available."
            return
        }
        loadEngineIfNeeded()
        guard let engine = diagnosticEngine else { return }

        log.info("[DirectLookupCoordinator] ENTER lookupCodeJoined — '\(rawCode)'")
        codeResult = nil
        codeJoinResult = nil
        codeError = nil
        isBusy = true

        // --- Cache read-through ---
        let fingerprint = ComponentCacheSchema.datasetFingerprint(
            from: registry.currentVersionReferences()
        )
        let cacheKey = "joinedLookup:\(DirectLookupCoordinator.normalizeCodeForCache(rawCode))"
        if cache.isReady,
           let cached = cache.read(lookupKey: cacheKey,
                                   datasetFingerprint: fingerprint,
                                   schemaVersion: ComponentCacheSchema.currentSchemaVersion),
           let join = try? JSONDecoder().decode(DiagnosticJoinResult.self, from: cached) {
            codeResult     = join.codeRecord
            codeJoinResult = join
            isBusy = false
            log.info("[DirectLookupCoordinator] cache HIT joinedLookup — '\(rawCode)'")
            return
        }

        let result = engine.lookupJoined(rawCode)
        isBusy = false

        switch result {
        case .success(let join):
            codeResult     = join.codeRecord
            codeJoinResult = join
            log.info("[DirectLookupCoordinator] joined found — \(join.codeRecord.code) hasRef=\(join.referenceRecord != nil) symptoms=\(join.relatedSymptoms.count)")
            // --- Cache write-through (advisory; failure is silently ignored per FR-010) ---
            if cache.isReady,
               let encoded = try? JSONEncoder().encode(join) {
                cache.write(lookupKey: cacheKey,
                            datasetFingerprint: fingerprint,
                            schemaVersion: ComponentCacheSchema.currentSchemaVersion,
                            payload: encoded)
            }
        case .failure(let err):
            switch err {
            case .invalidCodeFormat(let msg): self.codeError = msg
            case .codeNotFound(let msg):      self.codeError = msg
            case .symptomNotFound(let msg):   self.codeError = msg
            }
            log.warning("[DirectLookupCoordinator] joined lookup failed — \(self.codeError ?? "")")
        }
    }

    // MARK: - Symptom Lookup (FR-020, FR-021, INPUT-007)

    func lookupSymptom(id: String) {
        guard policy.isDiagnosticLookupEnabled else {
            symptomError = "Diagnostic lookup is not available."
            return
        }
        loadEngineIfNeeded()
        guard let engine = diagnosticEngine else { return }

        log.info("[DirectLookupCoordinator] ENTER lookupSymptom — id='\(id)'")
        symptomResult = nil
        symptomError = nil

        let result = engine.lookupSymptom(byID: id)
        switch result {
        case .success(let record):
            symptomResult = record
            log.info("[DirectLookupCoordinator] symptom found — '\(record.symptomLabel)'")
        case .failure(let err):
            switch err {
            case .symptomNotFound(let msg): symptomError = msg
            default: symptomError = err.localizedDescription
            }
        }
    }

    // MARK: - Candidate code lookup for Possible Codes screen (FR-016, FR-017)

    /// Populates candidateCodes by delegating to engine.referenceDataForLabel, which performs
    /// a token-based search in the existing deterministic dataset (AI-SC-001, AI-SC-002).
    /// No new scoring algorithm is introduced; ordinal rank from the engine result is used as score.
    func lookupCandidateCodes(forQuery query: String) {
        guard policy.isDiagnosticLookupEnabled else { return }
        loadEngineIfNeeded()
        guard let engine = diagnosticEngine else { return }

        log.info("[DirectLookupCoordinator] ENTER lookupCandidateCodes — '\(query)'")
        isBusy = true
        let (codes, _) = engine.referenceDataForLabel(query)
        isBusy = false

        candidateCodes = codes.enumerated().map { idx, record in
            DiagnosticCodeCandidate(
                code: record.code,
                diagnosisTitle: record.standardizedDefinition,
                score: max(1, codes.count - idx)
            )
        }
        log.info("[DirectLookupCoordinator] EXIT lookupCandidateCodes — count=\(self.candidateCodes.count)")
    }

    func clearResults() {
        codeResult = nil
        codeJoinResult = nil
        symptomResult = nil
        candidateCodes = []
        codeError = nil
        symptomError = nil
    }

    // MARK: - Private helpers

    /// Normalize a raw OBD code to a stable, uppercase trimmed form for use as a cache key.
    private static func normalizeCodeForCache(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }
}
