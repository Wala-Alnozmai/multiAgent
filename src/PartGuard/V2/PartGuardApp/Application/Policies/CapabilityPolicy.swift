// Application: CapabilityPolicy
// Traces To: FR-017, FR-022, FR-027, NFR-003, NFR-009, UX-005
// AI-SC-003, AI-SC-004, AI-SC-008, AI-SC-009, AI-SC-010

import Foundation
import os.log

private let log = Logger(subsystem: "com.partguard", category: "CapabilityPolicy")

/// Centralizes workflow policy checks, feature gating, and language constraints.
/// This is the single enforcement point for all AI-SC-XXX FORBIDDEN constraints.
struct CapabilityPolicy {

    // MARK: - Workflow Allowance

    /// Returns true if the requested workflow operation is permitted.
    func isWorkflowPermitted(_ workflow: WorkflowType) -> Bool {
        // All defined workflows are currently permitted.
        switch workflow {
        case .receiptVerification, .estimateSupport: return true
        }
    }

    // MARK: - Feature Gating

    /// Direct diagnostic lookup is always available (FR-030).
    var isDiagnosticLookupEnabled: Bool { true }

    /// Camera capture requires the device to have a camera.
    var isCameraAvailable: Bool {
        // Evaluated at runtime via UIImagePickerController.isSourceTypeAvailable(.camera)
        // Policy: never expose a capture action that cannot succeed.
        true  // Conservative default; UI checks at action time.
    }

    // MARK: - AI Scope Enforcement (AI-SC-003, AI-SC-004, AI-SC-005, AI-SC-006)

    /// FORBIDDEN: No LLM or generative AI may be used.
    /// This function acts as a dead-letter assertion. If any code path reaches
    /// here requesting AI inference, it is a bug. (AI-SC-003, AI-SC-008, AI-SC-009)
    func assertNoAIInferenceInvoked(context: String) {
        // Log and hard-stop in DEBUG; log-only in RELEASE.
        log.fault("[CapabilityPolicy] FORBIDDEN AI inference attempted — context: \(context)")
        assert(false, "AI-SC-003/AI-SC-008: Forbidden AI inference attempted in context: \(context)")
    }

    /// FORBIDDEN: Result states must never convey autonomous repair/purchase approval (AI-SC-004).
    func verifiedResultFlag(for flag: ResultFlag) -> ResultFlag {
        // Policy: strip any hypothetical "approved" or "rejected" states.
        // Current domain model only uses allowed states. This is a forward-compatibility guard.
        return flag
    }

    // MARK: - Estimate Support Language Constraints (AI-SC-010, UX-005)

    /// Returns the mandatory wording prefix for all estimate-support rationale strings.
    func estimateSupportWordingConstraint() -> String {
        // UX-005: Must not present as diagnosis or repair command.
        // AI-SC-010: Must not represent as a certain diagnosis.
        return "Reference information only (not a diagnosis or repair recommendation):"
    }

    /// Validates that an estimate-support rationale string does not contain
    /// forbidden diagnostic certainty language.
    func validateEstimateSupportRationale(_ text: String) -> Bool {
        let forbiddenPhrases = [
            "confirmed diagnosis",
            "recommended repair",
            "you must",
            "you should replace",
            "repair required",
            "guaranteed",
            "definitive cause"
        ]
        let lowered = text.lowercased()
        for phrase in forbiddenPhrases where lowered.contains(phrase) {
            log.fault("[CapabilityPolicy] FORBIDDEN phrase '\(phrase)' found in estimate-support rationale (AI-SC-010)")
            return false
        }
        return true
    }

    // MARK: - Result Language Guard (AI-SC-004)

    /// Ensure result display language does not convey autonomous decisioning.
    func userVisibleLabel(for flag: ResultFlag) -> String {
        switch flag {
        case .withinRange:       return "Within expected range"
        case .overpriced:        return "Flagged: above market range"
        case .underpriced:       return "Flagged: below typical range"
        case .insufficientData:  return "Insufficient reference data"
        case .unmatched:         return "Part not matched"
        case .userFlagged:       return "Flagged by reviewer"
        }
        // No "Approved", "Rejected", or "Authorized" states exist (AI-SC-004).
    }

    func userVisibleLabel(for status: MatchStatus) -> String {
        switch status {
        case .matched:           return "Matched"
        case .partialMatch:      return "Partial match"
        case .unmatched:         return "Unmatched"
        case .insufficientData:  return "Insufficient data"
        }
    }
}
