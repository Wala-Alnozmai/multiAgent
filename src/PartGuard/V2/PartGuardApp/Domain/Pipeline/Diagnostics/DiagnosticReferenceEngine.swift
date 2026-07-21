// Pipeline: DiagnosticReferenceEngine
// Traces To: FR-018, FR-019, FR-020, FR-021, FR-022, FR-023, FR-030, FR-031, FR-032
// AI-SC-002, AI-SC-003, NFR-003, NFR-007

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "DiagnosticReferenceEngine")

/// Deterministic reference engine for OBD codes, diagnostic reference records, and symptom signals.
struct DiagnosticReferenceEngine {

    private let codesByCode: [String: DiagnosticCodeRecord]          // normalized code → record
    private let referencesByCode: [String: DiagnosticReferenceRecord] // normalized code → supplemental record
    private let symptomsByID: [String: SymptomSignalRecord]          // symptomID → record
    private let symptomsByLabel: [String: SymptomSignalRecord]       // uppercased label → record

    /// Initializer accepting three distinct dataset inputs (architecture-update.md).
    /// `diagnosticReferenceRecords` defaults to empty for backward compatibility.
    init(
        diagnosticCodes: [DiagnosticCodeRecord],
        diagnosticReferenceRecords: [DiagnosticReferenceRecord] = [],
        symptomSignals: [SymptomSignalRecord]
    ) {
        var codes: [String: DiagnosticCodeRecord] = [:]
        for record in diagnosticCodes {
            codes[Self.normalizeCode(record.code)] = record
        }
        var refs: [String: DiagnosticReferenceRecord] = [:]
        for record in diagnosticReferenceRecords {
            refs[Self.normalizeCode(record.diagnosticCode)] = record
            // Also index by each alias so alias-based joins work deterministically.
            for alias in record.aliases {
                let key = Self.normalizeCode(alias)
                if refs[key] == nil { refs[key] = record }
            }
        }
        var byID: [String: SymptomSignalRecord] = [:]
        var byLabel: [String: SymptomSignalRecord] = [:]
        for record in symptomSignals {
            byID[record.symptomID] = record
            byLabel[record.symptomLabel.uppercased()] = record
        }
        self.codesByCode     = codes
        self.referencesByCode = refs
        self.symptomsByID    = byID
        self.symptomsByLabel = byLabel
    }

    // MARK: - OBD Code Lookup (FR-018, FR-019)

    enum LookupError: Error {
        case codeNotFound(String)
        case symptomNotFound(String)
        case invalidCodeFormat(String)
    }

    func lookupDiagnosticCode(_ rawCode: String) -> Result<DiagnosticCodeRecord, LookupError> {
        let normalized = Self.normalizeCode(rawCode)
        log.info("[DiagnosticReferenceEngine] lookupCode — input='\(rawCode)' normalized='\(normalized)'")

        guard isValidOBDFormat(normalized) else {
            log.warning("[DiagnosticReferenceEngine] invalid format — '\(normalized)'")
            return .failure(.invalidCodeFormat("'\(rawCode)' does not match a supported OBD code format (e.g. P0300, C1234)."))
        }

        guard let record = codesByCode[normalized] else {
            log.warning("[DiagnosticReferenceEngine] code not found — '\(normalized)'")
            return .failure(.codeNotFound("Code '\(rawCode)' not found in local diagnostic dataset."))
        }
        log.info("[DiagnosticReferenceEngine] code found — '\(normalized)' → '\(record.standardizedDefinition.prefix(60))'")
        return .success(record)
    }

    // MARK: - Joined Lookup: OBD + diagnostic reference + related symptoms (FR-019, FR-032)

