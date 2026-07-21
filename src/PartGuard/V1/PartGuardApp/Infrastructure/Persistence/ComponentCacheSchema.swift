// Infrastructure: ComponentCacheSchema
// Traces To: FR-009, FR-010, FR-011, FR-012, DATA-003, DHP-008, DHP-009

import Foundation

/// Centralizes cache schema version and dataset fingerprint rules (FR-012, DATA-003).
/// Invalidation policy: any change to currentSchemaVersion or the dataset fingerprint
/// must invalidate all cached entries before the cache can be used again.
enum ComponentCacheSchema {

    /// Bump this string whenever the cache key structure or payload encoding changes.
    static let currentSchemaVersion = "1.0"

    /// Compute a stable, deterministic fingerprint from sorted dataset version references
    /// plus the current schema version.
    /// Format: "cache_schema:<schemaVersion>|<name1>:<version1>|<name2>:<version2>|..."
    static func datasetFingerprint(from versionReferences: [String: String]) -> String {
        let sortedPairs = versionReferences
            .sorted(by: { $0.key < $1.key })
            .map { "\($0.key):\($0.value)" }
            .joined(separator: "|")
        return "cache_schema:\(currentSchemaVersion)|\(sortedPairs)"
    }

    /// Compute a stable composite cache key for a given lookup key and fingerprint.
    static func cacheKey(lookupKey: String, fingerprint: String) -> String {
        "\(fingerprint)|lookup:\(lookupKey)"
    }
}
