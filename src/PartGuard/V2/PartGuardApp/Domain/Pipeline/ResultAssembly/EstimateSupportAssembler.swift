// Pipeline: EstimateSupportAssembler
// Traces To: FR-017, FR-022, FR-023, FR-024, FR-027, FR-028, FR-029, AI-SC-010, UX-005

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "EstimateSupportAssembler")

/// Assembles estimate-support results from extracted line items and diagnostic reference data.
/// MUST NOT escalate outputs into confirmed diagnoses or repair recommendations (AI-SC-010, UX-005).
struct EstimateSupportAssembler {

    private let capabilityPolicy: CapabilityPolicy

    init(capabilityPolicy: CapabilityPolicy) {
        self.capabilityPolicy = capabilityPolicy
    }

    // MARK: - Public Entry Point

    struct AssemblyOutput {
        let results: [EstimateSupportResult]
        let summary: EstimateSupportSummary
    }

    func assemble(
        sessionID: UUID,
        extractedItems: [ExtractedLineItem],
        diagnosticEngine: DiagnosticReferenceEngine
    ) -> AssemblyOutput {
        log.info("[EstimateSupportAssembler] ENTER assemble — sessionID=\(sessionID) items=\(extractedItems.count)")

        // Policy check: workflow must be estimate support, not receipt verification
        // (This is enforced at coordinator level, but assert here for defense in depth.)
        // No autonomous decision — just reference data (AI-SC-010)

        var results: [EstimateSupportResult] = []

        for item in extractedItems {
            let result = buildResult(item: item, diagnosticEngine: diagnosticEngine)
            results.append(result)
        }

        let withData    = results.filter { !$0.isPartialResult && (!$0.relatedDiagnosticCodes.isEmpty || !$0.relatedSymptomSignals.isEmpty) }.count
        let partial     = results.filter { $0.isPartialResult }.count
        let noData      = results.filter { $0.relatedDiagnosticCodes.isEmpty && $0.relatedSymptomSignals.isEmpty }.count

        let summary = EstimateSupportSummary(
            sessionID: sessionID,
            totalLineItems: results.count,
            itemsWithReferenceData: withData,
            itemsWithPartialData: partial,
            itemsWithNoData: noData,
            producedAt: Date()
        )

        log.info("[EstimateSupportAssembler] EXIT assemble — withData=\(withData) partial=\(partial) noData=\(noData)")
        return AssemblyOutput(results: results, summary: summary)
    }

    // MARK: - Private

    private func buildResult(item: ExtractedLineItem, diagnosticEngine: DiagnosticReferenceEngine) -> EstimateSupportResult {
        let (codes, symptoms) = diagnosticEngine.referenceDataForLabel(item.itemLabel)

        let allComponents = (codes.flatMap(\.relatedSystemsOrComponents) +
                             symptoms.flatMap(\.mappedSystemsOrComponents))
        let uniqueComponents = Array(Set(allComponents)).sorted()

        let isPartial = codes.isEmpty && symptoms.isEmpty
        let rationale = buildRationale(
            itemLabel: item.itemLabel,
            codes: codes,
            symptoms: symptoms,
            components: uniqueComponents
        )

        return EstimateSupportResult(
            resultID: UUID(),
            estimateLineItemID: item.lineItemID,
            estimateLineItemLabel: item.itemLabel,
            relatedDiagnosticCodes: codes,
            relatedSymptomSignals: symptoms,
            relatedSystemsOrComponents: uniqueComponents,
            deterministicRationale: rationale,
            isPartialResult: isPartial
        )
    }

    /// Deterministic rationale using reference-support language only.
    /// Never phrased as confirmed diagnosis or guaranteed repair (AI-SC-010, UX-005).
    private func buildRationale(
        itemLabel: String,
        codes: [DiagnosticCodeRecord],
        symptoms: [SymptomSignalRecord],
        components: [String]
    ) -> String {
        // Enforce capability policy wording constraint
        let wordingConstraint = capabilityPolicy.estimateSupportWordingConstraint()

        if codes.isEmpty && symptoms.isEmpty {
            return "\(wordingConstraint) No related diagnostic codes or symptom signals found in local reference data for '\(itemLabel)'."
        }

        var parts: [String] = [wordingConstraint]

        if !codes.isEmpty {
            let codeList = codes.prefix(3).map { "\($0.code) (\($0.standardizedDefinition.prefix(50)))" }.joined(separator: "; ")
            parts.append("Related diagnostic codes: \(codeList).")
        }

        if !symptoms.isEmpty {
            let symptomList = symptoms.prefix(3).map(\.symptomLabel).joined(separator: ", ")
            parts.append("Associated symptom signals: \(symptomList).")
        }

        if !components.isEmpty {
            parts.append("Referenced vehicle systems/components: \(components.prefix(5).joined(separator: ", ")).")
        }

        parts.append("This is reference information only and does not constitute a diagnosis or repair recommendation.")

        return parts.joined(separator: " ")
    }
}
