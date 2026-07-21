import Foundation

final class LocalUserDataStore {
    private let logger: BoundaryLogger
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let fileManager = FileManager.default

    init(logger: BoundaryLogger) {
        self.logger = logger
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func loadRecords() -> [SupplementRecord] {
        logger.log(component: "LocalUserDataStore", event: "load_records_start")
        guard let url = storageURL(), fileManager.fileExists(atPath: url.path) else {
            logger.log(component: "LocalUserDataStore", event: "load_records_empty")
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            let records = try decoder.decode([SupplementRecord].self, from: data)
            logger.log(component: "LocalUserDataStore", event: "load_records_complete", metadata: [
                "count": String(records.count)
            ])
            return records
        } catch {
            logger.log(component: "LocalUserDataStore", event: "load_records_failed", metadata: [
                "error": error.localizedDescription
            ])
            return []
        }
    }

    func saveRecords(_ records: [SupplementRecord]) throws {
        guard let url = storageURL() else {
            throw CocoaError(.fileNoSuchFile)
        }

        let parent = url.deletingLastPathComponent()
        try fileManager.createDirectory(at: parent, withIntermediateDirectories: true, attributes: nil)
        let data = try encoder.encode(records)
        try data.write(to: url, options: [.atomic])
        logger.log(component: "LocalUserDataStore", event: "save_records_complete", metadata: [
            "count": String(records.count)
        ])
    }

    func persistImageData(_ data: Data, for recordID: String) throws -> String {
        guard let imagesDirectory = imagesDirectoryURL() else {
            throw CocoaError(.fileNoSuchFile)
        }

        try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true, attributes: nil)
        let filename = "\(recordID).jpg"
        let fileURL = imagesDirectory.appendingPathComponent(filename)
        try data.write(to: fileURL, options: [.atomic])
        logger.log(component: "LocalUserDataStore", event: "persist_image_complete", metadata: [
            "recordID": recordID,
            "filename": filename
        ])
        return filename
    }

    func deleteImageIfPresent(filename: String?) {
        guard let filename, let imagesDirectory = imagesDirectoryURL() else {
            return
        }

        let fileURL = imagesDirectory.appendingPathComponent(filename)
        if fileManager.fileExists(atPath: fileURL.path) {
            try? fileManager.removeItem(at: fileURL)
            logger.log(component: "LocalUserDataStore", event: "delete_image_complete", metadata: [
                "filename": filename
            ])
        }
    }

    private func storageURL() -> URL? {
        appSupportDirectory()?.appendingPathComponent("user-library.json")
    }

    private func imagesDirectoryURL() -> URL? {
        appSupportDirectory()?.appendingPathComponent("scan-images", isDirectory: true)
    }

    private func appSupportDirectory() -> URL? {
        fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("NutriCompass", isDirectory: true)
    }
}
