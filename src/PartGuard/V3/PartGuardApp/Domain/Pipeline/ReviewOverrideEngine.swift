// Domain: ReviewOverrideEngine
// Traces To: FR-010, FR-011, FR-012, FR-028, DM-005, NFR-006, NFR-008, AI-SC-008

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "ReviewOverrideEngine")

/// Stores user-confirmed edits separately from raw OCR artifacts.
/// Original OCRResult is NEVER mutated. Edits are applied to copies only.
struct ReviewOverrideEngine {

    // MARK: - Public API

    /// Apply a user correction to a mutable copy of an ExtractedLineItem.
    /// Returns the modified copy and an audit-trail override record.
    func applyCorrection(
        to item: ExtractedLineItem,
        field: String,
        newValue: String
    ) -> (updated: ExtractedLineItem, override: UserOverride) {
        log.info("[ReviewOverrideEngine] ENTER applyCorrection — lineItemID=\(item.lineItemID) field=\(field)")

        var updated = item
        let originalValue: String

        switch field {
        case "itemLabel":
            originalValue = item.itemLabel
            updated.itemLabel = newValue
        case "candidatePartName":
            originalValue = item.candidatePartName ?? ""
            updated.candidatePartName = newValue.isEmpty ? nil : newValue
        case "quantity":
            originalValue = item.quantity.map { String($0) } ?? ""
            updated.quantity = NormalizationEngine.parseQuantity(newValue)
        case "unitPrice":
            originalValue = item.unitPrice.map { "\($0)" } ?? ""
            updated.unitPrice = NormalizationEngine.parsePrice(newValue)
        case "totalPrice":
            originalValue = item.totalPrice.map { "\($0)" } ?? ""
            updated.totalPrice = NormalizationEngine.parsePrice(newValue)
        default:
            originalValue = ""
            log.warning("[ReviewOverrideEngine] unknown field '\(field)' — override recorded but no item field changed")
        }

        updated.editState = .userCorrected

        let override = UserOverride(
            overrideID: UUID(),
            lineItemID: item.lineItemID,
            fieldName: field,
            originalValue: originalValue,
            correctedValue: newValue,
            overriddenAt: Date()
        )

        log.info("[ReviewOverrideEngine] EXIT applyCorrection — field=\(field) original='\(originalValue)' corrected='\(newValue)'")
        return (updated, override)
    }

    /// Confirm items with no changes (editState → userConfirmed if still autoExtracted).
    func confirmItem(_ item: ExtractedLineItem) -> ExtractedLineItem {
        var updated = item
        if updated.editState == .autoExtracted {
            updated.editState = .userConfirmed
        }
        return updated
    }
}
