// Infrastructure: DatasetManifest and LocalDatasetRegistry
// Traces To: FR-018, FR-019, FR-020, FR-021, FR-023, FR-031, FR-032, API-005, DHP-008, DHP-009, DHP-010, DHP-011, NFR-007, NFR-010

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "LocalDatasetRegistry")

// MARK: - Dataset Manifest

/// Version metadata bundled alongside each dataset (DHP-008..DHP-011, NFR-010).
struct DatasetManifest: Codable {
    let name: String
    let version: String
    let description: String
    let recordCount: Int
    let producedAt: String     // ISO-8601 date string
    let provenance: String     // e.g. "NHTSA public complaint records 2024-Q4"
}

// MARK: - Dataset Version Reference (for session traceability, NFR-010)

struct DatasetVersionReference: Codable {
    let name: String
    let version: String
}

// MARK: - Registry

/// Loads read-only bundled or locally installed datasets.
/// Serves versioned queries for diagnostics, matching, and pricing (FR-031, FR-032).
final class LocalDatasetRegistry {

    // MARK: - Dataset Handles

    private(set) var diagnosticCodes: [DiagnosticCodeRecord] = []
    private(set) var diagnosticReferenceRecords: [DiagnosticReferenceRecord] = []
    private(set) var symptomSignals: [SymptomSignalRecord] = []
    private(set) var partAliasTable: PartAliasTable?
    private(set) var marketPriceObservations: [MarketPriceObservationSet] = []
    private(set) var normalizationRuleSet: NormalizationRuleSet?
    private(set) var comparisonThresholds: ComparisonThresholds?

    private var manifests: [String: DatasetManifest] = [:]
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    // MARK: - Load All Datasets

    /// Call at app startup or before first query. Safe to call multiple times.
    func loadAll() throws {
        log.info("[LocalDatasetRegistry] ENTER loadAll")
        try loadDiagnosticCodes()
        try loadDiagnosticReferences()
        try loadSymptomSignals()
        try loadPartAliases()
        try loadMarketPrices()
        try loadNormalizationRules()
        try loadComparisonThresholds()
        log.info("[LocalDatasetRegistry] EXIT loadAll — diagnosticCodes=\(self.diagnosticCodes.count) diagnosticRefs=\(self.diagnosticReferenceRecords.count) symptoms=\(self.symptomSignals.count) marketPrices=\(self.marketPriceObservations.count)")
    }

    // MARK: - Version References (for session manifest, NFR-010)

    func currentVersionReferences() -> [String: String] {
        Dictionary(uniqueKeysWithValues: manifests.map { ($0.key, $0.value.version) })
    }

    // MARK: - Individual Dataset Loaders

    private func loadDiagnosticCodes() throws {
        let manifest = try loadManifest(named: "obd_codes")
        manifests["obd_codes"] = manifest
        diagnosticCodes = try loadRecords(named: "obd_codes", type: [DiagnosticCodeRecord].self)
        log.info("[LocalDatasetRegistry] obd_codes loaded — count=\(self.diagnosticCodes.count) version=\(manifest.version)")
    }

    private func loadDiagnosticReferences() throws {
        let manifest = try loadManifest(named: "diagnostic_reference")
        manifests["diagnostic_reference"] = manifest
        diagnosticReferenceRecords = try loadRecords(named: "diagnostic_reference", type: [DiagnosticReferenceRecord].self)
        log.info("[LocalDatasetRegistry] diagnostic_reference loaded — count=\(self.diagnosticReferenceRecords.count) version=\(manifest.version)")
    }

    private func loadSymptomSignals() throws {
        let manifest = try loadManifest(named: "symptoms")
        manifests["symptoms"] = manifest
        symptomSignals = try loadRecords(named: "symptoms", type: [SymptomSignalRecord].self)
        log.info("[LocalDatasetRegistry] symptoms loaded — count=\(self.symptomSignals.count) version=\(manifest.version)")
    }

    private func loadPartAliases() throws {
        guard let url = bundle.url(forResource: "PartAliases", withExtension: "json") else {
            log.warning("[LocalDatasetRegistry] PartAliases.json not found in bundle")
            return
        }
        let data = try Data(contentsOf: url)
        partAliasTable = try JSONDecoder().decode(PartAliasTable.self, from: data)
        log.info("[LocalDatasetRegistry] PartAliases loaded")
    }

    private func loadMarketPrices() throws {
        let manifest = try loadManifest(named: "market_prices")
        manifests["market_prices"] = manifest
        marketPriceObservations = try loadRecords(named: "market_prices", type: [MarketPriceObservationSet].self)
        log.info("[LocalDatasetRegistry] market_prices loaded — count=\(self.marketPriceObservations.count) version=\(manifest.version)")
    }

    private func loadNormalizationRules() throws {
        guard let url = bundle.url(forResource: "NormalizationRules", withExtension: "json") else {
            log.warning("[LocalDatasetRegistry] NormalizationRules.json not found in bundle")
            return
        }
        let data = try Data(contentsOf: url)
        normalizationRuleSet = try JSONDecoder().decode(NormalizationRuleSet.self, from: data)
        log.info("[LocalDatasetRegistry] NormalizationRules loaded")
    }

    private func loadComparisonThresholds() throws {
        guard let url = bundle.url(forResource: "ComparisonThresholds.placeholder", withExtension: "json") else {
            log.warning("[LocalDatasetRegistry] ComparisonThresholds.placeholder.json not found — using defaults (AQ-007)")
            comparisonThresholds = ComparisonThresholds(
                overpricedFractionThreshold: 0.20,
                underpricedFractionThreshold: 0.30
            )
            return
        }
        let data = try Data(contentsOf: url)
        comparisonThresholds = try JSONDecoder().decode(ComparisonThresholds.self, from: data)
        log.info("[LocalDatasetRegistry] ComparisonThresholds loaded")
    }

    // MARK: - Bundle Resource Helpers

    private func loadManifest(named name: String) throws -> DatasetManifest {
        guard let url = bundle.url(forResource: "manifest", withExtension: "json",
                                    subdirectory: "Datasets/\(name)") else {
            throw DatasetError.resourceNotFound("Datasets/\(name)/manifest.json")
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(DatasetManifest.self, from: data)
    }

    private func loadRecords<T: Decodable>(named name: String, type: T.Type) throws -> T {
        guard let url = bundle.url(forResource: "records", withExtension: "json",
                                    subdirectory: "Datasets/\(name)") else {
            throw DatasetError.resourceNotFound("Datasets/\(name)/records.json")
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(type, from: data)
    }
}

// MARK: - Errors

enum DatasetError: Error, LocalizedError {
    case resourceNotFound(String)
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .resourceNotFound(let path): return "Required dataset resource not found: \(path)"
        case .decodeFailed(let detail): return "Dataset decode failed: \(detail)"
        }
    }
}
