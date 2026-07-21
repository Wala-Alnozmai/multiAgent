// Pipeline: NormalizationEngine
// Traces To: FR-007, FR-025, FR-027, FR-028, AI-SC-002, AI-SC-003, NFR-003, NFR-006
// All logic is deterministic rule-based. No LLM or probabilistic step.

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "NormalizationEngine")

// MARK: - Rule Configuration

/// Loaded from NormalizationRules.json (versioned configuration, not hard-coded).
struct NormalizationRuleSet: Codable {
    /// Abbreviation expansions, e.g. {"OIL FLT": "OIL FILTER"}.
    let abbreviationExpansions: [String: String]
    /// Currency symbols to normalize to currency codes.
    let currencySymbolMap: [String: String]
    /// Characters to strip or replace in part tokens.
    let stripCharacters: String
}

// MARK: - Engine

/// Deterministic text normalization engine. No external dependencies beyond Foundation.
struct NormalizationEngine {

    private let ruleSet: NormalizationRuleSet

    init(ruleSet: NormalizationRuleSet) {
        self.ruleSet = ruleSet
    }

    // MARK: - Public Entry Point

    /// Normalize an OCRResult page into a NormalizedDocument.
    func normalize(ocrResult: OCRResult) -> NormalizedDocument {
        log.info("[NormalizationEngine] ENTER normalize — documentID=\(ocrResult.documentID) pageIndex=\(ocrResult.pageIndex)")

        let rawText = ocrResult.fullText
        let normalized = normalizeText(rawText)
        let lines = splitAndNormalizeLines(normalized)
        let currency = detectCurrency(in: rawText)

        let result = NormalizedDocument(
            documentID: ocrResult.documentID,
            pageID: ocrResult.pageID,
            normalizedText: normalized,
            detectedCurrency: currency,
            normalizedLines: lines,
            producedAt: Date()
        )

        log.info("[NormalizationEngine] EXIT normalize — pageID=\(result.pageID) lineCount=\(lines.count) currency=\(currency ?? "nil")")
        return result
    }

    // MARK: - Private Deterministic Steps

    private func normalizeText(_ text: String) -> String {
        var result = text

        // Step 1: Uppercase for uniform token matching
        result = result.uppercased()

        // Step 2: Normalize whitespace (collapse multiple spaces/tabs)
        result = result.components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        // Step 3: Strip non-printable characters
        let stripSet = CharacterSet(charactersIn: ruleSet.stripCharacters)
        result = result.components(separatedBy: stripSet).joined()

        // Step 4: Apply abbreviation expansions (longest match first for determinism)
        let sorted = ruleSet.abbreviationExpansions.keys.sorted { $0.count > $1.count }
        for abbr in sorted {
            if let expansion = ruleSet.abbreviationExpansions[abbr] {
                result = result.replacingOccurrences(of: abbr, with: expansion)
            }
        }

        // Step 5: Normalize currency symbols to codes
        for (symbol, code) in ruleSet.currencySymbolMap {
            result = result.replacingOccurrences(of: symbol, with: code + " ")
        }

        return result
    }

    private func splitAndNormalizeLines(_ text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Detects currency from raw text using symbol map. Returns ISO code or nil.
    private func detectCurrency(in text: String) -> String? {
        for (symbol, code) in ruleSet.currencySymbolMap {
            if text.contains(symbol) { return code }
        }
        return nil
    }

    // MARK: - Numeric Normalization Helper (used by ExtractionEngine)

    /// Parse a price string such as "$14.99", "14,99", "USD 14.99" into a Decimal.
    static func parsePrice(_ raw: String) -> Decimal? {
        var s = raw.uppercased()
        // Strip known currency codes and symbols
        let stripPrefixes = ["USD", "CAD", "EUR", "GBP", "$", "€", "£"]
        for prefix in stripPrefixes { s = s.replacingOccurrences(of: prefix, with: "") }
        // Normalize European decimal comma
        let commaCount = s.filter { $0 == "," }.count
        let dotCount = s.filter { $0 == "." }.count
        if commaCount == 1 && dotCount == 0 {
            s = s.replacingOccurrences(of: ",", with: ".")
        } else {
            s = s.replacingOccurrences(of: ",", with: "")
        }
        s = s.trimmingCharacters(in: .whitespaces)
        return Decimal(string: s)
    }

    /// Parse a quantity string such as "2", "2x", "QTY: 3".
    static func parseQuantity(_ raw: String) -> Double? {
        var s = raw.uppercased()
            .replacingOccurrences(of: "QTY:", with: "")
            .replacingOccurrences(of: "QTY", with: "")
            .replacingOccurrences(of: "X", with: "")
            .trimmingCharacters(in: .whitespaces)
        return Double(s)
    }
}
