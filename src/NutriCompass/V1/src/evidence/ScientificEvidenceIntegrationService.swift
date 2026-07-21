import Foundation

struct ScientificEvidenceIntegrationService {
    private let referenceStore: LocalReferenceDataStore
    private let evidenceCache: EvidenceCache
    private let logger: BoundaryLogger

    init(referenceStore: LocalReferenceDataStore, evidenceCache: EvidenceCache, logger: BoundaryLogger) {
        self.referenceStore = referenceStore
        self.evidenceCache = evidenceCache
        self.logger = logger
    }

    func retrieveEvidence(for request: AnalysisRequest) -> [EvidenceRecord] {
        let key = request.selectedRecords.map(\.canonicalName).sorted().joined(separator: "|")
        if let cached = evidenceCache.cachedRecords(for: key) {
            logger.log(component: "ScientificEvidenceIntegrationService", event: "retrieve_cached_evidence", metadata: [
                "key": key,
                "count": String(cached.count)
            ])
            return cached
        }

        let records = referenceStore.loadEvidenceSeedRecords()
        let selectedNames = Set(request.selectedRecords.map(\.canonicalName))
        let matched = records.filter { Set($0.relatedCanonicalNames).isSubset(of: selectedNames) }

        logger.log(component: "ScientificEvidenceIntegrationService", event: "retrieve_evidence_complete", metadata: [
            "sessionID": request.sessionID.uuidString,
            "selectionCount": String(request.selectedRecords.count),
            "matchedCount": String(matched.count)
        ])
        evidenceCache.store(records: matched, for: key)
        return matched
    }
}
