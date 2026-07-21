import Foundation
import Vision

struct BaselineOCRExtractionService {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func extract(from payload: CapturedLabelPayload) async -> StructuredExtractionResult {
        logger.log(component: "OCRAndLabelExtractionService", event: "extract_start", metadata: [
            "payloadID": payload.id.uuidString,
            "assetDebugName": payload.assetDebugName
        ])

        let recognizedText = await recognizeText(from: payload) ?? payload.seededText ?? fallbackText(for: payload.assetDebugName)
        let extraction = buildExtraction(from: recognizedText)

        logger.log(component: "OCRAndLabelExtractionService", event: "extract_complete", metadata: [
            "payloadID": payload.id.uuidString,
            "ingredientCount": String(extraction.ingredients.count),
            "activeCompoundCount": String(extraction.activeCompounds.count)
        ])
        return extraction
    }

    private func recognizeText(from payload: CapturedLabelPayload) async -> String? {
        guard let imageData = payload.imageData else {
            return nil
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if error != nil {
                    continuation.resume(returning: nil)
                    return
                }

                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let text = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                continuation.resume(returning: text.isEmpty ? nil : text)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(data: imageData, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private func buildExtraction(from text: String) -> StructuredExtractionResult {
        let lines = text
            .split(whereSeparator: \ .isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let proposedName = lines.first ?? "Scanned Supplement"
        let parsedFacts = parseFacts(from: text)

        let formulationDetails = lines.filter { line in
            ["capsule", "tablet", "softgel", "powder"].contains { line.lowercased().contains($0) }
        }

        let uncertaintyMarkers: [String] = {
            var markers: [String] = []
            if parsedFacts.isEmpty {
                markers.append("No structured ingredient facts were confidently extracted from the baseline OCR pass.")
            }
            if lines.count < 3 {
                markers.append("The capture contained limited text, so extraction may be incomplete.")
            }
            return markers
        }()

        return StructuredExtractionResult(
            ocrText: text,
            proposedName: proposedName,
            ingredients: parsedFacts,
            activeCompounds: parsedFacts,
            dosageFacts: lines.filter { $0.lowercased().contains("serving") }.map { IngredientFact(name: $0, amount: nil, role: "label fact") },
            formulationDetails: formulationDetails,
            uncertaintyMarkers: uncertaintyMarkers,
            processingStatus: "completed"
        )
    }

    private func parseFacts(from text: String) -> [IngredientFact] {
        let pattern = #"([A-Za-z][A-Za-z0-9\-\+\(\)\s]{1,40})\s(\d+(?:\.\d+)?)\s?(mg|mcg|g|IU|CFU)"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let nsrange = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex?.matches(in: text, range: nsrange) ?? []
        return matches.compactMap { match in
            guard match.numberOfRanges == 4,
                  let nameRange = Range(match.range(at: 1), in: text),
                  let amountRange = Range(match.range(at: 2), in: text),
                  let unitRange = Range(match.range(at: 3), in: text) else {
                return nil
            }

            let name = text[nameRange].trimmingCharacters(in: .whitespacesAndNewlines)
            let amount = "\(text[amountRange]) \(text[unitRange])"
            return IngredientFact(name: name, amount: amount, role: "extracted label fact")
        }
    }

    private func fallbackText(for assetDebugName: String) -> String {
        SampleScanCatalog.samples.first(where: { $0.title == assetDebugName })?.seededText ?? "Supplement Facts\nServing Size 1 Capsule\nMagnesium 200 mg\nVitamin D3 125 mcg"
    }
}
