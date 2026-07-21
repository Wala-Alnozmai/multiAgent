import SwiftUI
import UIKit

struct CameraCaptureView: View {
    let onPayloadCaptured: (CapturedLabelPayload) -> Void

    @State private var pickerSource: PickerSource?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Scan Capture")
                    .font(.largeTitle.bold())

                Text("Use the device camera, import a label photo, or run the seeded sample flow. The baseline keeps OCR local and only extracts label facts.")
                    .foregroundStyle(.secondary)

                Button("Capture With Camera") {
                    pickerSource = .camera
                }
                .buttonStyle(.borderedProminent)
                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))

                Button("Import Label Photo") {
                    pickerSource = .photoLibrary
                }
                .buttonStyle(.bordered)

                Divider()

                Text("Seeded Sample Labels")
                    .font(.headline)

                ForEach(SampleScanCatalog.samples) { sample in
                    Button(sample.title) {
                        onPayloadCaptured(SampleScanCatalog.makePayload(for: sample))
                    }
                    .buttonStyle(.bordered)
                }

                if !UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Text("Camera capture is unavailable in the current runtime, so the flow falls back to photo import or seeded samples.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .sheet(item: $pickerSource) { pickerSource in
            ImagePicker(sourceType: pickerSource.sourceType) { image in
                let payload = CapturedLabelPayload(
                    id: UUID(),
                    imageData: image.jpegData(compressionQuality: 0.85),
                    capturedAt: Date(),
                    assetDebugName: pickerSource.title,
                    seededText: nil
                )
                onPayloadCaptured(payload)
            }
        }
    }
}

private enum PickerSource: String, Identifiable {
    case camera
    case photoLibrary

    var id: String { rawValue }

    var sourceType: UIImagePickerController.SourceType {
        switch self {
        case .camera:
            return .camera
        case .photoLibrary:
            return .photoLibrary
        }
    }

    var title: String {
        switch self {
        case .camera:
            return "camera-capture"
        case .photoLibrary:
            return "photo-library-import"
        }
    }
}
