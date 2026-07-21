// Domain Model: OCRResult — DM-003
// Traces To: FR-006, FR-025, FR-031, API-001, AI-SC-001, AI-SC-007

import Foundation

/// A single recognized text observation from Vision.
struct TextRegion: Codable, Identifiable {
    let id: UUID
    let text: String
    /// Normalized bounding box [0,1] relative to page size.
    let boundingBox: CGRectCodable
    /// Vision-produced confidence [0..1]. Used only as a deterministic review signal (AI-SC-007).
    let confidence: Float

    init(id: UUID = UUID(), text: String, boundingBox: CGRectCodable, confidence: Float) {
        self.id = id
        self.text = text
        self.boundingBox = boundingBox
        self.confidence = confidence
    }
}

/// Codable wrapper for CGRect since CGRect is not Codable by default.
struct CGRectCodable: Codable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

/// OCR output for one document page. Immutable after write (NFR-008).
struct OCRResult: Codable, Identifiable {
    let documentID: UUID
    let pageID: UUID
    let pageIndex: Int
    /// Full recognized text reconstructed from text regions in reading order.
    let rawTextBlocks: [String]
    let textRegions: [TextRegion]
    let processedAt: Date

    var id: UUID { pageID }

    /// Convenience: joined text in reading order.
    var fullText: String {
        rawTextBlocks.joined(separator: "\n")
    }
}
