import Foundation

struct SampleScanLabel: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let seededText: String
}

enum SampleScanCatalog {
    static let samples: [SampleScanLabel] = [
        SampleScanLabel(
            title: "VitalRay D3 Label",
            seededText: "VitalRay Vitamin D3\nSupplement Facts\nServing Size 1 Softgel\nVitamin D3 125 mcg\nVitamin K2 120 mcg\nOther ingredients: olive oil, gelatin"
        ),
        SampleScanLabel(
            title: "Mineral Balance Label",
            seededText: "Mineral Balance\nSupplement Facts\nServing Size 2 Capsules\nMagnesium 200 mg\nZinc 15 mg\nCopper 1 mg\nChelated mineral capsule"
        )
    ]

    static func makePayload(for sample: SampleScanLabel) -> CapturedLabelPayload {
        CapturedLabelPayload(
            id: UUID(),
            imageData: nil,
            capturedAt: Date(),
            assetDebugName: sample.title,
            seededText: sample.seededText
        )
    }
}