    /// Returns a deterministic join of the OBD record, the supplemental diagnostic reference
    /// record (if present), and any related symptom signals whose mapped components
    /// overlap the OBD record’s related systems or components.
    func lookupJoined(_ rawCode: String) -> Result<DiagnosticJoinResult, LookupError> {
        let normalized = Self.normalizeCode(rawCode)
        log.info("[DiagnosticReferenceEngine] lookupJoined — input='\(rawCode)' normalized='\(normalized)'")

        guard isValidOBDFormat(normalized) else {
            return .failure(.invalidCodeFormat("'\(rawCode)' does not match a supported OBD code format."))
        }
        guard let codeRecord = codesByCode[normalized] else {
            return .failure(.codeNotFound("Code '\(rawCode)' not found in local diagnostic dataset."))
        }

        let referenceRecord = referencesByCode[normalized]

        // Deterministic symptom join: symptoms whose mapped components intersect
        // the OBD record’s relatedSystemsOrComponents.
        let codeComponents = Set(codeRecord.relatedSystemsOrComponents.map { $0.uppercased() })
        let relatedSymptoms = symptomsByID.values.filter { symptom in
            symptom.mappedSystemsOrComponents.contains { codeComponents.contains($0.uppercased()) }
        }.sorted { $0.symptomLabel < $1.symptomLabel }

        log.info("[DiagnosticReferenceEngine] lookupJoined found — code='\(normalized)' hasRef=\(referenceRecord != nil) symptoms=\(relatedSymptoms.count)")
        return .success(DiagnosticJoinResult(
            codeRecord: codeRecord,
            referenceRecord: referenceRecord,
            relatedSymptoms: relatedSymptoms
        ))
    }

    // MARK: - Symptom Lookup (FR-020, FR-021)

    func lookupSymptom(byID id: String) -> Result<SymptomSignalRecord, LookupError> {
        log.info("[DiagnosticReferenceEngine] lookupSymptom byID — '\(id)'")
        guard let record = symptomsByID[id] else {
            return .failure(.symptomNotFound("Symptom ID '\(id)' not found in local symptom dataset."))
        }
        return .success(record)
    }

    func lookupSymptom(byLabel label: String) -> Result<SymptomSignalRecord, LookupError> {
        let upper = label.uppercased()
        log.info("[DiagnosticReferenceEngine] lookupSymptom byLabel — '\(upper)'")
        guard let record = symptomsByLabel[upper] else {
            return .failure(.symptomNotFound("Symptom '\(label)' not found in local symptom vocabulary."))
        }
        return .success(record)
    }

    /// Return all symptom records (for UI vocabulary list).
    func allSymptoms() -> [SymptomSignalRecord] {
        Array(symptomsByID.values).sorted { $0.symptomLabel < $1.symptomLabel }
    }

    // MARK: - Estimate Support: cross-reference line items (FR-022, FR-023)

    /// For a given item label, find related diagnostic codes and symptoms deterministically.
    func referenceDataForLabel(_ label: String) -> (codes: [DiagnosticCodeRecord], symptoms: [SymptomSignalRecord]) {
        let upper = label.uppercased()
        let tokens = upper.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 }

        // Match codes whose category or components contain any label token
        let matchedCodes = codesByCode.values.filter { record in
            let searchTarget = (
                record.standardizedDefinition + " " +
                (record.systemCategory ?? "") + " " +
                record.relatedSystemsOrComponents.joined(separator: " ")
            ).uppercased()
            return tokens.contains { searchTarget.contains($0) }
        }.sorted { $0.code < $1.code }

        // Match symptoms whose label or components contain any label token
        let matchedSymptoms = symptomsByID.values.filter { record in
            let searchTarget = (
                record.symptomLabel + " " +
                record.mappedSystemsOrComponents.joined(separator: " ")
            ).uppercased()
            return tokens.contains { searchTarget.contains($0) }
        }.sorted { $0.symptomLabel < $1.symptomLabel }

        log.info("[DiagnosticReferenceEngine] referenceDataForLabel — label='\(label)' codes=\(matchedCodes.count) symptoms=\(matchedSymptoms.count)")
        return (matchedCodes, matchedSymptoms)
    }

    // MARK: - Helpers

    /// Normalize OBD code for lookup: uppercase, strip spaces/dashes.
    private static func normalizeCode(_ raw: String) -> String {
        raw.uppercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined()
    }

    /// Basic OBD code format validation: letter + 4 digits, or letter + letter + 4 digits.
    private func isValidOBDFormat(_ code: String) -> Bool {
        let pattern = #"^[PCBU][0-9]{4}$"#
        return (try? NSRegularExpression(pattern: pattern))
            .map { $0.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) != nil } ?? false
    }
}
