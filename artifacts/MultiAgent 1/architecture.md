# Architecture Document

## component_diagram

- System: NutriCompass
- Scope: Pre-save scan review UI update for extracted active compounds, dosage facts, and formulation details
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-04-12

### Component: ScanProcessingOrchestrator
- Responsibility: Produces and owns the current `activeDraft` for the scan review step, including existing OCR output, extracted ingredients, new extracted field groups, and candidate matches.
- Inputs: Captured label payload, existing OCR/extraction service output, existing candidate-match lookup results.
- Outputs: `ScanReviewDraft` containing `draft.extraction.activeCompounds`, `draft.extraction.dosageFacts`, `draft.extraction.formulationDetails`, OCR text, ingredients, uncertainty markers, and candidate matches.
- Dependencies: Existing OCR extraction pipeline, existing match lookup pipeline, `StructuredExtractionResult`, `ScanReviewDraft`.
- Traces To: FR-001, FR-002, FR-003, FR-004, FR-006, DHP-001, DHP-002, UI-001, UI-002, UI-003, UI-004

### Component: ScanReviewDraft / StructuredExtractionResult
- Responsibility: Acts as the in-memory read model for the current pre-save review step and remains the only source for newly exposed extracted field groups.
- Inputs: Existing extraction result fields populated during scan processing.
- Outputs: Read-only review data for active compounds, dosage facts, formulation details, OCR text, ingredients, uncertainty markers, and candidate matches.
- Dependencies: None beyond existing model definitions shared with the scan processing flow.
- Traces To: FR-001, FR-002, FR-003, FR-006, DHP-001, DHP-002, API-001, INPUT-001

### Component: ScanReviewView
- Responsibility: Renders the pre-save review screen and adds three new read-only sections without changing the existing review sequence or actions.
- Inputs: `ScanReviewDraft` from `ScanFlowView`, including extraction fields and candidate matches.
- Outputs: Visible review sections for active compounds, dosage facts, formulation details, OCR text, ingredients, uncertainty markers, candidate matches, and unchanged save-action affordances.
- Dependencies: `ScanFlowView`, `SectionCard`, `FactRow`, existing candidate-match presentation, `ScanReviewViewModel`.
- Traces To: FR-001, FR-002, FR-003, FR-004, FR-005, FR-007, UI-001, UI-002, UI-003, UI-004, UI-005

### Component: ScanReviewViewModel
- Responsibility: Preserves the existing save actions from the review step and forwards the current draft through the established save paths.
- Inputs: User tap on save actions from the review UI.
- Outputs: Existing save-to-library flow and existing save-and-add-to-analysis flow, unchanged in timing and sequencing.
- Dependencies: `ScanProcessingOrchestrator`, `AnalysisSessionManager`.
- Traces To: FR-005, FR-006, DHP-003, UI-005

### Component: Existing Save Targets
- Responsibility: Continue persisting the full saved scan record under the existing personal-library and analysis-entry paths after the review step completes.
- Inputs: Saved draft forwarded by existing save actions.
- Outputs: Saved scan record governed by existing storage, access, and retention behavior.
- Dependencies: Existing personal-library persistence and analysis-session flow.
- Traces To: FR-005, FR-006, DHP-003, DHP-004

## data_flow_spec

### Flow: Extraction Result to Review Draft
- Source: ScanProcessingOrchestrator
- Destination: ScanReviewDraft / StructuredExtractionResult
- Data: Existing in-memory extraction fields for `activeCompounds`, `dosageFacts`, `formulationDetails`, OCR text, ingredients, uncertainty markers, and candidate matches.
- Trigger: Scan processing completes and the pre-save review step is entered.
- Traces To: FR-001, FR-002, FR-003, FR-004, FR-006, DHP-001, DHP-002, INPUT-001, API-001

### Flow: Review Draft to Scan Review UI
- Source: ScanReviewDraft / StructuredExtractionResult
- Destination: ScanReviewView
- Data: Read-only extracted field groups plus existing review content.
- Trigger: `ScanFlowView` renders `ScanReviewView` for the current `activeDraft`.
- Traces To: FR-001, FR-002, FR-003, FR-004, FR-005, UI-001, UI-002, UI-003, UI-004, UI-005

### Flow: Conditional Section Rendering
- Source: ScanReviewView
- Destination: User-visible review surface
- Data: New sections for active compounds, dosage facts, and formulation details only when the corresponding draft fields contain data; empty-state treatment remains implementation-bound to existing behavior pending clarification.
- Trigger: Review UI evaluates the current draft at render time.
- Traces To: FR-001, FR-002, FR-003, FR-007, AI-SC-001, AI-SC-004

