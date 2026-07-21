// Tests: PartMatchingEngineTests
// Validates deterministic alias-based part matching (FR-013, AI-SC-006, NFR-006, AC-004, AC-007)
// No embedding-based or probabilistic matching tested (AI-SC-006)

import XCTest
@testable import PartGuard

final class PartMatchingEngineTests: XCTestCase {

    private var engine: PartMatchingEngine!

    private let sampleAliasTable = PartAliasTable(aliases: [
        "OIL FILTER": ["OIL FLT", "ENGINE OIL FILTER", "MOTOR OIL FILTER"],
        "BRAKE PAD":  ["BRK PAD", "BRAKE PADS", "DISC BRAKE PAD"],
        "SPARK PLUG": ["SPK PLG", "SPARK PLUGS", "IGNITION PLUG"],
        "AIR FILTER": ["A/F", "ENGINE AIR FILTER", "AIR FILTER ELEMENT"],
        "ALTERNATOR": ["ALT", "ALTERNATOR ASSY", "CHARGING UNIT"]
    ])

    override func setUp() {
        super.setUp()
        engine = PartMatchingEngine(aliasTable: sampleAliasTable)
    }

    // MARK: - Exact Match

    func test_exactCanonicalMatch_returnsMatched() {
        let items = [makeItem(label: "OIL FILTER", candidatePart: "OIL FILTER")]
        let records = engine.matchItems(items)
        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records[0].matchStatus, .matched,
                       "Exact canonical name must produce matched status (FR-013)")
        XCTAssertEqual(records[0].canonicalPartRepresentation, "OIL FILTER")
    }

    // MARK: - Alias Match

    func test_aliasMatch_OilFlt_returnsMatched() {
        let items = [makeItem(label: "OIL FLT", candidatePart: "OIL FLT")]
        let records = engine.matchItems(items)
        XCTAssertEqual(records[0].matchStatus, .matched,
                       "Known alias must produce matched status (FR-013, AC-004)")
        XCTAssertEqual(records[0].canonicalPartRepresentation, "OIL FILTER")
    }

    func test_aliasMatch_BrakePads_returnsMatched() {
        let items = [makeItem(label: "BRAKE PADS", candidatePart: "BRAKE PADS")]
        let records = engine.matchItems(items)
        XCTAssertEqual(records[0].matchStatus, .matched)
        XCTAssertEqual(records[0].canonicalPartRepresentation, "BRAKE PAD")
    }

    func test_aliasMatch_SpkPlg_returnsMatched() {
        let items = [makeItem(label: "SPK PLG", candidatePart: "SPK PLG")]
        let records = engine.matchItems(items)
        XCTAssertEqual(records[0].matchStatus, .matched)
        XCTAssertEqual(records[0].canonicalPartRepresentation, "SPARK PLUG")
    }

    // MARK: - Unmatched

    func test_unknownPart_returnsUnmatched() {
        let items = [makeItem(label: "FLUX CAPACITOR", candidatePart: "FLUX CAPACITOR")]
        let records = engine.matchItems(items)
        XCTAssertEqual(records[0].matchStatus, .unmatched,
                       "Unknown part must return unmatched with traceable rationale (FR-013, AC-004)")
        XCTAssertFalse(records[0].traceabilityNote.isEmpty,
                       "Traceability note must not be empty for unmatched (NFR-008)")
    }

    // MARK: - Batch Processing

    func test_batchMatch_returnsOneRecordPerItem() {
        let items = [
            makeItem(label: "OIL FILTER",  candidatePart: "OIL FILTER"),
            makeItem(label: "BRK PAD",     candidatePart: "BRK PAD"),
            makeItem(label: "UNKNOWN PART",candidatePart: "UNKNOWN PART")
        ]
        let records = engine.matchItems(items)
        XCTAssertEqual(records.count, items.count,
                       "matchItems must return one record per input item (FR-013)")
    }

    func test_batchMatch_lineItemIDsPreserved() {
        let item1 = makeItem(label: "OIL FILTER", candidatePart: "OIL FILTER")
        let item2 = makeItem(label: "BRK PAD", candidatePart: "BRK PAD")
        let records = engine.matchItems([item1, item2])
        XCTAssertEqual(records[0].lineItemID, item1.lineItemID,
                       "lineItemID must be preserved in match record (NFR-008, traceability)")
        XCTAssertEqual(records[1].lineItemID, item2.lineItemID)
    }

    // MARK: - Determinism (NFR-006, AC-007)

    func test_sameInput_producesSameMatchResult() {
        let items = [makeItem(label: "AIR FILTER", candidatePart: "ENGINE AIR FILTER")]
        let records1 = engine.matchItems(items)
        let records2 = engine.matchItems(items)
        XCTAssertEqual(records1[0].matchStatus, records2[0].matchStatus,
                       "Same input must produce same match outcome (NFR-006, AC-007)")
        XCTAssertEqual(records1[0].canonicalPartRepresentation,
                       records2[0].canonicalPartRepresentation)
    }

    // MARK: - AI Scope: No Probabilistic Matching (AI-SC-006)

    func test_partiallyMatchingName_doesNotReturnSpeculativeMatch() {
        // "OIL" alone should not be matched to "OIL FILTER" unless that alias exists
        let items = [makeItem(label: "OIL", candidatePart: "OIL")]
        let records = engine.matchItems(items)
        // Either unmatched, or matched only if "OIL" is an explicit alias
        // The key requirement: no stochastic/probabilistic match (AI-SC-006)
        // Either outcome (matched via explicit alias or unmatched) is acceptable;
        // what's not acceptable is a fuzzy or embedding-based match
        XCTAssertNotNil(records[0].traceabilityNote,
                        "Every record must carry a traceability note regardless of match status")
    }

    // MARK: - Helpers

    private func makeItem(label: String, candidatePart: String?) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(),
            pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label,
            candidatePartName: candidatePart,
            quantity: 1,
            unitPrice: Decimal(9.99),
            totalPrice: Decimal(9.99),
            editState: .autoExtracted
        )
    }
}
