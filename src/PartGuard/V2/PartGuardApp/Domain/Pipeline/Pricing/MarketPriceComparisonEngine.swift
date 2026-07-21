// Pipeline: MarketPriceComparisonEngine
// Traces To: FR-014, FR-015, FR-016, FR-025, FR-027, FR-029, AI-SC-002, AI-SC-006, NFR-003, NFR-006

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "MarketPriceComparisonEngine")

// MARK: - Threshold Configuration

/// Loaded from ComparisonThresholds.placeholder.json (AQ-007: exact values TBD by requirements).
struct ComparisonThresholds: Codable {
    let overpricedFractionThreshold: Double    // e.g. 0.20 means >20% above median = flagged overpriced
    let underpricedFractionThreshold: Double   // e.g. 0.30 means >30% below median = flagged (suspiciously low)
}

// MARK: - Engine

/// Deterministic price comparison against local observation datasets.
/// No live web fetches. No AI ranking (AI-SC-006, DD-007).
struct MarketPriceComparisonEngine {

    private let observationsByCanonical: [String: MarketPriceObservationSet]
    private let thresholds: ComparisonThresholds

    init(
        observations: [MarketPriceObservationSet],
        thresholds: ComparisonThresholds
    ) {
        var map: [String: MarketPriceObservationSet] = [:]
        for obs in observations {
            map[obs.canonicalPartRepresentation.uppercased()] = obs
        }
        self.observationsByCanonical = map
        self.thresholds = thresholds
    }

    // MARK: - Public Entry Point

    struct ComparisonOutput {
        let lineItemID: UUID
        let canonicalPartRepresentation: String?
        let comparisonBasis: String?
        let expectedPriceMetric: Decimal?
        let expectedPriceRangeLow: Decimal?
        let expectedPriceRangeHigh: Decimal?
        let observedDocumentPrice: Decimal?
        let deviationMeasure: Decimal?
        let resultFlag: ResultFlag
        let rationale: String
    }

    func compare(
        matchRecords: [PartMatchRecord],
        extractedItems: [ExtractedLineItem]
    ) -> [ComparisonOutput] {
        log.info("[MarketPriceComparisonEngine] ENTER compare — matchCount=\(matchRecords.count)")

        let itemByID = Dictionary(uniqueKeysWithValues: extractedItems.map { ($0.lineItemID, $0) })
        let results = matchRecords.map { record -> ComparisonOutput in
            let item = itemByID[record.lineItemID]
            return compareRecord(record, item: item)
        }

        let flagged = results.filter { $0.resultFlag == .overpriced || $0.resultFlag == .underpriced }.count
        let noData  = results.filter { $0.resultFlag == .insufficientData }.count
        log.info("[MarketPriceComparisonEngine] EXIT compare — flagged=\(flagged) insufficientData=\(noData)")
        return results
    }

    // MARK: - Private Deterministic Comparison

    private func compareRecord(_ record: PartMatchRecord, item: ExtractedLineItem?) -> ComparisonOutput {
        guard record.matchStatus == .matched || record.matchStatus == .partialMatch,
              let canonical = record.canonicalPartRepresentation else {
            return noDataOutput(record: record, item: item,
                                rationale: "Part unmatched — no canonical representation to compare against.")
        }

        guard let observationSet = observationsByCanonical[canonical.uppercased()],
              let median = observationSet.medianPrice,
              median > 0 else {
            return noDataOutput(record: record, item: item,
                                rationale: "No market observations available for '\(canonical)' in local dataset.")
        }

        let documentPrice = item?.totalPrice ?? item?.unitPrice
        guard let docPrice = documentPrice, docPrice > 0 else {
            return noDataOutput(record: record, item: item,
                                rationale: "No document price extracted for '\(canonical)'.")
        }

        // Deterministic deviation: (observed - expected) / expected
        let deviation = (docPrice - median) as Decimal
        let deviationFraction = Double(truncating: (deviation / median) as NSDecimalNumber)

        let flag: ResultFlag
        let rationale: String

        if deviationFraction > thresholds.overpricedFractionThreshold {
            flag = .overpriced
            rationale = "Document price \(formatPrice(docPrice)) is \(String(format: "%.1f", deviationFraction * 100))% above observed market median \(formatPrice(median)) (\(observationSet.aggregationBasis), \(observationSet.observations.count) observations, observed market dataset v\(observationSet.datasetVersion))."
        } else if deviationFraction < -thresholds.underpricedFractionThreshold {
            flag = .underpriced
            rationale = "Document price \(formatPrice(docPrice)) is \(String(format: "%.1f", abs(deviationFraction) * 100))% below observed market median \(formatPrice(median)) — unusually low (observed market dataset v\(observationSet.datasetVersion))."
        } else {
            flag = .withinRange
            rationale = "Document price \(formatPrice(docPrice)) is within acceptable range of observed market median \(formatPrice(median)) (deviation: \(String(format: "%.1f", deviationFraction * 100))%, observed market dataset v\(observationSet.datasetVersion))."
        }

        // Compute a simple ±20% expected range for display
        let rangeLow  = median * Decimal(1.0 - thresholds.overpricedFractionThreshold)
        let rangeHigh = median * Decimal(1.0 + thresholds.overpricedFractionThreshold)

        return ComparisonOutput(
            lineItemID: record.lineItemID,
            canonicalPartRepresentation: canonical,
            comparisonBasis: "observed market (\(observationSet.aggregationBasis))",
            expectedPriceMetric: median,
            expectedPriceRangeLow: rangeLow,
            expectedPriceRangeHigh: rangeHigh,
            observedDocumentPrice: docPrice,
            deviationMeasure: Decimal(deviationFraction),
            resultFlag: flag,
            rationale: rationale
        )
    }

    private func noDataOutput(record: PartMatchRecord, item: ExtractedLineItem?, rationale: String) -> ComparisonOutput {
        let flag: ResultFlag = record.matchStatus == .unmatched ? .unmatched : .insufficientData
        return ComparisonOutput(
            lineItemID: record.lineItemID,
            canonicalPartRepresentation: record.canonicalPartRepresentation,
            comparisonBasis: nil,
            expectedPriceMetric: nil,
            expectedPriceRangeLow: nil,
            expectedPriceRangeHigh: nil,
            observedDocumentPrice: item?.totalPrice ?? item?.unitPrice,
            deviationMeasure: nil,
            resultFlag: flag,
            rationale: rationale
        )
    }

    private func formatPrice(_ price: Decimal) -> String {
        let ns = price as NSDecimalNumber
        return String(format: "$%.2f", ns.doubleValue)
    }
}
