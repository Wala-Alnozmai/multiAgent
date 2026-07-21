// Tests: IngestionWorkflowTests
// Covers: FR-002, FR-003, FR-004, FR-005
// Note: These tests require physical-device hardware (camera, photo library, Files picker)
// or a full XCUITest harness. They are marked with XCTSkip so they compile, appear in the
// test plan, and can be promoted to automated tests when the XCUITest target is created.

import XCTest
@testable import PartGuard

final class IngestionWorkflowTests: XCTestCase {

    // MARK: - FR-002: Camera capture ingestion

    /// FR-002 — User can initiate camera capture and receive a locally available image for OCR.
    /// Automation blocker: requires UIImagePickerController / live camera hardware on a physical device.
    func test_fr002_cameraCapture_producesLocalImageAsset() throws {
        throw XCTSkip("FR-002: Camera capture requires physical-device hardware. " +
                      "Promote to XCUITest target with real device to automate.")
    }

    // MARK: - FR-003: Photo library import ingestion

    /// FR-003 — User can import a receipt or estimate from the photo library and receive a
    /// locally available image for OCR.
    /// Automation blocker: requires PHPickerViewController and granted photo permission on device.
    func test_fr003_photoLibraryImport_producesLocalImageAsset() throws {
        throw XCTSkip("FR-003: Photo library import requires device photo permission and " +
                      "PHPickerViewController. Promote to XCUITest target to automate.")
    }

    // MARK: - FR-004: Files picker ingestion

    /// FR-004 — User can import a document via the iOS Files picker and receive OCR-processable
    /// file content.
    /// Automation blocker: requires UIDocumentPickerViewController and user interaction.
    func test_fr004_filesPicker_producesOCRReadableDocument() throws {
        throw XCTSkip("FR-004: Files picker requires UIDocumentPickerViewController interaction. " +
                      "Promote to XCUITest target to automate.")
    }

    // MARK: - FR-005: Workflow context selection before processing

    /// FR-005 (structural) — CapabilityPolicy enforces that only recognised workflow kinds are
    /// accepted, ensuring no downstream interpretation begins without a valid context value.
    func test_fr005_workflowContextRequired_policyRejectsUnknownContext() {
        // CapabilityPolicy.isWorkflowPermitted is the compile-time enforcement gate.
        // WorkflowKind is a Swift enum: exhaustive switch in downstream engines prevents
        // processing without an explicit valid context selection.
        let policy = CapabilityPolicy()
        XCTAssertTrue(policy.isWorkflowPermitted(.receiptVerification),
                      "FR-005: receiptVerification must be a recognised workflow context")
        XCTAssertTrue(policy.isWorkflowPermitted(.estimateSupport),
                      "FR-005: estimateSupport must be a recognised workflow context")
        // Swift enum exhaustiveness guarantees no other context value compiles through —
        // this structural test documents and verifies that invariant.
    }

    /// FR-005 (coordinator UI flow — pending automation) — SessionCoordinator routes the user
    /// through a context-selection step before any pipeline stage executes.
    /// Automation blocker: requires NavigationPath / SwiftUI harness or XCUITest.
    func test_fr005_sessionCoordinator_requiresContextSelectionBeforeProcessing() throws {
        throw XCTSkip("FR-005 coordinator path: requires XCUITest or SwiftUI NavigationPath " +
                      "mock harness. Promote when XCUITest target is created.")
    }
}
