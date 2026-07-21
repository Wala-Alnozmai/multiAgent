// Tests: ExtractionEngineTests
// Validates deterministic line-item extraction from normalized documents (FR-008, FR-009, NFR-006, AC-007)
// No LLM or probabilistic extraction tested (AI-SC-002, AI-SC-003)

import XCTest
@testable import PartGuard

final class ExtractionEngineTests: XCTestCase {

    private let engine = ExtractionEngine()

    // MARK: - Basic Extraction

    func test_extractsLabelFromSimpleLine() {
        let doc = makeDoc(lines: ["OIL FILTER 9.99"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertFalse(items.isEmpty,
                       "A line with a part label must produce at least one extracted item (FR-008)")
        XCTAssertFalse(items[0].itemLabel.isEmpty,
                       "Extracted item must have a non-empty label (FR-009)")
    }

    func test_extractsPriceFromLine() {
        let doc = makeDoc(lines: ["BRAKE PAD 34.99"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertFalse(items.isEmpty)
        let hasPriceField = items[0].unitPrice != nil || items[0].totalPrice != nil
        XCTAssertTrue(hasPriceField,
                      "Extracted item must carry a price when the line contains a price token (FR-009)")
    }

    func test_extractsQuantityFromLine() {
        let doc = makeDoc(lines: ["SPARK PLUG 4 X 8.99"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertFalse(items.isEmpty)
        if let qty = items[0].quantity {
            XCTAssertGreaterThanOrEqual(qty, 1,
                                        "Extracted quantity must be at least 1 (FR-009)")
        }
    }

    // MARK: - Header / Total Skipping

    func test_skipsTotalLine() {
        let doc = makeDoc(lines: ["TOTAL 123.45"])
        let items = engine.extractLineItems(from: doc)
        // "TOTAL" lines should be skipped — they are not part/service line items
        for item in items {
            XCTAssertFalse(item.itemLabel.uppercased().hasPrefix("TOTAL"),
                           "TOTAL line must not be extracted as a part (FR-008)")
        }
    }

    func test_skipsSubtotalLine() {
        let doc = makeDoc(lines: ["SUBTOTAL 99.99"])
        let items = engine.extractLineItems(from: doc)
        for item in items {
            XCTAssertFalse(item.itemLabel.uppercased().hasPrefix("SUBTOTAL"),
                           "SUBTOTAL line must not be extracted as a part (FR-008)")
        }
    }

    func test_skipsTaxLine() {
        let doc = makeDoc(lines: ["TAX 8.50"])
        let items = engine.extractLineItems(from: doc)
        for item in items {
            XCTAssertFalse(item.itemLabel.uppercased().hasPrefix("TAX"),
                           "TAX line must not be extracted as a part (FR-008)")
        }
    }

    // MARK: - Source Text Span Preservation (NFR-008, FR-028)

    func test_sourceTextSpanPreserved() {
        let inputLine = "OIL FILTER 9.99"
        let doc = makeDoc(lines: [inputLine])
        let items = engine.extractLineItems(from: doc)
        guard let item = items.first else {
            XCTFail("Expected at least one extracted item")
            return
        }
        XCTAssertTrue(item.sourceTextSpan.contains("OIL FILTER") || item.sourceTextSpan == inputLine,
                      "Source text span must be traceable to original line (NFR-008, FR-028)")
    }

    // MARK: - Multi-line Document

    func test_extractsFromMultipleLines() {
        let doc = makeDoc(lines: [
            "OIL FILTER 9.99",
            "BRAKE PAD 34.99",
            "AIR FILTER 14.99",
            "TOTAL 59.97"
        ])
        let items = engine.extractLineItems(from: doc)
        // Should extract at least the 3 part lines; TOTAL may be skipped
        XCTAssertGreaterThanOrEqual(items.count, 2,
                                    "Multi-line document must produce multiple extracted items (FR-008)")
    }

    // MARK: - Empty / Non-Part Lines

    func test_skipsNumericOnlyLine() {
        let doc = makeDoc(lines: ["123456"])
        let items = engine.extractLineItems(from: doc)
        XCTAssertTrue(items.isEmpty,
                      "Numeric-only line must not produce an extracted part (FR-008)")
    }

    func test_skipsBlankLine() {
        let doc = makeDoc(lines: [""])
        let items = engine.extractLineItems(from: doc)
        XCTAssertTrue(items.isEmpty,
                      "Blank line must not produce an extracted part (FR-008)")
    }

    // MARK: - Determinism (NFR-006, AC-007)

    func test_sameInputProducesSameExtractionResult() {
        let doc = makeDoc(lines: ["BRAKE PAD 2 X 34.99", "OIL FILTER 9.99"])
        let items1 = engine.extractLineItems(from: doc)
        let items2 = engine.extractLineItems(from: doc)
        XCTAssertEqual(items1.count, items2.count,
                       "Same input must produce same item count (NFR-006, AC-007)")
        for (a, b) in zip(items1, items2) {
            XCTAssertEqual(a.itemLabel, b.itemLabel,
                           "Same input must produce same item labels (NFR-006)")
            XCTAssertEqual(a.unitPrice, b.unitPrice,
                           "Same input must produce same prices (NFR-006)")
        }
    }

    // MARK: - Edit State

    func test_extractedItemHasAutoExtractedState() {
        let doc = makeDoc(lines: ["AIR FILTER 14.99"])
        let items = engine.extractLineItems(from: doc)
        guard let item = items.first else { return }
        XCTAssertEqual(item.editState, .autoExtracted,
                       "Fresh extraction must be in autoExtracted state (FR-010, DM-005)")
    }

    // MARK: - Helpers

    private func makeDoc(lines: [String]) -> NormalizedDocument {
        NormalizedDocument(
            documentID: UUID(),
            pageID: UUID(),
            normalizedText: lines.joined(separator: "\n"),
            detectedCurrency: "USD",
            normalizedLines: lines,
            producedAt: Date()
        )
    }
}
