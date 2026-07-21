// Infrastructure: VisionOCRService
// Traces To: FR-006, FR-025, FR-031, API-001, AI-SC-001, AI-SC-007, AC-001

import Foundation
import Vision
import UIKit
import os.log

private let log = Logger(subsystem: "com.partguard", category: "VisionOCRService")

/// On-device OCR using Apple Vision only (AI-SC-001).
/// No external AI service, no cloud OCR (AC-001).
actor VisionOCRService {

    // MARK: - Public API

    enum OCRError: Error {
        case imageLoadFailed
        case visionRequestFailed(String)
        case noTextFound
    }

    /// Run OCR on a UIImage and produce an OCRResult. Async, actor-isolated.
    func recognizeText(in image: UIImage, documentID: UUID, pageIndex: Int = 0) async throws -> OCRResult {
        log.info("[VisionOCRService] ENTER recognizeText — documentID=\(documentID) pageIndex=\(pageIndex)")

        guard let cgImage = image.cgImage else {
            log.error("[VisionOCRService] image.cgImage is nil")
            throw OCRError.imageLoadFailed
        }

        let result = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<OCRResult, Error>) in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    log.error("[VisionOCRService] VNRecognizeTextRequest error — \(error.localizedDescription)")
                    continuation.resume(throwing: OCRError.visionRequestFailed(error.localizedDescription))
                    return
                }
                guard let observations = request.results as? [VNRecognizedTextObservation],
                      !observations.isEmpty else {
                    log.warning("[VisionOCRService] no text observations returned")
                    continuation.resume(throwing: OCRError.noTextFound)
                    return
                }

                let regions = observations.compactMap { obs -> TextRegion? in
                    guard let topCandidate = obs.topCandidates(1).first else { return nil }
                    let box = obs.boundingBox
                    return TextRegion(
                        text: topCandidate.string,
                        boundingBox: CGRectCodable(
                            x: box.minX, y: box.minY,
                            width: box.width, height: box.height
                        ),
                        // AI-SC-007: confidence stored as review signal only, not used for domain decisions
                        confidence: topCandidate.confidence
                    )
                }

                let textBlocks = regions.map(\.text)
                let ocrResult = OCRResult(
                    documentID: documentID,
                    pageID: UUID(),
                    pageIndex: pageIndex,
                    rawTextBlocks: textBlocks,
                    textRegions: regions,
                    processedAt: Date()
                )
                log.info("[VisionOCRService] EXIT recognizeText — pageID=\(ocrResult.pageID) blocks=\(textBlocks.count)")
                continuation.resume(returning: ocrResult)
            }

            // Accurate recognition for documents
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                log.error("[VisionOCRService] VNImageRequestHandler.perform failed — \(error.localizedDescription)")
                continuation.resume(throwing: OCRError.visionRequestFailed(error.localizedDescription))
            }
        }

        return result
    }
}
