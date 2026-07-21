// Infrastructure: LocalComponentCacheStore
// Traces To: FR-009, FR-010, FR-011, FR-012, DATA-003, DHP-008, DHP-009

import Foundation

/// Protocol for the local component cache/database seam.
/// Advisory only — cache hits and misses must produce identical deterministic outputs (FR-010).
/// Scope is intermediate computation artifacts only — never session artifacts,
/// source documents, OCR output, or final workflow results (FR-013).
protocol LocalComponentCacheStore: AnyObject {

    /// Whether the store has been prepared and is ready for read/write operations.
    var isReady: Bool { get }

    /// Validate or invalidate the cache against the current fingerprint and schema version.
    /// If the stored fingerprint or schema version differs from the provided values,
    /// all entries are invalidated before returning (FR-012).
    func prepare(currentFingerprint: String, schemaVersion: String)

    /// Read a cached payload by lookup key, fingerprint, and schema version.
    /// Returns nil on cache miss, stale fingerprint, incompatible schema, or any read error (FR-011).
    func read(lookupKey: String, datasetFingerprint: String, schemaVersion: String) -> Data?

    /// Write a deterministic intermediate artifact payload to the cache.
    /// Silently ignores all write errors — cache writes are best-effort (FR-010).
    func write(lookupKey: String, datasetFingerprint: String, schemaVersion: String, payload: Data)

    /// Invalidate all cached entries. Resets stored fingerprint and schema version (FR-012).
    func invalidateAll()
}
