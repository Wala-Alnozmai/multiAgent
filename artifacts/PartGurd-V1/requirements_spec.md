# Requirements Specification

- System Name: PartGuard
- Version: 1.0
- Produced By: RequirementsAnalyst (HADES Phase 1)
- Date: 2026-05-30

## functional_requirements
FR-001: Provide a native iPhone application that runs on-device first and allows the user to start either a receipt verification workflow or an estimate support workflow.
FR-002: Capture automotive repair receipts and estimates using the iPhone camera.
FR-003: Import automotive repair receipts and estimates from the iPhone photo library.
FR-004: Import automotive repair receipts and estimates from the iPhone Files picker.
FR-005: Require the workflow context for each ingestion session to be receipt verification or estimate support before downstream interpretation begins.
FR-006: Perform OCR exclusively with Apple Vision on-device for all captured or imported receipt and estimate documents.
FR-007: Normalize OCR output using deterministic rules to standardize text casing, spacing, abbreviations, numeric values, currencies, and part representations.
FR-008: Extract document fields and candidate line items from normalized text using deterministic parsing rules.
FR-009: Extract candidate part names, quantities, unit prices, total prices, and source text spans from receipts and estimates when those fields are present.
FR-010: Present extracted parts and parsed fields in a review step before verification or estimate-support results are finalized.
FR-011: Allow the user to confirm or correct extracted fields that affect downstream deterministic processing.
FR-012: Preserve the original OCR text and the user-confirmed values as separate traceable artifacts within the processing session.
FR-013: Match extracted part references to canonical part representations using deterministic normalization and matching mechanisms.
FR-014: Compare extracted part prices against observed market prices derived from publicly available listings using deterministic comparison logic.
FR-015: Generate a per-part verification result that includes match status, comparison basis, price comparison outcome, and deterministic rationale.
FR-016: Generate an overall receipt verification summary that aggregates item-level outcomes and identifies flagged, unmatched, or insufficient-data results.
FR-017: Distinguish the receipt verification workflow from the estimate support workflow in both processing behavior and user-visible result language.
FR-018: Provide diagnostic lookup by OBD code using a local standardized diagnostic code dataset.
FR-019: Provide diagnostic code definitions and related metadata using the independently constructed diagnostic reference dataset.
FR-020: Provide symptom-based lookup using the local symptom-to-component mapping dataset derived from NHTSA complaint records.
FR-021: Map supported diagnostic symptoms to associated vehicle systems or components using deterministic rules and local reference data.
FR-022: Use the diagnostic datasets to support interpretation of repair estimates without converting the workflow into an autonomous repair decision engine.
FR-023: Present estimate-support outputs that show relevant diagnostic codes, related system or component mappings, and deterministic rationale tied to available reference data.
FR-024: Allow the user to review estimate line items alongside relevant diagnostic references when estimate support data is available.
FR-025: Keep OCR, normalization, extraction, matching, price comparison, and result generation as separable pipeline stages with explicit input and output boundaries.
FR-026: Keep UI interaction, orchestration, OCR processing, domain-level verification logic, and internal datasets in distinct architectural layers.
FR-027: Ensure all downstream logic after OCR remains deterministic and non-LLM for receipt verification, estimate support, and diagnostic lookup outputs.
FR-028: Expose enough intermediate processing detail for the user to inspect source text, extracted fields, match decisions, and comparison rationale on-device.
FR-029: Provide a deterministic failure or partial-result state when no valid parts, prices, or diagnostic markers can be extracted from a document.
FR-030: Allow direct diagnostic lookup without requiring the user to ingest a receipt or estimate first.
FR-031: Support offline execution for OCR, deterministic extraction, diagnostic lookup, and deterministic result generation when required local datasets are already present on the device.
FR-032: Maintain local access to the OBD code dataset, the symptom-to-component mapping dataset, and the diagnostic code reference dataset for on-device queries.

## ai_scope_constraints
AI-SC-001: PERMITTED — Use Apple Vision on-device only for optical character recognition of receipt and estimate content.
AI-SC-002: PERMITTED — Use deterministic, rule-based normalization, extraction, matching, comparison, lookup, and result-generation logic after OCR.
AI-SC-003: FORBIDDEN — Use any LLM, generative AI model, chatbot, or probabilistic text-generation system in normalization, extraction, matching, verification, estimate support, or user-facing explanation generation.
AI-SC-004: FORBIDDEN — Use any AI component to approve repairs, reject repairs, authorize purchases, determine liability, or make autonomous repair decisions on behalf of the user.
AI-SC-005: FORBIDDEN — Send receipt images, estimate files, OCR text, extracted parts, or diagnostic lookup content to an external AI inference service for core workflow execution.
AI-SC-006: FORBIDDEN — Replace deterministic matching or comparison logic with embedding-based semantic matching, probabilistic ranking, or non-deterministic model inference.
AI-SC-007: PERMITTED — Use OCR confidence values produced by Apple Vision only as deterministic review signals or UI indicators and not as autonomous domain decisions.
AI-SC-008: BOUNDARY — Any future use of model inference beyond Apple Vision OCR requires an explicit human-approved requirements revision before implementation or runtime activation.
AI-SC-009: BOUNDARY — Any feature that would generate repair advice, diagnosis narratives, negotiation language, or recommendation text from an AI model requires explicit human approval and is out of current scope.
AI-SC-010: FORBIDDEN — Represent estimate-support outputs as certain diagnoses or guaranteed repair recommendations when they are derived from deterministic reference mappings.

