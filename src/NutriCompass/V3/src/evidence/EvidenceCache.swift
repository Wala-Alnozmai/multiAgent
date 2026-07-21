import Foundation

final class EvidenceCache {
    private var bundleCache: [String: RetrievalBundle] = [:]
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func cachedBundle(for key: String) -> RetrievalBundle? {
        bundleCache[key]
    }

    func store(bundle: RetrievalBundle, for key: String) {
        bundleCache[key] = bundle
        logger.log(component: "EvidenceCache", event: "store_bundle", metadata: [
            "key": key,
            "literatureCount": String(bundle.literatureEvidence.count),
            "adverseEventCount": String(bundle.adverseEventEvidence.count)
        ])
    }

    func purge(keysContaining recordID: String) {
        bundleCache.keys.filter { $0.contains(recordID) }.forEach { bundleCache.removeValue(forKey: $0) }
        logger.log(component: "EvidenceCache", event: "purge_records", metadata: [
            "recordID": recordID,
            "remainingCount": String(bundleCache.count)
        ])
    }
}
