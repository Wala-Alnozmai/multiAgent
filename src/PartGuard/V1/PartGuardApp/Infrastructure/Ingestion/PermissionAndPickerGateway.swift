// Infrastructure: PermissionAndPickerGateway
// Traces To: FR-002, FR-003, FR-004, API-002, API-003, API-004, INPUT-001, INPUT-002, INPUT-003, DHP-012, UX-008

import Foundation
import UIKit
import PhotosUI
import os.log

private let log = Logger(subsystem: "com.partguard", category: "PermissionAndPickerGateway")

/// Permission and picker outcomes. Assets are always locally staged before being returned.
enum IngestionOutcome {
    case image(UIImage, originalFilename: String?)
    case fileURL(URL, originalFilename: String)
    case cancelled
    case denied(String)
    case error(Error)
}

/// Wraps iOS camera, photo-library, and Files-picker access.
/// Permissions are requested only on explicit user action (UX-008, DHP-012).
@MainActor
final class PermissionAndPickerGateway: NSObject {

    private var captureCompletion: ((IngestionOutcome) -> Void)?
    private var documentPickerCompletion: ((IngestionOutcome) -> Void)?

    // MARK: - Camera Capture (FR-002, API-002, INPUT-001)

    func captureFromCamera(presentingViewController: UIViewController) async -> IngestionOutcome {
        await withCheckedContinuation { continuation in
            log.info("[PermissionAndPickerGateway] captureFromCamera requested")
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                continuation.resume(returning: .denied("Camera is not available on this device."))
                return
            }
            captureCompletion = { continuation.resume(returning: $0) }
            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.delegate = self
            presentingViewController.present(picker, animated: true)
        }
    }

    // MARK: - Photo Library (FR-003, API-003, INPUT-002)

    func importFromPhotoLibrary() async -> IngestionOutcome {
        await withCheckedContinuation { continuation in
            log.info("[PermissionAndPickerGateway] importFromPhotoLibrary requested")
            // PhotosUI PHPickerViewController does not require explicit permission on iOS 14+
            // The OS handles privacy through the picker UI itself.
            // The completion is handled via PHPickerViewControllerDelegate implemented separately.
            // For the prototype, return a placeholder that is wired up via a SwiftUI sheet.
            continuation.resume(returning: .cancelled)
        }
    }

    // MARK: - Files Picker (FR-004, API-004, INPUT-003)

    func importFromFiles(presentingViewController: UIViewController) async -> IngestionOutcome {
        await withCheckedContinuation { continuation in
            log.info("[PermissionAndPickerGateway] importFromFiles requested")
            documentPickerCompletion = { continuation.resume(returning: $0) }
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.image, .pdf], asCopy: true)
            picker.delegate = self
            presentingViewController.present(picker, animated: true)
        }
    }
}

// MARK: - UIImagePickerControllerDelegate

extension PermissionAndPickerGateway: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController,
                                didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        if let image = info[.originalImage] as? UIImage {
            log.info("[PermissionAndPickerGateway] camera capture succeeded")
            captureCompletion?(.image(image, originalFilename: nil))
        } else {
            captureCompletion?(.error(IngestionError.imageDecodeFailed))
        }
        captureCompletion = nil
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
        log.info("[PermissionAndPickerGateway] camera capture cancelled")
        captureCompletion?(.cancelled)
        captureCompletion = nil
    }
}

// MARK: - UIDocumentPickerDelegate

extension PermissionAndPickerGateway: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else {
            documentPickerCompletion?(.cancelled)
            return
        }
        log.info("[PermissionAndPickerGateway] file picked — \(url.lastPathComponent)")
        documentPickerCompletion?(.fileURL(url, originalFilename: url.lastPathComponent))
        documentPickerCompletion = nil
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        log.info("[PermissionAndPickerGateway] file picker cancelled")
        documentPickerCompletion?(.cancelled)
        documentPickerCompletion = nil
    }
}

// MARK: - Errors

enum IngestionError: Error {
    case imageDecodeFailed
    case permissionDenied
}
