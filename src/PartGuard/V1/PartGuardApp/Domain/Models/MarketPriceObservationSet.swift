// Domain Model: MarketPriceObservationSet — DM-007
// Traces To: FR-014, FR-015, FR-016, DHP-011, DD-007

import Foundation

/// A single observed market price listing for a canonical part.
struct PriceObservation: Codable {
    let source: String
    let price: Decimal
    let currency: String
    let observedDate: String   // ISO-8601 date string
    let regionCode: String?
}

/// Locally stored deterministic price observations for one canonical part.
/// Acquisition and refresh are out-of-scope seams (DHP-011, AQ-003).
struct MarketPriceObservationSet: Codable, Identifiable {
    let canonicalPartRepresentation: String
    let currency: String
    let observations: [PriceObservation]
    let aggregationBasis: String   // e.g. "median", "mean"
    let datasetTimestamp: String   // ISO-8601
    let datasetVersion: String

    var id: String { canonicalPartRepresentation }

    /// Deterministic median of observed prices.
    var medianPrice: Decimal? {
        guard !observations.isEmpty else { return nil }
        let sorted = observations.map(\.price).sorted()
        let mid = sorted.count / 2
        return sorted.count.isMultiple(of: 2)
            ? (sorted[mid - 1] + sorted[mid]) / 2
            : sorted[mid]
    }

    /// Deterministic mean of observed prices.
    var meanPrice: Decimal? {
        guard !observations.isEmpty else { return nil }
        let total = observations.reduce(Decimal(0)) { $0 + $1.price }
        return total / Decimal(observations.count)
    }
}
