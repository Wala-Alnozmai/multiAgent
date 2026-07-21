# Test Traceability Report

## Metadata
- Produced By: TestAgent (HADES Phase 4)
- Based On: requirements_spec.md, architecture.md, implementation_log.md
- Date: 2026-04-12

## Requirement Coverage

| Requirement ID | Requirement Text | Test File | Test Function | Status |
|----------------|------------------|-----------|---------------|--------|
| FR-001 | Display extracted active compounds in the scan review UI before the user saves the scan when `draft.extraction.activeCompounds` contains data. | tests/functional/ScanProcessingTests.swift | test_fr001_fr002_fr003_scanReviewDisplaysStructuredExtractionSectionsFromExistingDraftData | COVERED |
| FR-002 | Display extracted dosage facts in the scan review UI before the user saves the scan when `draft.extraction.dosageFacts` contains data. | tests/functional/ScanProcessingTests.swift | test_fr001_fr002_fr003_scanReviewDisplaysStructuredExtractionSectionsFromExistingDraftData | COVERED |
| FR-003 | Display extracted formulation details in the scan review UI before the user saves the scan when `draft.extraction.formulationDetails` contains data. | tests/functional/ScanProcessingTests.swift | test_fr001_fr002_fr003_scanReviewDisplaysStructuredExtractionSectionsFromExistingDraftData | COVERED |
| FR-004 | Preserve the existing pre-save scan review display of OCR text, extracted ingredients, uncertainty markers, and candidate matches. | tests/functional/ScanProcessingTests.swift | test_fr001_fr014_fr015_processesCapturedPayloadIntoStructuredOCRDraft; test_fr016_scanCandidateMatchingSearchesAcrossPersonalAndReferenceSources; tests/edge_cases/EdgeCaseTests.swift / test_edge_limitedOcrTextProducesUncertaintyMarkers | COVERED |
| FR-005 | Preserve the existing save actions and flow timing so the user reviews the added fields within the same review step that already precedes saving. | tests/functional/ScanProcessingTests.swift | test_fr007_savedScanRetainsStructuredSupplementFieldsForDisplay | COVERED |
| FR-006 | Limit this change to exposing data already present in the structured extraction result; the change must not introduce new extraction logic, new analysis logic, or new user actions. | tests/functional/ScanProcessingTests.swift | test_fr004_fr006_scanReviewDoesNotSynthesizeStructuredExtractionSectionsFromOtherDraftContent | COVERED |
| FR-007 | Preserve empty-state behavior for any newly displayed field group when no extracted data is available. | tests/functional/ScanProcessingTests.swift | test_fr007_scanReviewDisplaysOnlyStructuredExtractionGroupsThatContainData; test_fr004_fr006_scanReviewDoesNotSynthesizeStructuredExtractionSectionsFromOtherDraftContent | COVERED |
| FR-008 | Treat opening the Xcode project and launching the app on a simulator or physical device as an operational verification need for this change, not as a new end-user product requirement. | — | — | UNCOVERED |

## AI Scope Constraint Tests

| Constraint ID | Type | Test File | Test Function | Verification Method |
|---------------|------|-----------|---------------|---------------------|
| AI-SC-001 | PERMITTED | tests/functional/ScanProcessingTests.swift | test_fr001_fr002_fr003_scanReviewDisplaysStructuredExtractionSectionsFromExistingDraftData | Runtime assertion that read-only review sections are derived from existing draft extraction fields |
| AI-SC-002 | PERMITTED | tests/functional/ScanProcessingTests.swift | test_fr016_scanCandidateMatchingSearchesAcrossPersonalAndReferenceSources | Runtime assertion that candidate matches remain present across personal-library and reference sources |
| AI-SC-003 | FORBIDDEN | tests/functional/ScanProcessingTests.swift | test_fr004_fr006_scanReviewDoesNotSynthesizeStructuredExtractionSectionsFromOtherDraftContent | Runtime assertion that no new advisory or synthesized structured section appears when the underlying extracted fields are empty |
| AI-SC-004 | FORBIDDEN | tests/functional/ScanProcessingTests.swift | test_fr004_fr006_scanReviewDoesNotSynthesizeStructuredExtractionSectionsFromOtherDraftContent | Runtime assertion that OCR text and ingredient facts do not auto-complete missing active compounds, dosage facts, or formulation details |
| AI-SC-005 | BOUNDARY | tests/functional/ScanProcessingTests.swift | test_fr007_savedScanRetainsStructuredSupplementFieldsForDisplay | Runtime assertion that the review/save seam remains unchanged and limited to verification plus existing save actions |
| AI-SC-006 | BOUNDARY | tests/ai_scope/AIConstraintTests.swift | test_aisc011_aisc012_userSelectionRemainsRequiredBeforeAnalysisRuns | Runtime assertion that later analysis behavior remains explicitly gated and unchanged |

## Coverage Summary
- Functional Requirements: 7/8 covered (87.5%)
- AI Scope Constraints: 6/6 covered (100%)
- Edge Cases Identified: 2

## Uncovered Requirements
- FR-008 is operational verification only. The workspace does not include a UI-test target or simulator-launch assertion harness, so this remains covered by manual build/run verification rather than automated XCTest.
