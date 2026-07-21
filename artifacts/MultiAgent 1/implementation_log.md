# Implementation Log

## Metadata
- Produced By: ImplementationAgent (HADES Phase 3)
- Based On: architecture.md, requirements_spec.md
- Date: 2026-04-12

## Components Implemented

### ScanProcessingOrchestrator
- **Files**: src/scan_processing/ScanProcessingOrchestrator.swift
- **Traces To**: ScanProcessingOrchestrator
- **AI Scope Compliance**: The orchestrator remains the sole producer of the in-memory review draft and forwards existing extraction fields unchanged into the review step. No new extraction, inference, or persistence path was introduced.
- **Component Boundary Log**: `ScanProcessingOrchestrator` continues to log `process_start`, `process_complete`, and `save_complete` around draft production and existing save flows.

### ScanReviewDraft / StructuredExtractionResult
- **Files**: src/shared/Models.swift
- **Traces To**: ScanReviewDraft / StructuredExtractionResult
- **AI Scope Compliance**: The review UI reads only `activeCompounds`, `dosageFacts`, and `formulationDetails` already present on `StructuredExtractionResult`, satisfying the in-memory source-of-truth boundary.
- **Component Boundary Log**: The draft model remains a read-only boundary passed from scan processing into the review UI with OCR text, ingredients, uncertainty markers, candidate matches, and the three newly exposed field groups intact.

### ScanReviewView
- **Files**: src/scan_processing/ScanFlowView.swift
- **Traces To**: ScanReviewView
- **AI Scope Compliance**: The view now conditionally renders read-only sections for active compounds, dosage facts, and formulation details only when those extracted arrays contain data. Existing OCR text, extracted ingredients, uncertainty markers, candidate matches, and save actions remain unchanged, and the screen does not add recommendations or analysis behavior.
- **Component Boundary Log**: `ScanReviewView` continues to present the current `activeDraft` as a verification surface and hands off to the existing save actions without inserting new intermediate interactions.

### ScanReviewViewModel
- **Files**: src/scan_processing/ScanReviewViewModel.swift
- **Traces To**: ScanReviewViewModel
- **AI Scope Compliance**: Save-to-library and save-and-add-to-analysis behaviors remain unchanged and continue forwarding the same reviewed draft through the established save paths.
- **Component Boundary Log**: `ScanReviewViewModel` continues existing save boundary logging via the scan processing and analysis-session collaborators.

### Automated Verification
- **Files**: tests/functional/ScanProcessingTests.swift
- **Traces To**: ScanReviewView
- **AI Scope Compliance**: The added test verifies that the review-only sections are derived strictly from existing extraction fields and are omitted when no extracted data is present.
- **Component Boundary Log**: Test coverage exercises the section-construction seam that maps existing draft extraction values onto the visible review sections.

## AI Scope Constraint Compliance Summary
For each FORBIDDEN constraint from requirements_spec.md:

| AI-SC-ID | Constraint | Compliant | Evidence (file:line) |
|----------|------------|-----------|----------------------|
| AI-SC-003 | Do not add new inference, recommendation, dosage guidance, safety classification, or treatment advice as part of this UI change. | Yes | src/scan_processing/ScanFlowView.swift:83; src/scan_processing/ScanFlowView.swift:112 |
| AI-SC-004 | Do not auto-complete, synthesize, or hallucinate active compounds, dosage facts, or formulation details that were not already extracted. | Yes | src/scan_processing/ScanFlowView.swift:15; src/scan_processing/ScanFlowView.swift:74; tests/functional/ScanProcessingTests.swift:7 |

## Known Limitations
- The added review sections intentionally omit empty states when the corresponding extraction fields are empty, preserving the current implementation-bound behavior allowed by FR-007.
- GUI simulator/device launch depends on host tooling availability outside the product code; the code change itself is limited to SwiftUI rendering of existing draft data.