import Foundation

final class ReferenceDatabaseRepository {
    private let records: [SupplementRecord]
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, provenanceService: SourceProvenanceService, logger: BoundaryLogger) {
        self.logger = logger
        self.records = dataStore.loadReferenceSeedRecords().map(provenanceService.hydrateReferenceRecord).sorted { $0.displayName < $1.displayName }
    }

    func search(query: String) -> [SupplementRecord] {
        logger.log(component: "ReferenceDatabaseRepository", event: "search", metadata: [
            "query": query,
            "recordCount": String(records.count)
        ])
        return records.filter { $0.matches(query: query) }
    }

    func lookup(id: String) -> SupplementRecord? {
        records.first(where: { $0.id == id })
    }

    func featuredRecords(limit: Int = 4) -> [SupplementRecord] {
        Array(records.prefix(limit))
    }
}
