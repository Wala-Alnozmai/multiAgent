// Infrastructure: DocumentRenderGateway
// Traces To: FR-002, FR-003, FR-004, FR-025, API-002, API-003, API-004, DM-002, NFR-007, DD-010

import Foundation
import UIKit
import os.log

private let log = Logger(subsystem: "com.partguard", category: "DocumentRenderGateway")

// MARK: - Protocol for pluggable renderers (DD-010 seam)

/// Protocol enabling pluggable page renderers (image baseline required; PDF is a follow-up seam, AQ-002).
protocol DocumentPageRenderer: Sendable {
    var supportedExtensions: [String] { get }
    /// Render a local file URL into ordered page images.
    func renderPages(from fileURL: URL) async throws -> [UIImage]
}

// MARK: - Image Renderer (baseline — required)

struct ImagePageRenderer: DocumentPageRenderer {
    let supportedExtensions = ["jpg", "jpeg", "png", "heic", "heif", "tiff", "bmp", "gif"]

    func renderPages(from fileURL: URL) async throws -> [UIImage] {
        guard let image = UIImage(contentsOfFile: fileURL.path) else {
            throw DocumentRenderError.unsupportedFormat("Could not decode image at \(fileURL.lastPathComponent)")
        }
        return [image]
    }
}

// MARK: - PDF Renderer Seam (follow-up — AQ-002 unresolved)

/// Placeholder adapter. PDF rendering not implemented until AQ-002 is clarified.
struct PDFPageRenderer: DocumentPageRenderer {
    let supportedExtensions = ["pdf"]

    func renderPages(from fileURL: URL) async throws -> [UIImage] {
        // PLACEHOLDER: Full PDF rendering requires PDFKit integration.
        // Return stub empty array so the coordinator can surface an appropriate partial-result state.
        log.warning("[PDFPageRenderer] PDF rendering not yet implemented (AQ-002 unresolved)")
        throw DocumentRenderError.pdfNotYetSupported(fileURL.lastPathComponent)
    }
}

// MARK: - Errors

enum DocumentRenderError: Error, LocalizedError {
    case unsupportedFormat(String)
    case pdfNotYetSupported(String)
    case fileNotReadable(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let name): return "Unsupported document format: \(name)"
        case .pdfNotYetSupported(let name): return "PDF rendering is not yet supported for '\(name)'. Import as an image instead."
        case .fileNotReadable(let name): return "Could not read file: \(name)"
        }
    }
}

// MARK: - Gateway

/// Converts locally staged documents into OCR-processable page images.
struct DocumentRenderGateway {

    private let renderers: [DocumentPageRenderer]

    init(renderers: [DocumentPageRenderer] = [ImagePageRenderer(), PDFPageRenderer()]) {
        self.renderers = renderers
    }

    /// Render all pages of a SourceDocument. Returns ordered UIImage array.
    func renderPages(for document: SourceDocument, sessionRoot: URL) async throws -> [UIImage] {
        let fileURL = sessionRoot.appendingPathComponent(document.localSandboxPath)
        log.info("[DocumentRenderGateway] ENTER renderPages — documentID=\(document.documentID) path=\(document.localSandboxPath)")

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw DocumentRenderError.fileNotReadable(document.localSandboxPath)
        }

        let ext = fileURL.pathExtension.lowercased()
        guard let renderer = renderers.first(where: { $0.supportedExtensions.contains(ext) }) else {
            throw DocumentRenderError.unsupportedFormat("Extension '\(ext)' has no registered renderer.")
        }

        let pages = try await renderer.renderPages(from: fileURL)
        log.info("[DocumentRenderGateway] EXIT renderPages — pages=\(pages.count)")
        return pages
    }
}
