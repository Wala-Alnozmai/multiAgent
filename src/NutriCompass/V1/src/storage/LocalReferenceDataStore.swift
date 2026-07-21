import Foundation

final class LocalReferenceDataStore {
    private let logger: BoundaryLogger
    private let decoder = JSONDecoder()

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func loadReferenceSeedRecords() -> [ReferenceSeedRecord] {
        logger.log(component: "LocalReferenceDataStore", event: "load_reference_records_start")
        let records = decodeJSONResource(named: "reference_supplements", as: [ReferenceSeedRecord].self) ?? SeededFallbackData.referenceRecords
        logger.log(component: "LocalReferenceDataStore", event: "load_reference_records_complete", metadata: [
            "count": String(records.count)
        ])
        return records
    }

    func loadEvidenceSeedRecords() -> [EvidenceRecord] {
        logger.log(component: "LocalReferenceDataStore", event: "load_evidence_records_start")
        let records = decodeJSONResource(named: "evidence_records", as: [EvidenceRecord].self) ?? SeededFallbackData.evidenceRecords
        logger.log(component: "LocalReferenceDataStore", event: "load_evidence_records_complete", metadata: [
            "count": String(records.count)
        ])
        return records
    }

    private func decodeJSONResource<T: Decodable>(named name: String, as type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            return nil
        }

        return try? decoder.decode(T.self, from: Data(contentsOf: url))
    }
}
