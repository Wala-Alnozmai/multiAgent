// Pipeline: ExtractionEngine
// Traces To: FR-008, FR-009, FR-025, FR-027, FR-028, AI-SC-002, AI-SC-003, NFR-003, NFR-005

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "ExtractionEngine")

// MARK: - Pattern Configuration

/// Deterministic parsing patterns — driven by static regex patterns only.
struct ExtractionPatterns {
    /// Regex to detect a price token: optional currency + digits + optional decimals.
    static let pricePattern = #"(?:USD\s*|CAD\s*|\$\s*)?(\d{1,6}(?:[.,]\d{1,3})*(?:\.\d{1,2})?)"#
    /// Regex for quantity tokens: digits optionally followed by x/EA/PC/QTY.
    static let quantityPattern = #"(?:QTY:?\s*)?(\d{1,4})\s*(?:X|EA|PC|PCS)?"#
    /// Minimum price threshold — anything below is assumed non-price.
    static let minimumPrice: Decimal = 0.01
}

// MARK: - Engine

/// Deterministic line-item extraction from normalized documents.
struct ExtractionEngine {

    // MARK: - Public Entry Point

    func extractLineItems(from doc: NormalizedDocument) -> [ExtractedLineItem] {
        log.info("[ExtractionEngine] ENTER extractLineItems — documentID=\(doc.documentID) lineCount=\(doc.normalizedLines.count)")

        var items: [ExtractedLineItem] = []

        for line in doc.normalizedLines {
            if let item = parseLine(line, pageID: doc.pageID) {
                items.append(item)
            }
        }

        log.info("[ExtractionEngine] EXIT extractLineItems — extracted=\(items.count) items")
        return items
    }

    // MARK: - Private Parsing

    private func parseLine(_ line: String, pageID: UUID) -> ExtractedLineItem? {
        // Skip lines that are clearly not part/service lines (headers, totals, etc.)
        let skip = ["TOTAL", "SUBTOTAL", "TAX", "RECEIPT", "INVOICE", "DATE:", "PAGE ", "THANK YOU"]
        for marker in skip {
            if line.hasPrefix(marker) || line == marker { return nil }
        }

        // Must have at least one alphabetic word (label candidate)
        guard line.contains(where: \.isLetter) else { return nil }

        // Extract prices
        let prices = extractPrices(from: line)
        let quantity = extractQuantity(from: line)

        // Need either a price or a recognizable label to be a candidate
        let label = extractLabel(from: line, removingPrices: prices, removingQuantity: quantity)
        guard !label.isEmpty else { return nil }

        // Assign unit/total price deterministically
        let unitPrice: Decimal?
        let totalPrice: Decimal?
        if prices.count >= 2 {
            unitPrice  = prices.min()
            totalPrice = prices.max()
        } else {
            unitPrice  = prices.first
            totalPrice = nil
        }

        return ExtractedLineItem(
            lineItemID: UUID(),
            pageID: pageID,
            sourceTextSpan: line,
            itemLabel: label,
            candidatePartName: deriveCandidatePartName(from: label),
            quantity: quantity,
            unitPrice: unitPrice,
            totalPrice: totalPrice,
            editState: .autoExtracted
        )
    }

    private func extractPrices(from line: String) -> [Decimal] {
        guard let regex = try? NSRegularExpression(pattern: ExtractionPatterns.pricePattern) else {
            return []
        }
        let range = NSRange(line.startIndex..., in: line)
        let matches = regex.matches(in: line, range: range)
        return matches.compactMap { match -> Decimal? in
            guard let r = Range(match.range(at: 1), in: line) else { return nil }
            let raw = String(line[r])
            guard let value = NormalizationEngine.parsePrice(raw),
                  value >= ExtractionPatterns.minimumPrice else { return nil }
            return value
        }
    }

    private func extractQuantity(from line: String) -> Double? {
        // Look for explicit quantity markers first
        let qtyPatterns = [#"QTY:?\s*(\d+)"#, #"(\d+)\s*(?:X|EA|PCS?)\b"#]
        for pattern in qtyPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let r = Range(match.range(at: 1), in: line) {
                return Double(String(line[r]))
            }
        }
        return nil
    }

    private func extractLabel(from line: String, removingPrices: [Decimal], removingQuantity: Double?) -> String {
        var cleaned = line
        // Remove price tokens
        if let regex = try? NSRegularExpression(pattern: ExtractionPatterns.pricePattern) {
            let range = NSRange(cleaned.startIndex..., in: cleaned)
            cleaned = regex.stringByReplacingMatches(in: cleaned, range: range, withTemplate: "")
        }
        // Remove quantity tokens
        if let regex = try? NSRegularExpression(pattern: ExtractionPatterns.quantityPattern) {
            let range = NSRange(cleaned.startIndex..., in: cleaned)
            cleaned = regex.stringByReplacingMatches(in: cleaned, range: range, withTemplate: "")
        }
        // Remove leftover punctuation clusters
        cleaned = cleaned.components(separatedBy: .punctuationCharacters).joined(separator: " ")
        cleaned = cleaned.components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return cleaned
    }

    /// Heuristic: if the label looks like a part noun (not a service verb prefix), use it.
    private func deriveCandidatePartName(from label: String) -> String? {
        let serviceVerbs = ["LABOR", "INSTALL", "DIAGNOSE", "FLUSH", "CHECK", "INSPECT", "ALIGNMENT", "BALANCE"]
        let upper = label.uppercased()
        for verb in serviceVerbs where upper.hasPrefix(verb) {
            return nil
        }
        return label.isEmpty ? nil : label
    }
}
