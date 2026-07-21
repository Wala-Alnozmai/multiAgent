// Pipeline: PartMatchingEngine
// Traces To: FR-013, FR-025, FR-027, AI-SC-002, AI-SC-006, NFR-003, NFR-006

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "PartMatchingEngine")

// MARK: - Alias Table (loaded from PartAliases.json)

struct PartAliasTable: Codable {
    /// Map of canonical part name → list of known aliases.
    let aliases: [String: [String]]

    /// Build reverse lookup: alias → canonical.
    func buildReverseLookup() -> [String: String] {
        var map: [String: String] = [:]
        for (canonical, aliasList) in aliases {
            map[canonical.uppercased()] = canonical
            for alias in aliasList {
                map[alias.uppercased()] = canonical
            }
        }
        return map
    }
}

// MARK: - Engine

/// Deterministic part matching via canonicalization tables and token rules only.
/// No embedding-based or probabilistic matching (AI-SC-006).
struct PartMatchingEngine {

    private let reverseLookup: [String: String]   // alias.uppercased() → canonical

    init(aliasTable: PartAliasTable) {
        self.reverseLookup = aliasTable.buildReverseLookup()
    }

    // MARK: - Public Entry Point

    func matchItems(_ items: [ExtractedLineItem]) -> [PartMatchRecord] {
        log.info("[PartMatchingEngine] ENTER matchItems — count=\(items.count)")
        let records = items.map { matchItem($0) }
        let matched   = records.filter { $0.matchStatus == .matched }.count
        let unmatched = records.filter { $0.matchStatus == .unmatched }.count
        log.info("[PartMatchingEngine] EXIT matchItems — matched=\(matched) unmatched=\(unmatched)")
        return records
    }

    // MARK: - Private Deterministic Matching

    private func matchItem(_ item: ExtractedLineItem) -> PartMatchRecord {
        let candidate = (item.candidatePartName ?? item.itemLabel).uppercased()

        // Strategy 1: Exact token lookup
        if let canonical = reverseLookup[candidate] {
            return makeRecord(item: item, canonical: canonical, status: .matched,
                              method: .exactToken, note: "Exact alias match: '\(candidate)' → '\(canonical)'")
        }

        // Strategy 2: Token subset match — any alias token set that is a subset of candidate tokens
        let candidateTokens = Set(tokenize(candidate))
        for (alias, canonical) in reverseLookup {
            let aliasTokens = Set(tokenize(alias))
            if !aliasTokens.isEmpty && aliasTokens.isSubset(of: candidateTokens) {
                return makeRecord(item: item, canonical: canonical, status: .partialMatch,
                                  method: .ruleBasedToken, note: "Token subset match: alias tokens \(aliasTokens) found in candidate tokens")
            }
        }

        // Strategy 3: Normalized alias — drop short stop words and retry
        let stripped = stripStopWords(from: candidate)
        if !stripped.isEmpty, let canonical = reverseLookup[stripped] {
            return makeRecord(item: item, canonical: canonical, status: .partialMatch,
                              method: .normalizedAlias, note: "Normalized alias match after stop-word removal")
        }

        // No match
        return makeRecord(item: item, canonical: nil, status: .unmatched,
                          method: .noMatch, note: "No canonical match found for '\(candidate)'")
    }

    private func tokenize(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 1 }
    }

    private func stripStopWords(from text: String) -> String {
        let stopWords: Set<String> = ["THE", "A", "AN", "FOR", "OF", "AND", "WITH", "OR", "IN", "ON"]
        return tokenize(text)
            .filter { !stopWords.contains($0) }
            .joined(separator: " ")
    }

    private func makeRecord(
        item: ExtractedLineItem,
        canonical: String?,
        status: MatchStatus,
        method: MatchMethod,
        note: String
    ) -> PartMatchRecord {
        PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: item.lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: status,
            matchMethod: method,
            traceabilityNote: note
        )
    }
}
