// Tests: MarketPriceComparisonEngineTests
// Validates deterministic price comparison against local market observations.
// Covers: FR-014, FR-015, FR-029, AI-SC-002, AI-SC-006, NFR-006

import XCTest
@testable import PartGuard

final class MarketPriceComparisonEngineTests: XCTestCase {

    // Thresholds: >20% above median = overpriced; >30% below median = underpriced.
    private let thresholds = ComparisonThresholds(
        overpricedFractionThreshold: 0.20,
        underpricedFractionThreshold: 0.30
    )

    // OIL FILTER: observations [10.00, 12.00, 14.00] → median = 12.00
    private let oilFilterObs = MarketPriceObservationSet(
        canonicalPartRepresentation: "OIL FILTER",
        currency: "USD",
        observations: [
            PriceObservation(source: "listingA", price: 10.00, currency: "USD", observedDate: "2025-01-01", regionCode: "US"),
            PriceObservation(source: "listingB", price: 12.00, currency: "USD", observedDate: "2025-01-02", regionCode: "US"),
            PriceObservation(source: "listingC", price: 14.00, currency: "USD", observedDate: "2025-01-03", regionCode: "US")
        ],
        aggregationBasis: "median",
        datasetTimestamp: "2025-01-01",
        datasetVersion: "1.0"
    )

    // BRAKE PAD: observations [30.00, 35.00, 40.00] → median = 35.00
    private let brakePadObs = MarketPriceObservationSet(
        canonicalPartRepresentation: "BRAKE PAD",
        currency: "USD",
        observations: [
            PriceObservation(source: "listingA", price: 30.00, currency: "USD", observedDate: "2025-01-01", regionCode: "US"),
            PriceObservation(source: "listingB", price: 35.00, currency: "USD", observedDate: "2025-01-02", regionCode: "US"),
            PriceObservation(source: "listingC", price: 40.00, currency: "USD", observedDate: "2025-01-03", regionCode: "US")
        ],
        aggregationBasis: "median",
        datasetTimestamp: "2025-01-01",
        datasetVersion: "1.0"
    )

    private var engine: MarketPriceComparisonEngine!

    override func setUp() {
        super.setUp()
        engine = MarketPriceComparisonEngine(
            observations: [oilFilterObs, brakePadObs],
            thresholds: thresholds
        )
    }

    // MARK: - Within Range (FR-014)