### Flow: Unchanged Save Action Continuation
- Source: ScanReviewView / ScanReviewViewModel
- Destination: Existing save targets
- Data: Same reviewed draft already displayed in the review step, with no new user action or intermediate step introduced.
- Trigger: User selects either existing save action.
- Traces To: FR-005, FR-006, DHP-003, UI-005

### Flow: Operational Verification Outside Product Scope
- Source: Developer / QA activity
- Destination: Simulator or physical device launch workflow
- Data: Built app instance for manual verification of the updated review screen.
- Trigger: Post-implementation verification.
- Traces To: FR-008

## constraint_map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
|---|---|---|---|
| AI-SC-001 | PERMITTED — Use existing OCR and extraction outputs to populate additional read-only review UI sections for active compounds, dosage facts, and formulation details. | ScanProcessingOrchestrator, ScanReviewDraft / StructuredExtractionResult, ScanReviewView | The UI reads only existing extraction fields already present on the current draft; no new producer or transformation layer is introduced. |
| AI-SC-002 | PERMITTED — Continue presenting uncertainty markers and candidate matches as decision-support context during scan review. | ScanReviewView | Existing uncertainty and candidate-match sections remain in place alongside the new read-only sections. |
| AI-SC-003 | FORBIDDEN — Do not add new inference, recommendation, dosage guidance, safety classification, or treatment advice as part of this UI change. | ScanReviewView, ScanReviewViewModel | The review screen remains display-only for extracted facts and existing save actions; no new advisory copy, derived judgments, or recommendation controls are added. |
| AI-SC-004 | FORBIDDEN — Do not auto-complete, synthesize, or hallucinate active compounds, dosage facts, or formulation details that were not already extracted. | ScanReviewDraft / StructuredExtractionResult, ScanReviewView | Rendering is gated strictly by the contents of the existing draft fields; absent fields are not synthesized in the UI. |
| AI-SC-005 | BOUNDARY — The review screen may expose extracted data before save, but it must remain a verification surface and not become a recommendation or decision-making surface. | ScanReviewView | The new sections are read-only additions inside the existing review step and do not alter the review screen into an analysis or guidance workflow. |
| AI-SC-006 | BOUNDARY — Existing decision-support boundaries for later analysis flows must remain unchanged by this scan review UI update. | ScanReviewViewModel, Existing Save Targets | The change stops at pre-save display. Existing save-plus-analysis behavior remains the same downstream contract and timing as before. |

| Policy ID | Policy Text | Enforced By | Implementation Note |
|---|---|---|---|
| DHP-001 | Active compounds, dosage facts, and formulation details shown in the review UI — read from the existing in-memory structured extraction result for the current scan draft — accessible to the current scan review UI only — retained under existing scan-draft lifecycle only. | ScanProcessingOrchestrator, ScanReviewDraft / StructuredExtractionResult, ScanReviewView | The new sections consume only the current draft in memory and do not introduce a new review-specific store. |
| DHP-002 | Scan review data exposed by this change — no new persistent storage — no new access surface beyond current review and save flow — no new retention policy introduced. | ScanReviewView, ScanReviewViewModel | The change is limited to presentation in the current review step and reuse of the existing save pipeline. |
| DHP-003 | Saved scan records containing these fields — follow the same existing storage policy as the parent scan record — accessible under the same existing personal-library access model — retained under the same existing record-retention policy. | ScanReviewViewModel, Existing Save Targets | No new save destination or persistence contract is introduced; saved records continue through the established storage path. |
| DHP-004 | Candidate match source labels — preserve current separation of personal-library data and reference-database data — accessible as currently implemented in the review UI — retained unchanged from current behavior. | ScanReviewView | Candidate match presentation is preserved as-is and is not redesigned by this change. |

### Focused Design Decisions
- DD-001: Add the new field groups inside the existing pre-save `ScanReviewView` rather than creating a new review step or modal. Rationale: satisfies FR-005 and UI-005 while preserving current flow timing.
- DD-002: Use `ScanReviewDraft.extraction` as the only source for active compounds, dosage facts, and formulation details in the review UI. Rationale: satisfies FR-006, AI-SC-001, AI-SC-004, and DHP-001 by avoiding new extraction or synthesis behavior.
- DD-003: Preserve OCR text, extracted ingredients, uncertainty markers, and candidate matches unchanged and co-located with the new sections. Rationale: satisfies FR-004, AI-SC-002, and UI-004.
- DD-004: Leave empty-state wording for the three new sections unresolved and explicitly implementation-bound pending clarification. Rationale: FR-007 is intentionally unspecified between silent omission and an explicit no-data message.
- DD-005: Treat simulator or device launch as operational verification only, not as an architectural component or end-user feature. Rationale: satisfies FR-008 and keeps the design artifact limited to product code behavior.

### Note
- Simulator/device launch remains an operational verification activity outside the code design itself.