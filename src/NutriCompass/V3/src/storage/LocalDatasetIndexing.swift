import Foundation

struct SQLiteIndexRegistry {
    private let handlesByDataset: [PublicDataset: LocalIndexHandle]
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, logger: BoundaryLogger) {
        self.logger = logger
        let handles = dataStore.loadDatasetManifests().map { manifest in
            LocalIndexHandle(
                id: manifest.id,
                dataset: manifest.dataset,
                manifest: manifest,
                localIndexPath: "ApplicationSupport/NutriCompass/indices/\(manifest.localIndexFilename)",
                isAvailableLocally: true
            )
        }
        self.handlesByDataset = Dictionary(uniqueKeysWithValues: handles.map { ($0.dataset, $0) })
        logger.log(component: "SQLiteIndexRegistry", event: "registry_initialized", metadata: [
            "datasetCount": String(handles.count)
        ])
    }

    func handle(for dataset: PublicDataset) -> LocalIndexHandle? {
        let handle = handlesByDataset[dataset]
        logger.log(component: "SQLiteIndexRegistry", event: "open_index_handle", metadata: [
            "dataset": dataset.rawValue,
            "available": String(handle != nil)
        ])
        return handle
    }

    func allHandles() -> [LocalIndexHandle] {
        PublicDataset.allCases.compactMap { handlesByDataset[$0] }
    }
}

struct DatasetIngestionAndIndexingLayer {
    private let registry: SQLiteIndexRegistry
    private let logger: BoundaryLogger

    init(registry: SQLiteIndexRegistry, logger: BoundaryLogger) {
        self.registry = registry
        self.logger = logger
    }

    func registeredManifests() -> [DatasetManifest] {
        let manifests = registry.allHandles().map(\.manifest)
        logger.log(component: "DatasetIngestionAndIndexingLayer", event: "registered_manifests", metadata: [
            "count": String(manifests.count)
        ])
        return manifests
    }
}
