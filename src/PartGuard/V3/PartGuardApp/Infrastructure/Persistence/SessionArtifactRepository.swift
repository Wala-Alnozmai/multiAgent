// Infrastructure: SessionArtifactRepository
// Traces To: FR-012, FR-025, FR-028, FR-031, DHP-001 through DHP-007, DM-001, NFR-008, NFR-009, NFR-010

import Foundation
import UIKit
import os.log

private let log = Logger(subsystem: "com.partguard", category: "SessionArtifactRepository")

/// Persists per-session artifacts in separate traceable files within the app sandbox.
/// Each artifact type has its own file — source artifacts are immutable after write (DD-003).
actor SessionArtifactRepository {

    private let fileManager = FileManager.default
    private let sessionsRoot: URL

    init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        sessionsRoot = appSupport.appendingPathComponent("Sessions", isDirectory: true)
        try? fileManager.createDirectory(at: sessionsRoot, withIntermediateDirectories: true)
    }

    // MARK: - Session Folder

    func sessionRoot(for sessionID: UUID) -> URL {
        sessionsRoot.appendingPathComponent(sessionID.uuidString, isDirectory: true)
    }

    func createSessionFolder(for sessionID: UUID) throws {
        let root = sessionRoot(for: sessionID)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: root.appendingPathComponent("source"), withIntermediateDirectories: true)
        log.info("[SessionArtifactRepository] session folder created — \(sessionID)")
    }

    // MARK: - Source Document (DHP-001, DHP-002, DHP-003)

    /// Stage a UIImage as the session's source document.
    func stageSourceImage(_ image: UIImage, for sessionID: UUID, filename: String = "original.jpg") throws -> String {
        let root = sessionRoot(for: sessionID)
        let relativePath = "source/\(filename)"
        let destURL = root.appendingPathComponent(relativePath)
        guard let jpegData = image.jpegData(compressionQuality: 0.92) else {
            throw PersistenceError.serializationFailed("Could not encode image to JPEG")
        }
        try jpegData.write(to: destURL, options: .atomic)
        log.info("[SessionArtifactRepository] source image staged — \(relativePath)")
        return relativePath
    }

    /// Stage a file-picker URL as the session's source document.
    func stageSourceFile(from url: URL, for sessionID: UUID) throws -> String {
        let root = sessionRoot(for: sessionID)
        let filename = url.lastPathComponent
        let relativePath = "source/\(filename)"
        let destURL = root.appendingPathComponent(relativePath)
        try fileManager.copyItem(at: url, to: destURL)
        log.info("[SessionArtifactRepository] source file staged — \(relativePath)")
        return relativePath
    }

    // MARK: - Session Manifest (DM-001)

    func saveManifest(_ session: VerificationSession) throws {
        let url = sessionRoot(for: session.sessionID).appendingPathComponent("manifest.json")
        let data = try JSONEncoder.iso8601.encode(session)
        try data.write(to: url, options: .atomic)
        log.info("[SessionArtifactRepository] manifest saved — sessionID=\(session.sessionID) stage=\(session.pipelineStage.rawValue)")
    }

    func loadManifest(sessionID: UUID) throws -> VerificationSession {
        let url = sessionRoot(for: sessionID).appendingPathComponent("manifest.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso8601.decode(VerificationSession.self, from: data)
    }

    // MARK: - OCR Artifacts (DHP-004)

    func saveOCRResults(_ results: [OCRResult], for sessionID: UUID) throws {
        let url = sessionRoot(for: sessionID).appendingPathComponent("ocr_result.json")
        let data = try JSONEncoder.iso8601.encode(results)
        try data.write(to: url, options: .atomic)
        log.info("[SessionArtifactRepository] OCR results saved — count=\(results.count)")
    }

    func loadOCRResults(for sessionID: UUID) throws -> [OCRResult] {
        let url = sessionRoot(for: sessionID).appendingPathComponent("ocr_result.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso8601.decode([OCRResult].self, from: data)
    }

    // MARK: - Normalized Document (DHP-005)

    func saveNormalizedDocuments(_ docs: [NormalizedDocument], for sessionID: UUID) throws {
        let url = sessionRoot(for: sessionID).appendingPathComponent("normalized_document.json")
        let data = try JSONEncoder.iso8601.encode(docs)
        try data.write(to: url, options: .atomic)
        log.info("[SessionArtifactRepository] normalized documents saved — count=\(docs.count)")
    }

    func loadNormalizedDocuments(for sessionID: UUID) throws -> [NormalizedDocument] {
        let url = sessionRoot(for: sessionID).appendingPathComponent("normalized_document.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso8601.decode([NormalizedDocument].self, from: data)
    }

    // MARK: - Extracted Line Items (DHP-005)

    func saveExtractedLineItems(_ items: [ExtractedLineItem], for sessionID: UUID) throws {
        let url = sessionRoot(for: sessionID).appendingPathComponent("extracted_line_items.json")
        let data = try JSONEncoder.iso8601.encode(items)
        try data.write(to: url, options: .atomic)
        log.info("[SessionArtifactRepository] extracted line items saved — count=\(items.count)")
    }

    func loadExtractedLineItems(for sessionID: UUID) throws -> [ExtractedLineItem] {
        let url = sessionRoot(for: sessionID).appendingPathComponent("extracted_line_items.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso8601.decode([ExtractedLineItem].self, from: data)
    }

    // MARK: - User Overrides (DHP-006)

    func saveUserOverrides(_ overrides: [UserOverride], for sessionID: UUID) throws {
        let url = sessionRoot(for: sessionID).appendingPathComponent("user_overrides.json")
        let data = try JSONEncoder.iso8601.encode(overrides)
        try data.write(to: url, options: .atomic)
        log.info("[SessionArtifactRepository] user overrides saved — count=\(overrides.count)")
    }

    func loadUserOverrides(for sessionID: UUID) throws -> [UserOverride] {
        let url = sessionRoot(for: sessionID).appendingPathComponent("user_overrides.json")
        guard fileManager.fileExists(atPath: url.path) else { return [] }
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso8601.decode([UserOverride].self, from: data)
    }

    // MARK: - Verification Results (DHP-007)

    func saveVerificationResults(
        _ results: [VerificationResult],
        summary: ReceiptVerificationSummary,
        for sessionID: UUID
    ) throws {
        let root = sessionRoot(for: sessionID)
        let resultsData  = try JSONEncoder.iso8601.encode(results)
        let summaryData  = try JSONEncoder.iso8601.encode(summary)
        try resultsData.write(to: root.appendingPathComponent("verification_results.json"), options: .atomic)
        try summaryData.write(to: root.appendingPathComponent("verification_summary.json"), options: .atomic)
        log.info("[SessionArtifactRepository] verification results saved — count=\(results.count)")
    }

    func loadVerificationResults(for sessionID: UUID) throws -> ([VerificationResult], ReceiptVerificationSummary) {
        let root = sessionRoot(for: sessionID)
        let results  = try JSONDecoder.iso8601.decode([VerificationResult].self, from: Data(contentsOf: root.appendingPathComponent("verification_results.json")))
        let summary  = try JSONDecoder.iso8601.decode(ReceiptVerificationSummary.self, from: Data(contentsOf: root.appendingPathComponent("verification_summary.json")))
        return (results, summary)
    }

    // MARK: - Estimate Support Results (DHP-007)

    func saveEstimateSupportResults(
        _ results: [EstimateSupportResult],
        summary: EstimateSupportSummary,
        for sessionID: UUID
    ) throws {
        let root = sessionRoot(for: sessionID)
        let resultsData = try JSONEncoder.iso8601.encode(results)
        let summaryData = try JSONEncoder.iso8601.encode(summary)
        try resultsData.write(to: root.appendingPathComponent("estimate_support_results.json"), options: .atomic)
        try summaryData.write(to: root.appendingPathComponent("estimate_support_summary.json"), options: .atomic)
        log.info("[SessionArtifactRepository] estimate support results saved — count=\(results.count)")
    }

    func loadEstimateSupportResults(for sessionID: UUID) throws -> ([EstimateSupportResult], EstimateSupportSummary) {
        let root = sessionRoot(for: sessionID)
        let results = try JSONDecoder.iso8601.decode([EstimateSupportResult].self, from: Data(contentsOf: root.appendingPathComponent("estimate_support_results.json")))
        let summary = try JSONDecoder.iso8601.decode(EstimateSupportSummary.self, from: Data(contentsOf: root.appendingPathComponent("estimate_support_summary.json")))
        return (results, summary)
    }

    // MARK: - Session Listing

    func allSessionIDs() throws -> [UUID] {
        let contents = try fileManager.contentsOfDirectory(
            at: sessionsRoot,
            includingPropertiesForKeys: nil
        )
        return contents.compactMap { UUID(uuidString: $0.lastPathComponent) }
    }
}

// MARK: - Errors

enum PersistenceError: Error {
    case serializationFailed(String)
    case fileNotFound(String)
}

// MARK: - JSONEncoder/Decoder helpers

private extension JSONEncoder {
    static let iso8601: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return enc
    }()
}

private extension JSONDecoder {
    static let iso8601: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }()
}
