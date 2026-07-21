import Foundation

final class EvidenceCache {
    private var cache: [String: [EvidenceRecord]] = [:]
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func cachedRecords(for key: String) -> [EvidenceRecord]? {
        cache[key]
    }

    func store(records: [EvidenceRecord], for key: String) {
        cache[key] = records
        logger.log(component: "EvidenceCache", event: "store_records", metadata: [
            "key": key,
            "count": String(records.count)
        ])
    }

    func purge(keysContaining recordID: String) {
        cache.keys.filter { $0.contains(recordID) }.forEach { cache.removeValue(forKey: $0) }
        logger.log(component: "EvidenceCache", event: "purge_records", metadata: [
            "recordID": recordID,
            "remainingCount": String(cache.count)
        ])
    }
}
