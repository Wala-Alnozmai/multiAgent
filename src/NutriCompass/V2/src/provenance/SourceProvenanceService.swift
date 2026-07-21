import Foundation

struct SourceProvenanceService {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func makeProvenance(source: RecordSource, recordID: String, annotations: [String] = []) -> Provenance {
        logger.log(component: "SourceProvenanceService", event: "make_provenance", metadata: [
            "source": source.rawValue,
            "recordID": recordID
        ])
        return Provenance(source: source, sourceRecordID: recordID, importedAt: Date(), annotations: annotations)
    }

    func hydrateReferenceRecord(_ seed: ReferenceSeedRecord) -> SupplementRecord {
        SupplementRecord(
            id: seed.id,
            canonicalName: seed.canonicalName,
            productName: seed.productName,
            brandName: seed.brandName,
            summary: seed.summary,
            ingredients: seed.ingredients,
            activeCompounds: seed.activeCompounds,
            dosageFacts: seed.dosageFacts,
            formulationDetails: seed.formulationDetails,
            ocrText: nil,
            provenance: makeProvenance(source: .referenceDatabase, recordID: seed.id, annotations: ["bundled_reference_record"] + seed.dsldIngredientIDs),
            scanMetadata: nil
        )
    }

    func makeDatasetCitation(dataset: PublicDataset, recordID: String) -> String {
        logger.log(component: "SourceProvenanceService", event: "make_dataset_citation", metadata: [
            "dataset": dataset.rawValue,
            "recordID": recordID
        ])
        return "\(dataset.label) local index :: \(recordID)"
    }
}
