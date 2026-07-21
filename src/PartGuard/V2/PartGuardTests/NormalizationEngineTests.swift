// Tests: NormalizationEngineTests
// Validates deterministic normalization logic (FR-007, NFR-006, AC-007)
// No LLM or probabilistic logic tested here (AI-SC-002, AI-SC-003)

import XCTest
@testable import PartGuard

final class NormalizationEngineTests: XCTestCase {

    // Shared rule set for all tests — same input → same output (NFR-006)
    private let sampleRuleSet = NormalizationRuleSet(
        abbreviationExpansions: [
            "OIL FLT": "OIL FILTER",
            "BRK PAD": "BRAKE PAD",
            "A/F":     "AIR FILTER",
            "ALT":     "ALTERNATOR",
            "O2 SENS": "OXYGEN SENSOR"
        ],
        currencySymbolMap: ["$": "USD"],
        stripCharacters: "*|#"
    )

    private var engine: NormalizationEngine!

    override func setUp() {
        super.setUp()
        engine = NormalizationEngine(ruleSet: sampleRuleSet)
    }

    // MARK: - Casing

    func test_normalizesTextToUppercase() {
        let ocr = makeOCR(text: "Oil Filter\n12.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertTrue(doc.normalizedText.uppercased() == doc.normalizedText,
                      "Normalized text must be fully uppercased (FR-007)")
    }

    // MARK: - Abbreviation Expansion

    func test_expandsOilFilterAbbreviation() {
        let ocr = makeOCR(text: "OIL FLT  9.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertTrue(doc.normalizedText.contains("OIL FILTER"),
                      "OIL FLT must be expanded to OIL FILTER (FR-007)")
    }

    func test_expandsBrakePadAbbreviation() {
        let ocr = makeOCR(text: "BRK PAD front 34.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertTrue(doc.normalizedText.contains("BRAKE PAD"),
                      "BRK PAD must be expanded to BRAKE PAD (FR-007)")
    }

    func test_expandsO2SensorAbbreviation() {
        let ocr = makeOCR(text: "O2 SENS upstream 39.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertTrue(doc.normalizedText.contains("OXYGEN SENSOR"),
                      "O2 SENS must be expanded to OXYGEN SENSOR (FR-007)")
    }

    // MARK: - Whitespace Normalization

    func test_collapsesExcessiveWhitespace() {
        let ocr = makeOCR(text: "OIL   FILTER   \t  12.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertFalse(doc.normalizedText.contains("  "),
                       "Multiple consecutive spaces must be collapsed (FR-007)")
    }

    // MARK: - Strip Characters

    func test_stripsConfiguredSpecialChars() {
        let ocr = makeOCR(text: "OIL FILTER * 12.99 # EXTRA")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertFalse(doc.normalizedText.contains("*"),
                       "Strip character '*' must be removed (FR-007)")
        XCTAssertFalse(doc.normalizedText.contains("#"),
                       "Strip character '#' must be removed (FR-007)")
    }

    // MARK: - Determinism (NFR-006, AC-007)

    func test_sameInputProducesSameOutput_determinism() {
        let ocr = makeOCR(text: "BRK PAD  *34.99  front axle")
        let doc1 = engine.normalize(ocrResult: ocr)
        let doc2 = engine.normalize(ocrResult: ocr)
        XCTAssertEqual(doc1.normalizedText, doc2.normalizedText,
                       "Same input must always produce same normalized text (NFR-006, AC-007)")
        XCTAssertEqual(doc1.normalizedLines, doc2.normalizedLines,
                       "Same input must produce same normalized lines (NFR-006)")
    }

    // MARK: - Line Splitting

    func test_splitsSingleLineDocument() {
        let ocr = makeOCR(text: "OIL FILTER 9.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertFalse(doc.normalizedLines.isEmpty,
                       "Single-line document must produce at least one normalized line")
    }

    func test_splitsMultilineDocument() {
        let ocr = makeOCR(text: "OIL FILTER 9.99\nBRK PAD 34.99\nSPARK PLUG 8.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertGreaterThanOrEqual(doc.normalizedLines.count, 3,
                                    "Three-line input must yield at least 3 normalized lines")
    }

    // MARK: - Currency Detection

    func test_detectsDollarSignCurrency() {
        let ocr = makeOCR(text: "OIL FILTER $9.99")
        let doc = engine.normalize(ocrResult: ocr)
        XCTAssertEqual(doc.detectedCurrency, "USD",
                       "Dollar sign must map to USD currency code (FR-007)")
    }

    // MARK: - Helpers

    private func makeOCR(text: String) -> OCRResult {
        let docID  = UUID()
        let pageID = UUID()
        let regions = [TextRegion(
            text: text,
            boundingBox: CGRectCodable(x: 0, y: 0, width: 1, height: 1),
            confidence: 1.0
        )]
        return OCRResult(
            documentID: docID,
            pageID: pageID,
            pageIndex: 0,
            rawTextBlocks: [text],
            textRegions: regions,
            processedAt: Date()
        )
    }
}
