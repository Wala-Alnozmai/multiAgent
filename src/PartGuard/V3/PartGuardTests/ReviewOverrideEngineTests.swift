// Tests: ReviewOverrideEngineTests
// Validates user review, field correction, and OCR traceability separation.
// Covers: FR-010, FR-011, FR-012, FR-028, DM-005, DHP-006, NFR-006

import XCTest
@testable import PartGuard

final class ReviewOverrideEngineTests: XCTestCase {

    private let engine = ReviewOverrideEngine()

    // MARK: - Confirm Without Edit (FR-010)

    func test_fr010_confirmAutoExtractedItem_setsUserConfirmedState() {
        let item = makeItem(label: "OIL FILTER", unitPrice: Decimal(9.99))
        XCTAssertEqual(item.editState, .autoExtracted, "Pre-condition: fresh item must be autoExtracted")
        let confirmed = engine.confirmItem(item)
        XCTAssertEqual(confirmed.editState, .userConfirmed,
                       "confirmItem must transition autoExtracted → userConfirmed (FR-010)")
    }

    func test_fr010_confirmAlreadyCorrectedItem_preservesCorrectedState() {
        let item = makeItem(label: "OIL FILTER", unitPrice: Decimal(9.99))
        let (corrected, _) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "ENGINE OIL FILTER")
        let result = engine.confirmItem(corrected)
        XCTAssertEqual(result.editState, .userCorrected,
                       "confirmItem on a userCorrected item must not downgrade editState (FR-010)")
    }

    // MARK: - Correction Produces userCorrected State (FR-011)

    func test_fr011_applyLabelCorrection_setsUserCorrectedState() {
        let item = makeItem(label: "OIL FLT", unitPrice: Decimal(9.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "OIL FILTER")
        XCTAssertEqual(updated.editState, .userCorrected,
                       "applyCorrection must set editState to userCorrected (FR-011)")
    }

    func test_fr011_labelCorrectionUpdatesLabel() {
        let item = makeItem(label: "OIL FLT", unitPrice: Decimal(9.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "OIL FILTER")
        XCTAssertEqual(updated.itemLabel, "OIL FILTER",
                       "Label correction must update the itemLabel field (FR-011)")
    }

    func test_fr011_unitPriceCorrectionUpdatesPriceField() {
        let item = makeItem(label: "BRAKE PAD", unitPrice: Decimal(34.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "unitPrice", newValue: "29.99")
        XCTAssertNotNil(updated.unitPrice,
                        "unitPrice correction must set a non-nil value (FR-011)")
        let raw = (updated.unitPrice! as NSDecimalNumber).doubleValue
        XCTAssertEqual(raw, 29.99, accuracy: 0.005,
                       "unitPrice correction must parse to 29.99 (FR-011)")
    }

    func test_fr011_quantityCorrectionUpdatesQuantityField() {
        let item = makeItem(label: "SPARK PLUG", unitPrice: Decimal(8.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "quantity", newValue: "4")
        XCTAssertNotNil(updated.quantity,
                        "quantity correction must set a non-nil value (FR-011)")
        XCTAssertEqual(updated.quantity, 4.0,
                       "quantity correction must parse '4' to 4.0 (FR-011)")
    }

    func test_fr011_candidatePartNameCorrectionUpdatesField() {
        let item = makeItem(label: "OIL FLT", unitPrice: Decimal(9.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "candidatePartName", newValue: "OIL FILTER")
        XCTAssertEqual(updated.candidatePartName, "OIL FILTER",
                       "candidatePartName correction must update the field (FR-011)")
    }

    func test_fr011_clearCandidatePartName_setsNil() {
        let item = makeItem(label: "OIL FILTER", unitPrice: Decimal(9.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "candidatePartName", newValue: "")
        XCTAssertNil(updated.candidatePartName,
                     "Empty string for candidatePartName correction must set nil (FR-011)")
    }

    // MARK: - Original OCR Is Not Mutated (FR-012)

    func test_fr012_sourceTextSpanIsNeverMutated() {
        let item = makeItem(label: "OIL FLT", unitPrice: Decimal(9.99))
        let (updated, _) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "OIL FILTER")
        XCTAssertEqual(updated.sourceTextSpan, item.sourceTextSpan,
                       "sourceTextSpan must never be mutated by a correction (FR-012)")
    }

    func test_fr012_overrideRecordsOriginalValue() {
        let originalLabel = "OIL FLT"
        let item = makeItem(label: originalLabel, unitPrice: Decimal(9.99))
        let (_, override) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "OIL FILTER")
        XCTAssertEqual(override.originalValue, originalLabel,
                       "Override record must capture the pre-correction value (FR-012)")
    }

    func test_fr012_overrideRecordsCorrectedValue() {
        let item = makeItem(label: "BRK PAD", unitPrice: Decimal(34.99))
        let (_, override) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "BRAKE PAD")
        XCTAssertEqual(override.correctedValue, "BRAKE PAD",
                       "Override record must capture the corrected value (FR-012, DHP-006)")
    }

    func test_fr012_overrideRecordsFieldName() {
        let item = makeItem(label: "AIR FILTER", unitPrice: Decimal(14.99))
        let (_, override) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "ENGINE AIR FILTER")
        XCTAssertEqual(override.fieldName, "itemLabel",
                       "Override must record the name of the corrected field (FR-012)")
    }

    func test_fr012_overrideLineItemIDMatchesItem() {
        let item = makeItem(label: "ALTERNATOR", unitPrice: Decimal(199.99))
        let (_, override) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "ALTERNATOR ASSY")
        XCTAssertEqual(override.lineItemID, item.lineItemID,
                       "Override lineItemID must match the original item's lineItemID (FR-012, traceability)")
    }

    // MARK: - Traceability (FR-028)

    func test_fr028_overrideIDIsUniquePerCorrection() {
        let item = makeItem(label: "BRAKE PAD", unitPrice: Decimal(34.99))
        let (_, o1) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "A")
        let (_, o2) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "B")
        XCTAssertNotEqual(o1.overrideID, o2.overrideID,
                          "Each override must have a unique overrideID (FR-028)")
    }

    func test_fr028_unknownField_doesNotCrashAndPreservesOtherFields() {
        let item = makeItem(label: "BRAKE PAD", unitPrice: Decimal(34.99))
        let (updated, override) = engine.applyCorrection(to: item, field: "unknownField", newValue: "x")
        XCTAssertEqual(override.fieldName, "unknownField",
                       "Unknown field override must still record fieldName (FR-028)")
        XCTAssertEqual(updated.itemLabel, item.itemLabel,
                       "Unknown field correction must not mutate known fields")
    }

    // MARK: - Determinism (NFR-006)

    func test_nfr006_sameInputProducesSameOverrideFieldValues() {
        let item = makeItem(label: "AIR FILTER", unitPrice: Decimal(14.99))
        let (u1, ov1) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "ENGINE AIR FILTER")
        let (u2, ov2) = engine.applyCorrection(to: item, field: "itemLabel", newValue: "ENGINE AIR FILTER")
        XCTAssertEqual(u1.itemLabel, u2.itemLabel,
                       "Same correction must produce same updated label (NFR-006)")
        XCTAssertEqual(ov1.originalValue, ov2.originalValue,
                       "Same correction must produce same originalValue in override (NFR-006)")
        XCTAssertEqual(ov1.correctedValue, ov2.correctedValue,
                       "Same correction must produce same correctedValue in override (NFR-006)")
    }

    // MARK: - Helpers

    private func makeItem(label: String, unitPrice: Decimal) -> ExtractedLineItem {
        ExtractedLineItem(
            lineItemID: UUID(),
            pageID: UUID(),
            sourceTextSpan: label,
            itemLabel: label,
            candidatePartName: label,
            quantity: nil,
            unitPrice: unitPrice,
            totalPrice: nil,
            editState: .autoExtracted
        )
    }
}