    func test_fr014_priceAtMedian_producesWithinRangeFlag() {
        // 12.00 = median; deviation = 0% → within range
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .withinRange,
                       "Price equal to median must produce withinRange (FR-014)")
    }

    func test_fr014_priceSlightlyAboveMedian_belowThreshold_withinRange() {
        // 14.00 vs median 12.00 → +16.7%, below 20% threshold → within range
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(14.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .withinRange,
                       "Price 16.7% above median (below 20% threshold) must be withinRange (FR-014)")
    }

    // MARK: - Overpriced (FR-014, FR-015)

    func test_fr014_priceBeyondOverpricedThreshold_producesOverpricedFlag() {
        // 15.00 vs median 12.00 → +25%, exceeds 20% threshold → overpriced
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(15.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .overpriced,
                       "Price 25% above median must produce overpriced flag (FR-014, FR-015)")
    }

    func test_fr015_overpricedResult_hasNonEmptyRationale() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(20.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertFalse(outputs[0].rationale.isEmpty,
                       "Overpriced result must include deterministic rationale (FR-015)")
    }

    func test_fr015_overpricedResult_carriesExpectedPriceMetric() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(20.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertNotNil(outputs[0].expectedPriceMetric,
                        "Overpriced result must carry expected price metric (FR-015)")
    }

    func test_fr015_overpricedResult_carriesComparisonBasis() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(20.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertNotNil(outputs[0].comparisonBasis,
                        "Overpriced result must carry comparisonBasis (FR-015)")
    }

    // MARK: - Underpriced (FR-014, FR-015)

    func test_fr014_priceFarBelowMedian_producesUnderpricedFlag() {
        // 20.00 vs median 35.00 → -42.9%, exceeds 30% threshold → underpriced
        let (match, item) = makeMatchedItem(canonical: "BRAKE PAD", price: Decimal(20.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .underpriced,
                       "Price 42.9% below median must produce underpriced flag (FR-014)")
    }

    // MARK: - Insufficient Data / Failure States (FR-029)

    func test_fr029_unmatchedPart_producesUnmatchedOrInsufficientData() {
        let lineItemID = UUID()
        let match = PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: nil,
            matchStatus: .unmatched,
            matchMethod: .noMatch,
            traceabilityNote: "No canonical match"
        )
        let item = makeExtractedItem(lineItemID: lineItemID, price: Decimal(50.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        let flag = outputs[0].resultFlag
        XCTAssertTrue(flag == .unmatched || flag == .insufficientData,
                      "Unmatched part must produce unmatched or insufficientData result (FR-029)")
    }

    func test_fr029_noObservationsForCanonicalPart_producesInsufficientData() {
        // "SPARK PLUG" has no observation set in this engine instance
        let (match, item) = makeMatchedItem(canonical: "SPARK PLUG", price: Decimal(9.99))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .insufficientData,
                       "No observations for a matched part must produce insufficientData (FR-029)")
    }

    func test_fr029_itemWithNoPriceExtracted_producesInsufficientData() {
        let lineItemID = UUID()
        let match = PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: "OIL FILTER",
            matchStatus: .matched,
            matchMethod: .exactToken,
            traceabilityNote: "Exact match"
        )
        let item = ExtractedLineItem(
            lineItemID: lineItemID,
            pageID: UUID(),
            sourceTextSpan: "OIL FILTER",
            itemLabel: "OIL FILTER",
            candidatePartName: "OIL FILTER",
            quantity: nil,
            unitPrice: nil,
            totalPrice: nil,
            editState: .autoExtracted
        )
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].resultFlag, .insufficientData,
                       "Item with no extracted price must produce insufficientData (FR-029)")
    }

    func test_fr029_insufficientDataResult_hasNonEmptyRationale() {
        let (match, item) = makeMatchedItem(canonical: "SPARK PLUG", price: Decimal(9.99))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertFalse(outputs[0].rationale.isEmpty,
                       "InsufficientData result must still have a non-empty rationale (FR-029)")
    }

    // MARK: - Output Cardinality (FR-015)

    func test_fr015_oneOutputPerMatchRecord() {
        let (m1, i1) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let (m2, i2) = makeMatchedItem(canonical: "BRAKE PAD",  price: Decimal(35.00))
        let outputs = engine.compare(matchRecords: [m1, m2], extractedItems: [i1, i2])
        XCTAssertEqual(outputs.count, 2,
                       "compare must return exactly one output per match record (FR-015)")
    }

    func test_fr015_lineItemIDsPreservedInOutput() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(12.00))
        let outputs = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(outputs[0].lineItemID, item.lineItemID,
                       "Output lineItemID must equal input item's lineItemID (FR-015)")
    }

    // MARK: - Median Computation (FR-014)

    func test_fr014_medianComputationOddCount() {
        // [10.00, 12.00, 14.00] sorted → middle = 12.00
        XCTAssertEqual(oilFilterObs.medianPrice, 12.00,
                       "Odd-count median must return middle value (FR-014)")
    }

    func test_fr014_medianComputationEvenCount() {
        let obs = MarketPriceObservationSet(
            canonicalPartRepresentation: "SPARK PLUG",
            currency: "USD",
            observations: [
                PriceObservation(source: "a", price: Decimal(8.00),  currency: "USD", observedDate: "2025-01-01", regionCode: nil),
                PriceObservation(source: "b", price: Decimal(10.00), currency: "USD", observedDate: "2025-01-02", regionCode: nil)
            ],
            aggregationBasis: "median",
            datasetTimestamp: "2025-01-01",
            datasetVersion: "1.0"
        )
        XCTAssertEqual(obs.medianPrice, 9.00,
                       "Even-count median must return average of two middle values (FR-014)")
    }

    func test_fr014_emptyObservationSet_medianIsNil() {
        let obs = MarketPriceObservationSet(
            canonicalPartRepresentation: "EMPTY PART",
            currency: "USD",
            observations: [],
            aggregationBasis: "median",
            datasetTimestamp: "2025-01-01",
            datasetVersion: "1.0"
        )
        XCTAssertNil(obs.medianPrice,
                     "Empty observation set must produce nil median (FR-029)")
    }

    // MARK: - Determinism (NFR-006, AI-SC-002)

    func test_nfr006_sameInputProducesSameFlag() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(15.00))
        let out1 = engine.compare(matchRecords: [match], extractedItems: [item])
        let out2 = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(out1[0].resultFlag, out2[0].resultFlag,
                       "Same inputs must always produce same result flag (NFR-006)")
    }

    func test_nfr006_sameInputProducesSameRationale() {
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: Decimal(15.00))
        let out1 = engine.compare(matchRecords: [match], extractedItems: [item])
        let out2 = engine.compare(matchRecords: [match], extractedItems: [item])
        XCTAssertEqual(out1[0].rationale, out2[0].rationale,
                       "Same inputs must produce same rationale text (NFR-006)")
    }

    // MARK: - Helpers

    private func makeMatchedItem(canonical: String, price: Decimal) -> (PartMatchRecord, ExtractedLineItem) {
        let lineItemID = UUID()
        let match = PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: .matched,
            matchMethod: .exactToken,
            traceabilityNote: "Test match for \(canonical)"
        )
        let item = makeExtractedItem(lineItemID: lineItemID, price: price)
        return (match, item)
    }

    private func makeExtractedItem(lineItemID: UUID, price: Decimal?) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: lineItemID,
            pageID: UUID(),
            sourceTextSpan: "test line",
            itemLabel: "TEST ITEM",
            candidatePartName: "TEST ITEM",
            quantity: 1,
            unitPrice: price,
            totalPrice: price,
            editState: .autoExtracted
        )
    }
}

