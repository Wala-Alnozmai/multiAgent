// Tests: VerificationResultAssemblerTests
// Validates receipt verification result and summary assembly.
// Covers: FR-015, FR-016, FR-017, FR-028, FR-029, AI-SC-004, NFR-006

import XCTest
@testable import PartGuard

final class VerificationResultAssemblerTests: XCTestCase {

    private let assembler = VerificationResultAssembler()
    private let sessionID = UUID()

    // MARK: - Per-Part Result (FR-015)

    func test_fr015_resultCountMatchesItemCount() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results.count, 1,
                       "assemble must produce one result per extracted item (FR-015)")
    }

    func test_fr015_resultCarriesMatchStatus() {
        let item  = makeItem(label: "BRAKE PAD", price: Decimal(34.99))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "BRAKE PAD", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results[0].matchStatus, .matched,
                       "Result must carry the match status from the match record (FR-015)")
    }

    func test_fr015_resultCarriesCanonicalRepresentation() {
        let item  = makeItem(label: "SPARK PLUG", price: Decimal(8.99))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "SPARK PLUG", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results[0].canonicalPartRepresentation, "SPARK PLUG",
                       "Result must carry canonical part representation (FR-015)")
    }

    func test_fr015_resultCarriesResultFlag() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(20.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .overpriced)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results[0].resultFlag, .overpriced,
                       "Result must carry result flag from comparison output (FR-015)")
    }

    func test_fr015_resultHasNonEmptyRationale() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertFalse(output.results[0].rationale.isEmpty,
                       "Every result must include a non-empty deterministic rationale (FR-015)")
    }

    func test_fr015_lineItemIDPreservedInResult() {
        let item  = makeItem(label: "AIR FILTER", price: Decimal(14.99))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "AIR FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.results[0].lineItemID, item.lineItemID,
                       "Result lineItemID must equal input item lineItemID (FR-015, FR-028)")
    }

    // MARK: - Receipt Summary (FR-016)

    func test_fr016_summaryTotalCountMatchesItemCount() {
        let items   = [makeItem(label: "OIL FILTER", price: Decimal(12.00)),
                       makeItem(label: "BRAKE PAD",  price: Decimal(34.99))]
        let matches = items.map { makeMatchRecord(lineItemID: $0.lineItemID, canonical: $0.itemLabel, status: .matched) }
        let comps   = items.map { makeCompOutput(lineItemID: $0.lineItemID, flag: .withinRange) }

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: items,
            matchRecords: matches,
            comparisonOutputs: comps
        )
        XCTAssertEqual(output.summary.totalLineItems, 2,
                       "Summary totalLineItems must equal item count (FR-016)")
    }

    func test_fr016_summaryFlaggedCountCorrect() {
        let item1 = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let item2 = makeItem(label: "BRAKE PAD",  price: Decimal(99.00))
        let matches = [
            makeMatchRecord(lineItemID: item1.lineItemID, canonical: item1.itemLabel, status: .matched),
            makeMatchRecord(lineItemID: item2.lineItemID, canonical: item2.itemLabel, status: .matched)
        ]
        let comps = [
            makeCompOutput(lineItemID: item1.lineItemID, flag: .withinRange),
            makeCompOutput(lineItemID: item2.lineItemID, flag: .overpriced)
        ]

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item1, item2],
            matchRecords: matches,
            comparisonOutputs: comps
        )
        XCTAssertEqual(output.summary.flaggedCount, 1,
                       "Summary flaggedCount must count overpriced+underpriced items (FR-016)")
    }

    func test_fr016_summaryUnmatchedCountCorrect() {
        let item  = makeItem(label: "FLUX CAPACITOR", price: Decimal(999.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: nil, status: .unmatched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .unmatched)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.summary.unmatchedCount, 1,
                       "Summary unmatchedCount must count unmatched items (FR-016)")
    }

    func test_fr016_summarySessionIDPreserved() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.summary.sessionID, sessionID,
                       "Summary must preserve sessionID (FR-016)")
    }

    func test_fr016_summaryInsufficientDataCountCorrect() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .insufficientData)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        XCTAssertEqual(output.summary.insufficientDataCount, 1,
                       "Summary insufficientDataCount must count items with no price comparison data (FR-016)")
    }

    // MARK: - Partial / Failure State (FR-029)

    func test_fr029_noMatchRecord_resultFlagIsInsufficientData() {
        let item = makeItem(label: "OIL FILTER", price: Decimal(12.00))

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [],
            comparisonOutputs: []
        )
        XCTAssertEqual(output.results[0].resultFlag, .insufficientData,
                       "Item with no match record must produce insufficientData (FR-029)")
    }

    func test_fr029_noMatchRecord_summaryInsufficientDataCountIncremented() {
        let item = makeItem(label: "OIL FILTER", price: Decimal(12.00))

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [],
            comparisonOutputs: []
        )
        XCTAssertGreaterThanOrEqual(output.summary.insufficientDataCount, 1,
                                    "Summary insufficientDataCount must count items missing comparison (FR-029)")
    }

    func test_fr029_emptyItemsList_summaryTotalIsZero() {
        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [],
            matchRecords: [],
            comparisonOutputs: []
        )
        XCTAssertEqual(output.summary.totalLineItems, 0,
                       "Empty input must produce zero total items in summary (FR-029)")
        XCTAssertTrue(output.results.isEmpty,
                      "Empty input must produce empty results (FR-029)")
    }

    // MARK: - Workflow Distinction (FR-017)

    func test_fr017_rationaleContainsMatchEvidence() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        // Rationale for receipt verification must reference match and comparison evidence
        let rationale = output.results[0].rationale
        XCTAssertTrue(rationale.lowercased().contains("match") || rationale.lowercased().contains("canonical"),
                      "Receipt verification rationale must include match evidence (FR-017)")
    }

    // MARK: - AI-SC-004: No Autonomous Approve/Reject Language

    func test_aisc004_rationaleContainsNoAutonomousDecisionLanguage() {
        let item  = makeItem(label: "OIL FILTER", price: Decimal(12.00))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "OIL FILTER", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .overpriced)

        let output = assembler.assemble(
            sessionID: sessionID,
            extractedItems: [item],
            matchRecords: [match],
            comparisonOutputs: [comp]
        )
        let rationale = output.results[0].rationale.lowercased()
        for phrase in ["approved", "rejected", "authorized", "do not pay", "refuse repair", "you must"] {
            XCTAssertFalse(rationale.contains(phrase),
                           "Rationale must not contain autonomous decision phrase '\(phrase)' (AI-SC-004)")
        }
    }

    // MARK: - Determinism (NFR-006)

    func test_nfr006_sameInputProducesSameMatchStatus() {
        let item  = makeItem(label: "BRAKE PAD", price: Decimal(34.99))
        let match = makeMatchRecord(lineItemID: item.lineItemID, canonical: "BRAKE PAD", status: .matched)
        let comp  = makeCompOutput(lineItemID: item.lineItemID, flag: .withinRange)

        let out1 = assembler.assemble(sessionID: sessionID, extractedItems: [item],
                                      matchRecords: [match], comparisonOutputs: [comp])
        let out2 = assembler.assemble(sessionID: sessionID, extractedItems: [item],
                                      matchRecords: [match], comparisonOutputs: [comp])
        XCTAssertEqual(out1.results[0].matchStatus, out2.results[0].matchStatus,
                       "Same input must always produce same match status (NFR-006)")
        XCTAssertEqual(out1.summary.totalLineItems, out2.summary.totalLineItems,
                       "Same input must produce same summary counts (NFR-006)")
    }

    // MARK: - Helpers

    private func makeItem(label: String, price: Decimal) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(),
            pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label,
            candidatePartName: label,
            quantity: 1,
            unitPrice: price,
            totalPrice: price,
            editState: .autoExtracted
        )
    }

    private func makeMatchRecord(
        lineItemID: UUID,
        canonical: String?,
        status: MatchStatus
    ) -> PartMatchRecord {
        PartMatchRecord(
            matchRecordID: UUID(),
            lineItemID: lineItemID,
            canonicalPartRepresentation: canonical,
            matchStatus: status,
            matchMethod: status == .matched ? .exactToken : .noMatch,
            traceabilityNote: "Test note for status=\(status.rawValue)"
        )
    }

    private func makeCompOutput(
        lineItemID: UUID,
        flag: ResultFlag
    ) -> MarketPriceComparisonEngine.ComparisonOutput {
        MarketPriceComparisonEngine.ComparisonOutput(
            lineItemID: lineItemID,
            canonicalPartRepresentation: "TEST PART",
            comparisonBasis: "median",
            expectedPriceMetric: Decimal(12.00),
            expectedPriceRangeLow: Decimal(9.60),
            expectedPriceRangeHigh: Decimal(14.40),
            observedDocumentPrice: Decimal(12.00),
            deviationMeasure: Decimal(0),
            resultFlag: flag,
            rationale: "Test rationale: flag=\(flag.rawValue)"
        )
    }
}
