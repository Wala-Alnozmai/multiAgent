// Tests: CapabilityPolicyTests
// Validates AI scope enforcement gates (AI-SC-003, AI-SC-004, AI-SC-009, AI-SC-010)

import XCTest
@testable import PartGuard

final class CapabilityPolicyTests: XCTestCase {

    private let policy = CapabilityPolicy()

    // MARK: - Workflow Allowance

    func test_receiptVerificationWorkflowIsPermitted() {
        XCTAssertTrue(policy.isWorkflowPermitted(.receiptVerification),
                      "Receipt verification must be permitted (FR-001)")
    }

    func test_estimateSupportWorkflowIsPermitted() {
        XCTAssertTrue(policy.isWorkflowPermitted(.estimateSupport),
                      "Estimate support must be permitted (FR-001)")
    }

    func test_diagnosticLookupIsEnabled() {
        XCTAssertTrue(policy.isDiagnosticLookupEnabled,
                      "Direct diagnostic lookup must always be enabled (FR-030)")
    }

    // MARK: - Estimate Support Language Constraints (AI-SC-010, UX-005)

    func test_estimateSupportWordingConstraint_notEmpty() {
        let wording = policy.estimateSupportWordingConstraint()
        XCTAssertFalse(wording.isEmpty,
                       "Estimate support wording constraint must be non-empty (AI-SC-010, UX-005)")
    }

    func test_validateRationale_passesCleanText() {
        let clean = "Related diagnostic code P0300 found in ignition system dataset."
        XCTAssertTrue(policy.validateEstimateSupportRationale(clean),
                      "Clean reference rationale must pass validation (AI-SC-010)")
    }

    func test_validateRationale_rejectsForbiddenPhrase_confirmedDiagnosis() {
        let forbidden = "This is a confirmed diagnosis of ignition coil failure."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "'confirmed diagnosis' must be rejected by policy (AI-SC-010)")
    }

    func test_validateRationale_rejectsForbiddenPhrase_recommendedRepair() {
        let forbidden = "Recommended repair: replace catalytic converter immediately."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "'recommended repair' must be rejected by policy (AI-SC-010)")
    }

    func test_validateRationale_rejectsForbiddenPhrase_youMust() {
        let forbidden = "You must replace the oxygen sensor now."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "'you must' must be rejected by policy (AI-SC-010)")
    }

    func test_validateRationale_rejectsForbiddenPhrase_guaranteed() {
        let forbidden = "Guaranteed fix: new alternator required."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "'guaranteed' must be rejected by policy (AI-SC-010)")
    }

    func test_validateRationale_caseInsensitiveRejection() {
        let forbidden = "CONFIRMED DIAGNOSIS based on sensor data."
        XCTAssertFalse(policy.validateEstimateSupportRationale(forbidden),
                       "Forbidden phrase check must be case-insensitive (AI-SC-010)")
    }

    // MARK: - Result Flag Pass-Through (AI-SC-004)

    func test_verifiedResultFlag_passesAllowedFlag_withinRange() {
        let flag = ResultFlag.withinRange
        XCTAssertEqual(policy.verifiedResultFlag(for: flag), .withinRange,
                       "Within-range flag must pass through policy (AI-SC-004)")
    }

    func test_verifiedResultFlag_passesAllowedFlag_unmatched() {
        let flag = ResultFlag.unmatched
        XCTAssertEqual(policy.verifiedResultFlag(for: flag), .unmatched,
                       "Unmatched flag must pass through policy (AI-SC-004)")
    }

    func test_verifiedResultFlag_passesAllowedFlag_insufficientData() {
        let flag = ResultFlag.insufficientData
        XCTAssertEqual(policy.verifiedResultFlag(for: flag), .insufficientData,
                       "InsufficientData flag must pass through policy (AI-SC-004)")
    }
}
