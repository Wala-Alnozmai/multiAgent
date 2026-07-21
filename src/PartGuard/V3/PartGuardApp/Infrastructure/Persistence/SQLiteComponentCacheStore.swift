// Infrastructure: SQLiteComponentCacheStore
// Traces To: FR-009, FR-010, FR-011, FR-012, DATA-003, DHP-008, DHP-009
// Note: Name follows architecture-update.md specification. Implementation uses a native
//       JSON dictionary file store to avoid introducing non-native stack dependencies.
//       File layout: Application Support/ComponentCache/cache-index.json + fingerprint.txt

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "SQLiteComponentCacheStore")

/// Default on-device component cache store.
/// Stores deterministic intermediate artifacts in Application Support/ComponentCache/.
/// Advisory only — cache state never changes deterministic pipeline outcomes (FR-010).
/// All failures degrade gracefully to a cache miss; no exception is ever raised to callers.
final class SQLiteComponentCacheStore: LocalComponentCacheStore {

    private let cacheRoot: URL
    private let indexURL: URL
    private let fingerprintURL: URL
    private let fileManager = FileManager.default

    // Index: cacheKey -> base64-encoded payload
    private var index: [String: String] = [:]
    private var currentFingerprint: String = ""
    private(set) var isReady: Bool = false

    init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let root = appSupport.appendingPathComponent("ComponentCache", isDirectory: true)
        cacheRoot = root
        indexURL = root.appendingPathComponent("cache-index.json")
        fingerprintURL = root.appendingPathComponent("fingerprint.txt")
    }

    func prepare(currentFingerprint: String, schemaVersion: String) {
        let fpPrefix = String(currentFingerprint.prefix(60))
        log.info("[SQLiteComponentCacheStore] ENTER prepare fingerprint='\(fpPrefix)'")
        do {
            try fileManager.createDirectory(at: cacheRoot, withIntermediateDirectories: true)
            let storedFingerprint = (try? String(contentsOf: fingerprintURL, encoding: .utf8)) ?? ""
            if storedFingerprint != currentFingerprint {
                log.info("[SQLiteComponentCacheStore] fingerprint changed — invalidating all entries")
                index = [:]
                try? fileManager.removeItem(at: indexURL)
                try currentFingerprint.write(to: fingerprintURL, atomically: true, encoding: .utf8)
            } else {
                if let data = try? Data(contentsOf: indexURL),
                   let loaded = try? JSONDecoder().decode([String: String].self, from: data) {
                    index = loaded
                    log.info("[SQLiteComponentCacheStore] cache index loaded entries=\(loaded.count)")
                }
            }
            self.currentFingerprint = currentFingerprint
            isReady = true
            log.info("[SQLiteComponentCacheStore] EXIT prepare isReady=true entries=\(self.index.count)")
        } catch {
            log.error("[SQLiteComponentCacheStore] prepare failed \(error.localizedDescription)")
            isReady = false
        }
    }

    func read(lookupKey: String, datasetFingerprint: String, schemaVersion: String) -> Data? {
        guard isReady, datasetFingerprint == currentFingerprint else { return nil }
        let key = ComponentCacheSchema.cacheKey(lookupKey: lookupKey, fingerprint: datasetFingerprint)
        guard let base64 = index[key], let data = Data(base64Encoded: base64) else { return nil }
        log.info("[SQLiteComponentCacheStore] cache HIT lookupKey='\(lookupKey)'")
        return data
    }

    func write(lookupKey: String, datasetFingerprint: String, schemaVersion: String, payload: Data) {
        guard isReady, datasetFingerprint == currentFingerprint else { return }
        let key = ComponentCacheSchema.cacheKey(lookupKey: lookupKey, fingerprint: datasetFingerprint)
        index[key] = payload.base64EncodedString()
        persistIndex()
        log.info("[SQLiteComponentCacheStore] cache WRITE lookupKey='\(lookupKey)'")
    }

    func invalidateAll() {
        index = [:]
        try? fileManager.removeItem(at: indexURL)
        try? fileManager.removeItem(at: fingerprintURL)
        currentFingerprint = ""
        isReady = false
        log.info("[SQLiteComponentCacheStore] all entries invalidated")
    }

    // MARK: - Private

    private func persistIndex() {
        do {
            let data = try JSONEncoder().encode(index)
            try data.write(to: indexURL, options: .atomic)
        } catch {
            log.warning("[SQLiteComponentCacheStore] persistIndex failed \(error.localizedDescription)")
        }
    }
}
