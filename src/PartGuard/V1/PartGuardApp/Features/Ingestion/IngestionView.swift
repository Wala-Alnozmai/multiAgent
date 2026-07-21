// Feature: Ingestion Flow
// Traces To: FR-002, FR-003, FR-004, FR-005, UI-002, UI-003, INPUT-001, INPUT-002, INPUT-003, INPUT-004, UX-002, UX-008

import SwiftUI
import PhotosUI
import UIKit

// MARK: - Ingestion View

struct IngestionView: View {
    let workflow: WorkflowType

    @Environment(SessionCoordinator.self) private var coordinator
    @State private var showCameraSheet = false
    @State private var showPhotoPicker = false
    @State private var showFilePicker  = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var navigateToOCRReview = false

    var body: some View {
        Group {
            if coordinator.isBusy {
                LoadingView(message: "Processing…")
            } else if coordinator.activeSession?.pipelineStage == .ocrComplete
                        || coordinator.activeSession?.pipelineStage == .extracted {
                navigateOnward
            } else {
                ingestionContent
            }
        }
        .navigationTitle(workflowTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await coordinator.startSession(workflow: workflow) }
        .alert("Error", isPresented: .constant(coordinator.lastError != nil)) {
            Button("OK") { }
        } message: {
            Text(coordinator.lastError ?? "")
        }
    }

    // MARK: - Ingestion Content (UI-002)

    private var ingestionContent: some View {
        List {
            Section {
                workflowContextBanner
            }
            Section("Add Document") {
                Button {
                    showCameraSheet = true
                } label: {
                    Label("Take a Photo", systemImage: "camera")
                }
                .sheet(isPresented: $showCameraSheet) {
                    CameraSheet { image in
                        showCameraSheet = false
                        handleImage(image)
                    }
                }

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Import from Photos", systemImage: "photo.on.rectangle")
                }
                .onChange(of: selectedPhotoItem) { _, newItem in
                    Task { await handlePhotoPickerItem(newItem) }
                }

                Button {
                    showFilePicker = true
                } label: {
                    Label("Import from Files", systemImage: "folder")
                }
                .fileImporter(
                    isPresented: $showFilePicker,
                    allowedContentTypes: [.image, .pdf]
                ) { result in
                    Task { await handleFileImport(result) }
                }
            }
        }
        .navigationDestination(isPresented: $navigateToOCRReview) {
            OCRReviewView()
        }
    }

    private var navigateOnward: some View {
        // Automatic navigation once OCR completes
        Color.clear
            .navigationDestination(isPresented: .constant(true)) {
                OCRReviewView()
            }
    }

    // MARK: - Workflow Context Banner (UI-003)

    private var workflowContextBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: workflow == .receiptVerification ? "checkmark.seal" : "doc.questionmark")
                .foregroundStyle(workflow == .receiptVerification ? Color.blue : Color.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(workflowTitle).font(.headline)
                Text(workflowDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Handlers

    private func handleImage(_ image: UIImage) {
        Task {
            await coordinator.ingestImage(image, workflow: workflow)
            await coordinator.runOCR()
            await coordinator.runNormalizationAndExtraction()
        }
    }

    private func handlePhotoPickerItem(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            await coordinator.ingestImage(image, workflow: workflow)
            await coordinator.runOCR()
            await coordinator.runNormalizationAndExtraction()
        }
    }

    private func handleFileImport(_ result: Result<URL, Error>) async {
        switch result {
        case .success(let url):
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            if let data = try? Data(contentsOf: url),
               let image = UIImage(data: data) {
                await coordinator.ingestImage(image, workflow: workflow)
                await coordinator.runOCR()
                await coordinator.runNormalizationAndExtraction()
            }
        case .failure(let error):
            // Surface as coordinator error for consistent UI handling
            break
        }
    }

    // MARK: - Labels

    private var workflowTitle: String {
        workflow == .receiptVerification ? "Receipt Verification" : "Estimate Support"
    }

    private var workflowDescription: String {
        workflow == .receiptVerification
            ? "Capture or import a repair receipt to verify parts and prices."
            : "Capture or import a repair estimate to view diagnostic references."
    }
}

// MARK: - Camera Sheet (AVFoundation bridge)

private struct CameraSheet: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onCapture: (UIImage) -> Void
        init(onCapture: @escaping (UIImage) -> Void) { self.onCapture = onCapture }

        func imagePickerController(_ picker: UIImagePickerController,
                                    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)
            if let image = info[.originalImage] as? UIImage { onCapture(image) }
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