// MARK: - Observed Market Authority — No MSRP (FR-004, FR-015)

final class MarketPriceNoMSRPTests: XCTestCase {

    // Reuse the same canonical observation set from the main test class.
    private let oilFilterObs = MarketPriceObservationSet(
        canonicalPartRepresentation: "OIL FILTER",
        currency: "USD",
        observations: [
            PriceObservation(source: "listingA", price: 10.00, currency: "USD", observedDate: "2025-01-01", regionCode: "US"),
            PriceObservation(source: "listingB", price: 12.00, currency: "USD", observedDate: "2025-01-02", regionCode: "US"),
            PriceObservation(source: "listingC", price: 14.00, currency: "USD", observedDate: "2025-01-03", regionCode: "US")
        ],
        aggregationBasis: "median",
        datasetTimestamp: "2025-01-01",
        datasetVersion: "1.0"
    )

    private let thresholds = ComparisonThresholds(
        overpricedFractionThreshold: 0.20,
        underpricedFractionThreshold: 0.30
    )

    private var engine: MarketPriceComparisonEngine!

    override func setUp() {
        super.setUp()
        engine = MarketPriceComparisonEngine(
            observations: [oilFilterObs],
            thresholds: thresholds
        )
    }

    // MARK: - FR-004: comparisonBasis must never be MSRP

    func test_fr004_comparisonBasis_isNotMSRP() {
        // FR-004: The authoritative comparison basis is observed market data only.
        // comparisonBasis must never equal or contain "msrp" or "manufacturer".
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: 13.00)
        let output = engine.compare(matchRecords: [match], extractedItems: [item])
        let basis = output.first?.comparisonBasis?.lowercased() ?? ""
        XCTAssertFalse(basis.contains("msrp"),
                       "comparisonBasis must never contain 'msrp' — observed market data only (FR-004)")
        XCTAssertFalse(basis.contains("manufacturer"),
                       "comparisonBasis must never contain 'manufacturer' — observed market data only (FR-004)")
    }

    func test_fr004_rationale_doesNotContainMSRPLabel() {
        // FR-004: The rationale string must not reference MSRP as the comparison basis.
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: 13.00)
        let output = engine.compare(matchRecords: [match], extractedItems: [item])
        let rationale = output.first?.rationale.lowercased() ?? ""
        XCTAssertFalse(rationale.contains("msrp"),
                       "Rationale must not reference 'msrp' — authoritative basis is observed market data (FR-004)")
    }

    func test_fr004_comparisonBasis_matchesObservationSetAggregationBasis() {
        // FR-004: comparisonBasis must embed the observationSet's aggregationBasis inside the
        // "observed market (...)" wrapper required by FR-004/FR-015 "observed market" terminology.
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: 12.00)
        let output = engine.compare(matchRecords: [match], extractedItems: [item])
        let expectedBasis = "observed market (\(oilFilterObs.aggregationBasis))"
        XCTAssertEqual(output.first?.comparisonBasis, expectedBasis,
                       "comparisonBasis must equal 'observed market (<aggregationBasis>)' (FR-004, FR-015)")
    }

    func test_fr015_rationale_containsObservedMarketTerminology() {
        // FR-015: The rationale must communicate to the user that the comparison is against
        // observed market prices (not MSRP or estimated retail). We verify the word "market"
        // appears in the rationale, consistent with "market median" phrasing.
        let (match, item) = makeMatchedItem(canonical: "OIL FILTER", price: 12.00)
        let output = engine.compare(matchRecords: [match], extractedItems: [item])
        let rationale = output.first?.rationale.lowercased() ?? ""
        XCTAssertTrue(rationale.contains("market"),
                      "Rationale must contain 'market' terminology — observed market basis (FR-015)")
    }

    func test_fr003_observationSet_aggregationBasis_isObservedMarketConcept() {
        // FR-003: The dataset's aggregationBasis must express an observed-market concept
        // (e.g., "median"), not a manufacturer-supplied price label such as "msrp".
        let basis = oilFilterObs.aggregationBasis.lowercased()
        XCTAssertFalse(basis.contains("msrp"),
                       "MarketPriceObservationSet.aggregationBasis must not be 'msrp' — observed market only (FR-003)")
        XCTAssertFalse(basis.isEmpty,
                       "MarketPriceObservationSet.aggregationBasis must be non-empty (FR-003)")
    }

    // MARK: - Helpers

    private func makeMatchedItem(canonical: String, price: Decimal) -> (PartMatchRecord, ExtractedLineItem) {
        let lineItemID = UUID()
        let match = PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: .matched,
            matchMethod: .exactToken,
            traceabilityNote: "NoMSRP test match for \(canonical)"
        )
        let item = ExtractedLineItem(
            lineItemID: lineItemID,
            pageID: UUID(),
            sourceTextSpan: "test line",
            itemLabel: canonical,
            candidatePartName: canonical,
            quantity: 1,
            unitPrice: price,
            totalPrice: price,
            editState: .autoExtracted
        )
        return (match, item)
    }
}
