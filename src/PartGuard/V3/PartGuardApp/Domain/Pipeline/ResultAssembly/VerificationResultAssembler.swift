// Pipeline: VerificationResultAssembler
// Traces To: FR-015, FR-016, FR-017, FR-028, FR-029, AI-SC-004, AI-SC-010, NFR-003, NFR-008

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "VerificationResultAssembler")

/// Assembles per-part verification results and a receipt summary from comparison outputs.
/// Produces only deterministic status labels and evidence fragments — no autonomous decisions (AI-SC-004).
struct VerificationResultAssembler {

    // MARK: - Public Entry Point

    struct AssemblyOutput {
        let results: [VerificationResult]
        let summary: ReceiptVerificationSummary
    }

    func assemble(
        sessionID: UUID,
        extractedItems: [ExtractedLineItem],
        matchRecords: [PartMatchRecord],
        comparisonOutputs: [MarketPriceComparisonEngine.ComparisonOutput]
    ) -> AssemblyOutput {
        log.info("[VerificationResultAssembler] ENTER assemble — sessionID=\(sessionID) items=\(extractedItems.count)")

        let matchByLineItem   = Dictionary(uniqueKeysWithValues: matchRecords.map { ($0.lineItemID, $0) })
        let compByLineItem    = Dictionary(uniqueKeysWithValues: comparisonOutputs.map { ($0.lineItemID, $0) })

        var results: [VerificationResult] = []

        for item in extractedItems {
            let match = matchByLineItem[item.lineItemID]
            let comp  = compByLineItem[item.lineItemID]
            let result = buildResult(item: item, match: match, comp: comp)
            results.append(result)
        }

        let summary = buildSummary(sessionID: sessionID, results: results)
        log.info("[VerificationResultAssembler] EXIT assemble — results=\(results.count) flagged=\(summary.flaggedCount)")
        return AssemblyOutput(results: results, summary: summary)
    }

    // MARK: - Private

    private func buildResult(
        item: ExtractedLineItem,
        match: PartMatchRecord?,
        comp: MarketPriceComparisonEngine.ComparisonOutput?
    ) -> VerificationResult {
        let matchStatus = match?.matchStatus ?? .insufficientData
        let flag        = comp?.resultFlag ?? .insufficientData
        let rationale   = buildRationale(item: item, match: match, comp: comp)

        return VerificationResult(
            resultID: UUID(),
            lineItemID: item.lineItemID,
            matchStatus: matchStatus,
            canonicalPartRepresentation: match?.canonicalPartRepresentation,
            comparisonBasis: comp?.comparisonBasis,
            expectedPriceMetric: comp?.expectedPriceMetric,
            expectedPriceRangeLow: comp?.expectedPriceRangeLow,
            expectedPriceRangeHigh: comp?.expectedPriceRangeHigh,
            observedDocumentPrice: comp?.observedDocumentPrice,
            deviationMeasure: comp?.deviationMeasure,
            resultFlag: flag,
            rationale: rationale
        )
    }

    /// Deterministic rationale assembled from rule outputs and evidence fragments.
    /// Never free-form generated. No LLM (AI-SC-003).
    private func buildRationale(
        item: ExtractedLineItem,
        match: PartMatchRecord?,
        comp: MarketPriceComparisonEngine.ComparisonOutput?
    ) -> String {
        var parts: [String] = []

        // Match evidence
        if let match {
            switch match.matchStatus {
            case .matched:
                parts.append("Matched to canonical part '\(match.canonicalPartRepresentation ?? "unknown")' via \(match.matchMethod.rawValue).")
            case .partialMatch:
                parts.append("Partially matched to '\(match.canonicalPartRepresentation ?? "unknown")' via \(match.matchMethod.rawValue). Review recommended.")
            case .unmatched:
                parts.append("Part name '\(item.itemLabel)' could not be mapped to a canonical entry in the local parts dictionary.")
            case .insufficientData:
                parts.append("Insufficient data to attempt part matching.")
            }
        } else {
            parts.append("No match record available.")
        }

        // Comparison evidence
        if let comp {
            parts.append(comp.rationale)
        } else {
            parts.append("No observed market price comparison was performed.")
        }

        return parts.joined(separator: " ")
    }

    private func buildSummary(sessionID: UUID, results: [VerificationResult]) -> ReceiptVerificationSummary {
        ReceiptVerificationSummary(
            sessionID: sessionID,
            totalLineItems: results.count,
            matchedCount: results.filter { $0.matchStatus == .matched || $0.matchStatus == .partialMatch }.count,
            flaggedCount: results.filter { $0.resultFlag == .overpriced || $0.resultFlag == .underpriced }.count,
            unmatchedCount: results.filter { $0.matchStatus == .unmatched }.count,
            insufficientDataCount: results.filter { $0.resultFlag == .insufficientData }.count,
            producedAt: Date()
        )
    }
}