## data_handling_policies
DHP-001: Captured receipt or estimate images — Store locally within the app sandbox on-device only for active or saved sessions — Access limited to the current device user through the app and to app-internal processing layers — Retention duration for persisted sessions is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-002: Imported photo-library images — Copy or reference locally for on-device processing only — Access limited to the app after user-granted photo permission and the current device user through the UI — Retention after processing is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-003: Imported files from the Files picker — Store or stage locally in the app sandbox for on-device processing only — Access limited to the app after user-initiated import and the current device user through the UI — Retention after processing is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-004: OCR text output — Store locally only as part of the processing session and never require external AI transmission for core workflows — Access limited to review, traceability, and deterministic processing layers — Retain until session deletion or local purge policy, which is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-005: Normalized text and extracted line items — Store locally as deterministic intermediate artifacts associated with a session — Access limited to review, verification, and estimate-support features — Retain until session deletion or local purge policy, which is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-006: User-corrected extracted values — Store locally as user-authored overrides separate from raw OCR output — Access limited to the current device user and deterministic recomputation logic — Retain with the associated session until deletion.
DHP-007: Verification results and comparison rationale — Store locally on-device-first as session outputs — Access limited to the current device user through results screens and app-internal persistence layers — Retain until deleted by the user or by a local retention policy that is [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-008: OBD diagnostic code dataset — Store locally as a read-only bundled or locally installed reference dataset — Access limited to diagnostic lookup and estimate-support logic — Retain until replaced by an app update or dataset refresh process.
DHP-009: Symptom-to-component mapping dataset — Store locally as a read-only reference dataset derived from complaint records — Access limited to estimate-support and lookup features — Retain until replaced by an app update or dataset refresh process.
DHP-010: Diagnostic code reference dataset — Store locally as a read-only reference dataset containing definitions and metadata — Access limited to diagnostic lookup and estimate-support features — Retain until replaced by an app update or dataset refresh process.
DHP-011: Market price observation data derived from public listings — Store locally on-device-first for deterministic price comparison if local persistence is used — Access limited to the verification engine and result-display features — Acquisition method, refresh cadence, provenance format, and retention policy are [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-012: Camera, photo, and file-access permissions — Request through standard iOS permission flows only when initiated by the user — Access limited to the specific ingestion action selected by the user — Retain no permission-derived content beyond imported assets or locally saved sessions.
DHP-013: Telemetry, analytics, and crash diagnostics — Collection scope is [UNSPECIFIED - NEEDS CLARIFICATION] — If collected, access shall exclude raw receipt images, raw OCR text, extracted pricing data, and diagnostic content by default unless separately approved — Retention policy is [UNSPECIFIED - NEEDS CLARIFICATION].

## interface_specifications
### user_interface_requirements
UI-001: Home screen — Present clearly separated entry points for receipt verification and estimate support — Interaction model: tap-based workflow selection.
UI-002: Capture and import screen — Provide camera capture, photo-library import, and file import actions for receipts and estimates — Interaction model: user-initiated system pickers and capture controls.
UI-003: Workflow context selector — Require or confirm whether the current session is receipt verification or estimate support before downstream interpretation — Interaction model: explicit user selection when the document type is not already established.
UI-004: OCR review screen — Display the ingested document alongside recognized text and parsed line items — Interaction model: review, confirm, and correction before continuing.
UI-005: Extracted parts review screen — Show candidate part names, quantities, prices, and source text mappings — Interaction model: list-based review with field-level correction and confirmation.
UI-006: Receipt verification results screen — Show per-part match outcomes, price comparison details, flags, and an overall summary — Interaction model: summary list with drill-down detail views.
UI-007: Part result detail screen — Show source text, normalized representation, matched canonical representation, comparison basis, and deterministic rationale — Interaction model: drill-down inspection from the results list.
UI-008: Diagnostic lookup screen — Allow direct lookup of OBD codes and supported symptoms without document ingestion — Interaction model: search, selection, and detail display.
UI-009: Estimate support screen — Display estimate line items with related diagnostic codes, component mappings, and supporting reference data — Interaction model: compare-and-review workflow scoped to estimate interpretation.
UI-010: Empty, partial, and error state views — Explain extraction failure, unmatched parts, insufficient market data, or unsupported lookup conditions — Interaction model: retry, edit, or return actions.

### external_api_integration_requirements
API-001: Apple Vision OCR framework — App-to-framework integration — Data contract: input is a locally available image or rendered document page and output is recognized text, text regions, and any Vision-provided OCR confidence metadata.
API-002: iPhone camera integration — App-to-device integration — Data contract: input is a user-initiated capture request and output is one or more locally available still images for OCR processing.
API-003: iOS photo library picker integration — App-to-device integration — Data contract: input is a user-selected image asset and output is a locally available image copy or reference for OCR processing.
API-004: iOS Files picker integration — App-to-device integration — Data contract: input is a user-selected file URL and output is a locally accessible file or rendered page content for OCR processing.
API-005: Local dataset loader integration — App-internal integration — Data contract: input is versioned local datasets for OBD codes, symptom mappings, diagnostic references, and any locally available market-price observations, and output is queryable deterministic records.
API-006: Market price observation ingestion integration — [UNSPECIFIED - NEEDS CLARIFICATION] — Data contract: the app requires deterministic structured public-listing observations for price comparison, but the source, update mechanism, and transport contract are not specified in the prompt.
API-007: External AI inference integration — Outbound integration prohibited for core workflows — Data contract: no external AI inference contract is permitted for OCR, extraction, matching, verification, or estimate-support reasoning.

### data_input_methods
INPUT-001: Camera capture — Receipt or estimate image data — Validation rules: require camera permission, successful image capture, and a locally readable image asset.
INPUT-002: Photo-library import — Receipt or estimate image data — Validation rules: require photo permission where applicable, successful user selection, and a locally readable image asset.
INPUT-003: File import — Receipt or estimate file data — Validation rules: require successful user selection, locally readable content, and conversion into an OCR-processable representation; supported file types are [UNSPECIFIED - NEEDS CLARIFICATION].
INPUT-004: Workflow selection — Receipt verification or estimate support indicator — Validation rules: require one valid workflow value before deterministic interpretation begins.
INPUT-005: Manual field correction — Part names, prices, quantities, and related parsed fields — Validation rules: require type-valid values, parseable numeric fields where applicable, and explicit user confirmation before recomputation.
INPUT-006: OBD code lookup entry — Diagnostic code string — Validation rules: require a supported code format or exact local dataset match before returning lookup results.
INPUT-007: Symptom lookup selection — Supported symptom signal from the local symptom vocabulary — Validation rules: require selection from or normalization into the supported local symptom set.

### internal_data_models
DM-001: VerificationSession — Fields: session_id, workflow_type, document_references, created_at, updated_at, pipeline_stage, and dataset_version_references — Interface role: orchestration and optional local persistence of a single processing session.
DM-002: SourceDocument — Fields: document_id, source_type, source_reference, user-selected workflow context, page_count, and original filename or asset metadata where available — Interface role: handoff from ingestion to OCR.
DM-003: OCRResult — Fields: document_id, page_id, raw_text_blocks, text_regions, and OCR confidence metadata if available — Interface role: handoff from OCR to normalization.
DM-004: NormalizedDocument — Fields: document_id, normalized_text, normalized numeric values, normalized currency values, and normalized line representations — Interface role: handoff from normalization to extraction.
DM-005: ExtractedLineItem — Fields: line_item_id, source_text_span, item_label, candidate_part_name, quantity, unit_price, total_price, and edit_state — Interface role: handoff from extraction and review to verification or estimate-support logic.
DM-006: PartMatchRecord — Fields: line_item_id, canonical_part_representation, match_status, match_method, and traceability metadata — Interface role: handoff from matching to verification.
DM-007: MarketPriceObservationSet — Fields: canonical_part_representation, currency, observed_prices, aggregation_basis, provenance_references, and dataset_timestamp or version — Interface role: deterministic comparison input for receipt verification.
DM-008: VerificationResult — Fields: line_item_id, match_status, comparison_basis, expected_price_metric_or_range, observed_document_price, deviation_measure, result_flags, and rationale — Interface role: handoff from verification logic to UI.
DM-009: DiagnosticCodeRecord — Fields: code, standardized_definition, metadata, and related_systems_or_components where available — Interface role: lookup and estimate-support reference record.
DM-010: SymptomSignalRecord — Fields: symptom_id, symptom_label, mapped_systems_or_components, and complaint-derived metadata where available — Interface role: lookup and estimate-support reference record.
DM-011: EstimateSupportResult — Fields: estimate_line_item_reference, related_diagnostic_codes, related_symptom_signals, related_systems_or_components, and deterministic rationale — Interface role: handoff from estimate-support logic to UI.

## non_functional_requirements
NFR-001: The app shall be implemented as an on-device-first native iPhone application.
NFR-002: OCR shall execute entirely on-device using Apple Vision.
NFR-003: All downstream processing after OCR shall remain deterministic and non-LLM.
NFR-004: The architecture shall preserve separate layers for UI, orchestration, OCR processing, domain verification logic, and internal datasets.
NFR-005: The architecture shall preserve separate pipeline stages for OCR, normalization, extraction, matching, comparison, and result generation.
NFR-006: The same input document, the same user edits, and the same dataset versions shall produce the same output.
NFR-007: Core workflows shall not require network connectivity once required local datasets are available on the device.
NFR-008: The system shall preserve traceability from displayed outputs back to source text and deterministic processing decisions.
NFR-009: The app shall use privacy-preserving defaults by keeping core document processing local to the device.
NFR-010: Dataset versioning shall be available to tie outputs to the exact reference data used during deterministic processing.

## ui_ux_specification
UX-001: The first-run and home experience shall make receipt verification and estimate support appear as distinct primary actions.
UX-002: The ingestion flow shall minimize steps between capture or import and OCR review.
UX-003: Review screens shall show source document context together with extracted structured fields so the user can validate parsing decisions.
UX-004: Verification results shall use clear user-visible statuses for matched, flagged, unmatched, and insufficient-data outcomes.
UX-005: Estimate-support views shall present outputs as interpretive reference support and shall not present them as certain diagnoses or repair commands.
UX-006: Diagnostic lookup shall support both direct OBD-code lookup and supported symptom-based lookup within the same feature area.
UX-007: Error and partial-result states shall provide deterministic reasons and clear next-step actions such as retry, recapture, re-import, or edit.
UX-008: Permission prompts for camera, photo-library, and file access shall occur only in direct response to a user-initiated action.

## acceptance_criteria
AC-001: Given an iPhone with network connectivity disabled, when a user captures a repair receipt and starts receipt verification, then the app shall run OCR with Apple Vision on-device and shall produce a reviewable extraction result without invoking any external AI service.
AC-002: Given a user imports an estimate document, when OCR and deterministic extraction complete, then the app shall present extracted fields for review before final estimate-support output is shown.
AC-003: Given a receipt with a recognizable part description and price, when the user confirms the extracted fields, then the app shall produce a per-part verification result and an overall receipt verification summary.
AC-004: Given a document containing inconsistent part naming or abbreviations, when deterministic normalization and matching run, then the app shall either map the item to a canonical part representation or return an unmatched state with traceable rationale.
AC-005: Given a user enters a valid OBD code, when lookup is performed, then the app shall return the standardized code definition and available metadata from the local datasets.
AC-006: Given a user selects a supported symptom signal, when symptom lookup is performed, then the app shall return the mapped systems or components from the local symptom-to-component dataset.
AC-007: Given the same source document, the same user corrections, and the same dataset versions, when the workflow is re-run, then the app shall return the same deterministic outputs.
AC-008: Given a user edits an extracted part name, quantity, or price, when results are recomputed, then the recomputed outputs shall reflect the edited values while preserving traceability to the original OCR text.
AC-009: Given a document with no extractable parts or no available comparison basis, when processing completes, then the app shall display a deterministic partial-result or failure state with next-step guidance.
AC-010: Given runtime inspection of the shipped workflow, when receipt verification and estimate support are executed, then no LLM, generative AI, or external AI-inference call shall be observed in the core processing path.
AC-011: Given the user selects estimate support rather than receipt verification, when results are displayed, then the UI shall show diagnostic lookup and mapping outputs and shall not show receipt price-verification summary language as the primary result mode.

## assumptions_and_open_questions
AQ-001: The current scope is assumed to target iPhone devices only; iPad, macOS, watchOS, and CarPlay support are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-002: Supported import formats are assumed to include common image formats; PDF support, multi-page document handling, and exact file-type constraints are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-003: The source, licensing, update cadence, validation process, and local packaging method for market-price observations derived from public listings are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-004: Session history, export, sharing, backup, and explicit deletion UX are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-005: User accounts, cloud sync, backend services, and cross-device synchronization are [UNSPECIFIED - NEEDS CLARIFICATION] and therefore excluded from the current baseline requirements.
AQ-006: Vehicle-specific inputs such as VIN, make, model, and year are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-007: Thresholds for price deviation categories, flagged states, and insufficient-data rules are [UNSPECIFIED - NEEDS CLARIFICATION].
AQ-008: The complete field schema of the independently constructed diagnostic reference dataset is [UNSPECIFIED - NEEDS CLARIFICATION] beyond definitions and related metadata.
AQ-009: Accessibility targets, localization requirements, and explicit performance SLAs are [UNSPECIFIED - NEEDS CLARIFICATION].