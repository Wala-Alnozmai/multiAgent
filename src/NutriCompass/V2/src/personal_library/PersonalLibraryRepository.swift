import Combine
import Foundation

@MainActor
final class PersonalLibraryRepository: ObservableObject {
    @Published private(set) var records: [SupplementRecord] = []

    private let store: LocalUserDataStore
    private let logger: BoundaryLogger

    init(store: LocalUserDataStore, logger: BoundaryLogger) {
        self.store = store
        self.logger = logger
        records = store.loadRecords().sorted { $0.displayName < $1.displayName }
    }

    func search(query: String) -> [SupplementRecord] {
        logger.log(component: "PersonalLibraryRepository", event: "search", metadata: [
            "query": query,
            "recordCount": String(records.count)
        ])
        return records.filter { $0.matches(query: query) }
    }

    func lookup(id: String) -> SupplementRecord? {
        records.first(where: { $0.id == id })
    }

    func allRecords() -> [SupplementRecord] {
        records
    }

    func save(record: SupplementRecord, imageData: Data?) throws {
        logger.log(component: "PersonalLibraryRepository", event: "save_start", metadata: [
            "recordID": record.id
        ])
        var updatedRecord = record
        if let imageData {
            let filename = try store.persistImageData(imageData, for: record.id)
            updatedRecord = SupplementRecord(
                id: record.id,
                canonicalName: record.canonicalName,
                productName: record.productName,
                brandName: record.brandName,
                summary: record.summary,
                ingredients: record.ingredients,
                activeCompounds: record.activeCompounds,
                dosageFacts: record.dosageFacts,
                formulationDetails: record.formulationDetails,
                ocrText: record.ocrText,
                provenance: record.provenance,
                scanMetadata: ScanMetadata(
                    capturedAt: record.scanMetadata?.capturedAt ?? Date(),
                    assetDebugName: record.scanMetadata?.assetDebugName ?? "captured-image",
                    retainedImageFilename: filename
                )
            )
        }

        records.removeAll(where: { $0.id == updatedRecord.id })
        records.append(updatedRecord)
        records.sort { $0.displayName < $1.displayName }
        try store.saveRecords(records)
        logger.log(component: "PersonalLibraryRepository", event: "save_complete", metadata: [
            "recordID": updatedRecord.id,
            "recordCount": String(records.count)
        ])
    }

    func delete(recordID: String) throws {
        logger.log(component: "PersonalLibraryRepository", event: "delete_start", metadata: [
            "recordID": recordID
        ])
        let existing = records.first(where: { $0.id == recordID })
        records.removeAll(where: { $0.id == recordID })
        try store.saveRecords(records)
        store.deleteImageIfPresent(filename: existing?.scanMetadata?.retainedImageFilename)
        logger.log(component: "PersonalLibraryRepository", event: "delete_complete", metadata: [
            "recordID": recordID,
            "recordCount": String(records.count)
        ])
    }
}
