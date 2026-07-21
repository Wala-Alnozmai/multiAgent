# Architecture Document

## Metadata
- System Name: PartGuard
- Version: 1.0
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-05-30

## 1. component_diagram

### Selected Native Stack
- Platform: Native iPhone app only.
- Language and UI: Swift 6, SwiftUI, NavigationStack, Observation-based view state.
- Concurrency: Swift async/await with actor-isolated coordinators for session mutation.
- OCR: Apple Vision `VNRecognizeTextRequest` only.
- Local storage: App sandbox file store for session artifacts; bundled read-only datasets in app resources.
- File and media access: AVFoundation camera capture, PhotosUI photo import, UIDocumentPicker-based file import.
- Deterministic rule execution: Pure Swift domain services with no model runtime dependencies after OCR.

```mermaid
flowchart LR
    AppShellUI --> SessionCoordinator
    AppShellUI --> DirectLookupCoordinator
    IngestionFlowUI --> PermissionAndPickerGateway
    PermissionAndPickerGateway --> DocumentRenderGateway
    DocumentRenderGateway --> VisionOCRService
    VisionOCRService --> NormalizationEngine
    NormalizationEngine --> ExtractionEngine
    ExtractionEngine --> ReviewOverrideEngine
    ReviewOverrideEngine --> SessionCoordinator
    SessionCoordinator --> PartMatchingEngine
    PartMatchingEngine --> MarketPriceComparisonEngine
    MarketPriceComparisonEngine --> VerificationResultAssembler
    SessionCoordinator --> DiagnosticReferenceEngine
    DiagnosticReferenceEngine --> EstimateSupportAssembler
    SessionCoordinator --> SessionArtifactRepository
    DirectLookupCoordinator --> DiagnosticReferenceEngine
    DiagnosticReferenceEngine --> LocalDatasetRegistry
    MarketPriceComparisonEngine --> LocalDatasetRegistry
```

### Component: AppShellUI
- Responsibility: Host the home experience, root navigation, and workflow entry points that keep receipt verification, estimate support, and direct lookup visibly distinct.
- Inputs: User taps, persisted app launch state, feature availability from CapabilityPolicy.
- Outputs: Workflow start intents, direct lookup intents, screen navigation events.
- Dependencies: SessionCoordinator, DirectLookupCoordinator, CapabilityPolicy.
- Traces To: FR-001, FR-017, FR-030, UI-001, UI-008, UX-001, UX-006, NFR-001.

### Component: IngestionFlowUI
- Responsibility: Present capture and import actions and collect explicit workflow context before OCR begins.
- Inputs: User-selected workflow, capture or import action, permission state, selected assets or files.
- Outputs: Ingestion requests, workflow confirmation, retry or cancel actions.
- Dependencies: SessionCoordinator, PermissionAndPickerGateway, CapabilityPolicy.
- Traces To: FR-002, FR-003, FR-004, FR-005, UI-002, UI-003, INPUT-001, INPUT-002, INPUT-003, INPUT-004, UX-002, UX-008.

### Component: ReviewFlowUI
- Responsibility: Show the source document, OCR text, parsed line items, and editable fields before downstream outputs are finalized.
- Inputs: OCRResult, NormalizedDocument, ExtractedLineItem records, OCR confidence indicators, user edits.
- Outputs: Confirmed field corrections, recompute requests, edit rejections, continue actions.
- Dependencies: SessionCoordinator, ReviewOverrideEngine.
- Traces To: FR-010, FR-011, FR-012, FR-028, UI-004, UI-005, INPUT-005, UX-003.

### Component: VerificationResultsUI
- Responsibility: Present receipt verification summaries, per-part outcomes, drill-down details, and deterministic failure or partial-result views.
- Inputs: VerificationResult records, receipt-level summary, failure states, traceability artifacts.
- Outputs: Detail navigation events, retry actions, return-to-review actions.
- Dependencies: SessionCoordinator, CapabilityPolicy.
- Traces To: FR-015, FR-016, FR-017, FR-028, FR-029, UI-006, UI-007, UI-010, UX-004, UX-007.

### Component: EstimateSupportUI
- Responsibility: Present estimate line items together with diagnostic references, component mappings, and interpretive support language that remains non-diagnostic and non-autonomous.
- Inputs: EstimateSupportResult records, estimate line items, reference mappings, failure states.
- Outputs: Detail navigation events, retry actions, return-to-review actions.
- Dependencies: SessionCoordinator, CapabilityPolicy.
- Traces To: FR-017, FR-022, FR-023, FR-024, FR-029, UI-009, UI-010, UX-005, UX-007.

### Component: DiagnosticLookupUI
- Responsibility: Support direct OBD-code lookup and symptom-based lookup without requiring document ingestion.
- Inputs: User-entered code query, selected symptom signal, lookup results, unsupported lookup states.
- Outputs: Lookup requests, selection events, retry or clear actions.
- Dependencies: DirectLookupCoordinator, CapabilityPolicy.
- Traces To: FR-018, FR-019, FR-020, FR-021, FR-030, UI-008, INPUT-006, INPUT-007, UX-006.

### Component: SessionCoordinator
- Responsibility: Create and mutate a single active VerificationSession, enforce stage ordering, and orchestrate deterministic recomputation across the document-driven workflows.
- Inputs: Workflow start intents, source documents, OCR artifacts, user overrides, dataset version references.
- Outputs: Stage transitions, persisted artifacts, verification outputs, estimate-support outputs, deterministic failure states.
- Dependencies: CapabilityPolicy, DocumentRenderGateway, VisionOCRService, NormalizationEngine, ExtractionEngine, ReviewOverrideEngine, PartMatchingEngine, MarketPriceComparisonEngine, VerificationResultAssembler, DiagnosticReferenceEngine, EstimateSupportAssembler, SessionArtifactRepository, LocalDatasetRegistry.
- Traces To: FR-001, FR-005, FR-010, FR-012, FR-017, FR-025, FR-026, FR-027, FR-028, FR-029, FR-031, DM-001, NFR-004, NFR-005, NFR-006, NFR-008, NFR-010.

### Component: DirectLookupCoordinator
- Responsibility: Execute direct diagnostic lookup flows outside document ingestion while using the same deterministic reference layer and policy rules as estimate support.
- Inputs: OBD code queries, symptom queries, dataset versions, lookup retry intents.
- Outputs: DiagnosticCodeRecord and SymptomSignalRecord views, deterministic unsupported states.
- Dependencies: CapabilityPolicy, DiagnosticReferenceEngine, LocalDatasetRegistry.
- Traces To: FR-018, FR-019, FR-020, FR-021, FR-030, FR-031, FR-032, NFR-003, NFR-007, NFR-010.

### Component: CapabilityPolicy
- Responsibility: Centralize workflow policy checks, feature gating, and language constraints so the app only exposes approved deterministic capabilities.
- Inputs: Requested operation, workflow type, build-time configuration, dataset readiness state.
- Outputs: Allow or deny decisions, disabled-feature reasons, UI wording constraints.
- Dependencies: None.
- Traces To: FR-017, FR-022, FR-027, NFR-003, NFR-009, UX-005.

### Component: PermissionAndPickerGateway
- Responsibility: Wrap iOS camera, photo-library, and file-picker access so permissions are requested only on explicit user action and returned assets remain local.
- Inputs: Capture or import commands, current OS permission status, picker selections.
- Outputs: Local image or file references, permission-denied states, cancel states.
- Dependencies: AVFoundation, PhotosUI, UIKit document picker APIs.
- Traces To: FR-002, FR-003, FR-004, API-002, API-003, API-004, INPUT-001, INPUT-002, INPUT-003, DHP-012, UX-008.

### Component: DocumentRenderGateway
- Responsibility: Convert captured or imported documents into OCR-processable page images while preserving a traceable link to the original local asset.
- Inputs: SourceDocument references from camera, photo library, or file import.
- Outputs: Rendered page images, page metadata, unsupported-format errors.
- Dependencies: ImageIO, UIKit image decoding, optional PDF renderer seam behind a protocol.
- Traces To: FR-002, FR-003, FR-004, FR-025, API-002, API-003, API-004, DM-002, NFR-007.

### Component: VisionOCRService
- Responsibility: Run Apple Vision OCR on local page images and emit OCRResult artifacts with text regions and confidence metadata.
- Inputs: Rendered page images, OCR execution options.
- Outputs: OCRResult records per page.
- Dependencies: Apple Vision framework.
- Traces To: FR-006, FR-025, FR-031, API-001, DM-003, NFR-002, AC-001.

### Component: NormalizationEngine
- Responsibility: Apply deterministic text, numeric, currency, abbreviation, and part-token normalization rules to OCR output.
- Inputs: OCRResult records, rule tables, canonical abbreviation dictionaries.
- Outputs: NormalizedDocument records.
- Dependencies: None beyond Foundation utilities and rule configuration files.
- Traces To: FR-007, FR-025, FR-027, FR-028, DM-004, NFR-003, NFR-005, NFR-006.

### Component: ExtractionEngine
- Responsibility: Parse normalized document content into deterministic structured fields and candidate line items with traceable source spans.
- Inputs: NormalizedDocument, parsing rules, currency and line-token patterns.
- Outputs: ExtractedLineItem records and parsed document fields.
- Dependencies: None beyond deterministic parser helpers.
- Traces To: FR-008, FR-009, FR-025, FR-027, FR-028, DM-005, NFR-003, NFR-005, AC-002.

### Component: ReviewOverrideEngine
- Responsibility: Store user-confirmed edits separately from raw OCR artifacts and generate deterministic recomputation inputs without mutating the original OCR text.
- Inputs: ExtractedLineItem records, explicit user corrections, original OCRResult and NormalizedDocument references.
- Outputs: User override records, recompute-ready line item set, edit audit metadata.
- Dependencies: SessionArtifactRepository.
- Traces To: FR-010, FR-011, FR-012, FR-028, DM-005, NFR-006, NFR-008, AC-008.

### Component: PartMatchingEngine
- Responsibility: Map extracted part references to canonical part representations through deterministic normalization and rule-based matching only.
- Inputs: Confirmed ExtractedLineItem records, canonical part dictionaries, normalization rules.
- Outputs: PartMatchRecord records.
- Dependencies: LocalDatasetRegistry.
- Traces To: FR-013, FR-025, FR-027, DM-006, NFR-003, NFR-006, AC-004.

### Component: MarketPriceComparisonEngine
- Responsibility: Compare matched parts against locally available observed market price datasets using deterministic comparison rules and emit comparison evidence.
- Inputs: PartMatchRecord records, confirmed document prices, MarketPriceObservationSet records, threshold configuration.
- Outputs: Comparison basis records, deviation measures, insufficient-data flags.
- Dependencies: LocalDatasetRegistry.
- Traces To: FR-014, FR-015, FR-016, FR-025, FR-027, FR-029, DM-007, NFR-003, NFR-006.

### Component: VerificationResultAssembler
- Responsibility: Convert matching and price-comparison outputs into per-part verification results and an overall receipt summary with deterministic rationale.
- Inputs: ExtractedLineItem records, PartMatchRecord records, comparison outputs, failure markers.
- Outputs: VerificationResult records, receipt-level aggregate summary.
- Dependencies: CapabilityPolicy.
- Traces To: FR-015, FR-016, FR-017, FR-028, FR-029, DM-008, NFR-003, NFR-008, AC-003, AC-009.

### Component: DiagnosticReferenceEngine
- Responsibility: Query local OBD, diagnostic-reference, and symptom-mapping datasets and return deterministic cross-references for lookup and estimate support.
- Inputs: OBD code queries, symptom queries, estimate line item labels, dataset version references.
- Outputs: DiagnosticCodeRecord records, SymptomSignalRecord records, related systems or components, rationale fragments.
- Dependencies: LocalDatasetRegistry.
- Traces To: FR-018, FR-019, FR-020, FR-021, FR-022, FR-023, FR-030, FR-031, FR-032, DM-009, DM-010, NFR-003, NFR-007.

### Component: EstimateSupportAssembler
- Responsibility: Produce estimate-support outputs that attach diagnostic references to estimate line items without escalating into diagnosis certainty or repair recommendation.
- Inputs: Confirmed ExtractedLineItem records, DiagnosticCodeRecord records, SymptomSignalRecord records, reference relation rules.
- Outputs: EstimateSupportResult records, partial-result states, deterministic rationale.
- Dependencies: CapabilityPolicy, DiagnosticReferenceEngine.
- Traces To: FR-017, FR-022, FR-023, FR-024, FR-027, FR-028, FR-029, DM-011, NFR-003, UX-005, AC-011.

### Component: SessionArtifactRepository
- Responsibility: Persist per-session source documents, stage outputs, user overrides, and result artifacts in separate traceable files within the app sandbox.
- Inputs: VerificationSession metadata, SourceDocument files, OCRResult, NormalizedDocument, ExtractedLineItem records, user overrides, results.
- Outputs: Session manifests, stage artifact files, dataset-version references, restored session artifacts.
- Dependencies: FileManager, Codable serialization.
- Traces To: FR-012, FR-025, FR-028, FR-031, DHP-001, DHP-002, DHP-003, DHP-004, DHP-005, DHP-006, DHP-007, DM-001, NFR-008, NFR-009, NFR-010.

### Component: LocalDatasetRegistry
- Responsibility: Load bundled or locally installed read-only datasets, expose dataset versions, and serve deterministic queries for diagnostics, matching dictionaries, and market price observations.
- Inputs: App bundle resources, optional sandbox dataset overrides, dataset selection requests.
- Outputs: Queryable dataset handles, dataset version metadata, missing-dataset errors.
- Dependencies: FileManager, JSONDecoder, resource bundle access.
- Traces To: FR-018, FR-019, FR-020, FR-021, FR-023, FR-031, FR-032, API-005, DHP-008, DHP-009, DHP-010, DHP-011, NFR-007, NFR-010.

## 2. data_flow_spec

### Flow: Workflow Session Initialization
- Source: AppShellUI.
- Destination: SessionCoordinator.
- Data: `VerificationSession` seed containing `session_id`, `workflow_type`, `created_at`, `pipeline_stage = initiated`, and empty `dataset_version_references`.
- Trigger: User taps receipt verification or estimate support and confirms the selected workflow context.
- Traces To: FR-001, FR-005, FR-017, DM-001, INPUT-004, UI-001, UI-003, DHP-012.

### Flow: Document Capture and Import
- Source: IngestionFlowUI through PermissionAndPickerGateway.
- Destination: DocumentRenderGateway and SessionArtifactRepository.
- Data: `SourceDocument` with `source_type`, `source_reference`, workflow context, filename or asset metadata, and locally staged original content.
- Trigger: User completes camera capture, photo-library import, or file import.
- Traces To: FR-002, FR-003, FR-004, FR-025, API-002, API-003, API-004, DM-002, INPUT-001, INPUT-002, INPUT-003, DHP-001, DHP-002, DHP-003, DHP-012.

### Flow: On-Device OCR Execution
- Source: DocumentRenderGateway.
- Destination: VisionOCRService and SessionArtifactRepository.
- Data: Rendered document page images in, `OCRResult` out with `raw_text_blocks`, `text_regions`, and Vision-provided confidence metadata.
- Trigger: A valid `SourceDocument` has been staged locally and workflow context is already set.
- Traces To: FR-005, FR-006, FR-025, FR-031, API-001, DM-003, DHP-004.

### Flow: Deterministic Normalization and Extraction
- Source: SessionCoordinator.
- Destination: NormalizationEngine, then ExtractionEngine, then SessionArtifactRepository.
- Data: `OCRResult` in, `NormalizedDocument` intermediate, `ExtractedLineItem[]` and parsed document fields out.
- Trigger: OCR completes successfully for at least one document page.
- Traces To: FR-007, FR-008, FR-009, FR-025, FR-027, FR-028, DM-004, DM-005, DHP-004, DHP-005.

### Flow: Review, Correction, and Deterministic Recompute
- Source: ReviewFlowUI.
- Destination: ReviewOverrideEngine and SessionCoordinator.
- Data: Original OCR artifacts, extracted fields, explicit user corrections, confirmed line-item set, audit trail linking corrected values back to source spans.
- Trigger: User confirms extracted data or edits one or more fields that affect downstream processing.
- Traces To: FR-010, FR-011, FR-012, FR-028, INPUT-005, AC-002, AC-008, DHP-004, DHP-005, DHP-006.

### Flow: Receipt Verification Result Generation
- Source: SessionCoordinator.
- Destination: PartMatchingEngine, MarketPriceComparisonEngine, VerificationResultAssembler, then VerificationResultsUI.
- Data: Confirmed `ExtractedLineItem[]`, `PartMatchRecord[]`, `MarketPriceObservationSet`, `VerificationResult[]`, and receipt summary containing flagged, unmatched, or insufficient-data states.
- Trigger: User confirms review for a receipt-verification session.
- Traces To: FR-013, FR-014, FR-015, FR-016, FR-017, FR-025, FR-027, FR-028, FR-029, DM-006, DM-007, DM-008, DHP-005, DHP-007, DHP-011.

### Flow: Estimate Support Result Generation
- Source: SessionCoordinator.
- Destination: DiagnosticReferenceEngine, EstimateSupportAssembler, then EstimateSupportUI.
- Data: Confirmed `ExtractedLineItem[]`, related `DiagnosticCodeRecord[]`, related `SymptomSignalRecord[]`, systems or component mappings, and `EstimateSupportResult[]` with deterministic rationale.
- Trigger: User confirms review for an estimate-support session.
- Traces To: FR-017, FR-022, FR-023, FR-024, FR-025, FR-027, FR-028, FR-029, DM-009, DM-010, DM-011, DHP-005, DHP-008, DHP-009, DHP-010.

### Flow: Direct OBD-Code Lookup
- Source: DiagnosticLookupUI.
- Destination: DirectLookupCoordinator, DiagnosticReferenceEngine, then DiagnosticLookupUI.
- Data: OBD code string in, `DiagnosticCodeRecord` and related metadata out.
- Trigger: User submits a code that passes local format validation.
- Traces To: FR-018, FR-019, FR-030, FR-031, FR-032, INPUT-006, DHP-008, DHP-010.

### Flow: Direct Symptom Lookup
- Source: DiagnosticLookupUI.
- Destination: DirectLookupCoordinator, DiagnosticReferenceEngine, then DiagnosticLookupUI.
- Data: Supported symptom selection in, mapped systems or components plus complaint-derived metadata out.
- Trigger: User selects a supported symptom signal from the local vocabulary.
- Traces To: FR-020, FR-021, FR-030, FR-031, FR-032, INPUT-007, DHP-009, DHP-010.

### Flow: Local Dataset Loading and Version Resolution
- Source: App launch, SessionCoordinator, or DirectLookupCoordinator.
- Destination: LocalDatasetRegistry.
- Data: Bundled or sandbox-installed dataset manifests and read-only records for OBD codes, symptom mappings, diagnostic references, matching dictionaries, and market price observations.
- Trigger: App startup, first query, or session initialization requiring dataset-version capture.
- Traces To: FR-031, FR-032, API-005, DHP-008, DHP-009, DHP-010, DHP-011, NFR-010.

### Flow: Session Artifact Persistence and Restoration
- Source: SessionCoordinator.
- Destination: SessionArtifactRepository.
- Data: `VerificationSession` manifest, source documents, OCR artifacts, normalized artifacts, extracted line items, user overrides, result artifacts, and dataset version references.
- Trigger: Stage completion, explicit save, autosave checkpoint, or local session restoration.
- Traces To: FR-012, FR-025, FR-028, FR-031, DM-001, DHP-001, DHP-002, DHP-003, DHP-004, DHP-005, DHP-006, DHP-007.

### Flow: Deterministic Failure and Partial-Result Rendering
- Source: VerificationResultAssembler, EstimateSupportAssembler, or DirectLookupCoordinator.
- Destination: VerificationResultsUI, EstimateSupportUI, or DiagnosticLookupUI.
- Data: Failure code, missing-data reason, unsupported-lookup reason, and next-step action set such as retry, recapture, re-import, or edit.
- Trigger: No valid parts are extracted, no comparison basis is available, a lookup misses the local datasets, or file rendering is unsupported.
- Traces To: FR-029, UI-010, UX-007, AC-009, DHP-004, DHP-005, DHP-007.

## 3. constraint_map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
|---------------|-----------------|-------------|---------------------|
| AI-SC-001 | PERMITTED — Use Apple Vision on-device only for optical character recognition of receipt and estimate content. | VisionOCRService, CapabilityPolicy | The OCR abstraction exposes only `VNRecognizeTextRequest`; the app ships no alternate OCR engine, no cloud OCR client, and no model runtime beyond Vision for text recognition. |
| AI-SC-002 | PERMITTED — Use deterministic, rule-based normalization, extraction, matching, comparison, lookup, and result-generation logic after OCR. | NormalizationEngine, ExtractionEngine, PartMatchingEngine, MarketPriceComparisonEngine, DiagnosticReferenceEngine, VerificationResultAssembler, EstimateSupportAssembler | All downstream services are pure Swift rule engines driven by static configuration tables and versioned local datasets; there is no stochastic branch, sampling, or learned ranking step. |
| AI-SC-003 | FORBIDDEN — Use any LLM, generative AI model, chatbot, or probabilistic text-generation system in normalization, extraction, matching, verification, estimate support, or user-facing explanation generation. | CapabilityPolicy, SessionCoordinator | The app target excludes AI SDK dependencies and restricts rationale strings to deterministic templates populated from rule outputs and dataset evidence only. |
| AI-SC-004 | FORBIDDEN — Use any AI component to approve repairs, reject repairs, authorize purchases, determine liability, or make autonomous repair decisions on behalf of the user. | CapabilityPolicy, VerificationResultsUI, EstimateSupportUI | Result states are limited to match, flagged, unmatched, insufficient-data, and reference-support outputs; no action-taking commands or approval statuses exist in the domain model or UI. |
| AI-SC-005 | FORBIDDEN — Send receipt images, estimate files, OCR text, extracted parts, or diagnostic lookup content to an external AI inference service for core workflow execution. | PermissionAndPickerGateway, SessionArtifactRepository, CapabilityPolicy | All core artifacts remain in the app sandbox and all workflow services operate on local files and bundled datasets only; the runtime architecture contains no outbound AI inference client. |
| AI-SC-006 | FORBIDDEN — Replace deterministic matching or comparison logic with embedding-based semantic matching, probabilistic ranking, or non-deterministic model inference. | PartMatchingEngine, MarketPriceComparisonEngine, CapabilityPolicy | Matching uses canonicalization tables, exact and rule-based token normalization, and deterministic tie-break rules; pricing uses fixed aggregation formulas over local observations rather than ranked model outputs. |
| AI-SC-007 | PERMITTED — Use OCR confidence values produced by Apple Vision only as deterministic review signals or UI indicators and not as autonomous domain decisions. | VisionOCRService, ReviewFlowUI, SessionCoordinator | Confidence values are stored in `OCRResult` and surfaced as review hints only; no domain decision path branches solely on confidence without explicit user confirmation. |
| AI-SC-008 | BOUNDARY — Any future use of model inference beyond Apple Vision OCR requires an explicit human-approved requirements revision before implementation or runtime activation. | CapabilityPolicy | The architecture reserves no extension point for runtime model activation in the shipped app; any future inference capability must enter through a new module and explicit requirements revision, not a config switch. |
| AI-SC-009 | BOUNDARY — Any feature that would generate repair advice, diagnosis narratives, negotiation language, or recommendation text from an AI model requires explicit human approval and is out of current scope. | CapabilityPolicy, EstimateSupportAssembler, VerificationResultsUI, EstimateSupportUI | User-visible text is assembled from deterministic status labels and evidence fragments; there is no free-form generation path for repair advice or negotiation language. |
| AI-SC-010 | FORBIDDEN — Represent estimate-support outputs as certain diagnoses or guaranteed repair recommendations when they are derived from deterministic reference mappings. | EstimateSupportAssembler, EstimateSupportUI, CapabilityPolicy | Estimate-support models expose `related_diagnostic_codes`, `related_symptom_signals`, and `related_systems_or_components`; UI copy must use reference-support wording and must not emit `confirmed diagnosis` or `recommended repair` states. |

### 3.1 design_decisions_log

- DD-001: Use a native SwiftUI iPhone architecture with NavigationStack and Observation instead of a cross-platform stack. Rationale: The requirements call for a native iPhone app with direct camera, photo-library, file-picker, and Vision integration, making Apple-native frameworks the lowest-risk path for an initial shippable prototype. Traces To: FR-001, FR-002, FR-003, FR-004, NFR-001, API-001, API-002, API-003, API-004.
- DD-002: Model document workflows around a single `SessionCoordinator` and explicit stage artifacts instead of implicit chained view logic. Rationale: The requirements demand separable pipeline stages, deterministic reruns, and traceability across OCR, normalization, extraction, review, matching, comparison, and result generation. Traces To: FR-025, FR-026, FR-028, NFR-004, NFR-005, NFR-006, NFR-008.
- DD-003: Persist session data as per-session sandbox folders with separate files for source documents, OCR output, normalized text, extracted items, user overrides, and results. Rationale: Separate files directly preserve traceability between raw OCR and user-confirmed values and avoid conflating mutable edits with immutable source artifacts. Traces To: FR-012, FR-025, FR-028, DHP-001, DHP-004, DHP-005, DHP-006, DHP-007, NFR-008.
- DD-004: Keep required reference datasets bundled or locally installed as read-only versioned resources exposed through `LocalDatasetRegistry`. Rationale: Core workflows must run offline once datasets are present and outputs must be traceable to the exact dataset versions used. Traces To: FR-018, FR-019, FR-020, FR-021, FR-031, FR-032, DHP-008, DHP-009, DHP-010, NFR-007, NFR-010.
- DD-005: Use pure Swift rule engines for normalization, extraction, matching, comparison, and lookup instead of any statistical or embedding-based approach. Rationale: The AI scope constraints and non-functional requirements require deterministic, non-LLM processing after OCR and repeatable outputs for the same inputs and dataset versions. Traces To: FR-007, FR-008, FR-013, FR-014, FR-027, AI-SC-002, AI-SC-003, AI-SC-006, NFR-003, NFR-006.
- DD-006: Split receipt verification and estimate support into separate result assemblers over shared OCR and extraction stages. Rationale: The workflows share ingestion and review but must diverge in processing behavior, result language, and final outputs. Traces To: FR-017, FR-022, FR-023, FR-024, UI-006, UI-009, UX-005, AC-011.
- DD-007: Treat market price observations as a local dataset seam consumed by the app, not as an in-app network ingestion workflow. Rationale: The requirements need deterministic price comparison but leave source, refresh, transport, and retention unspecified, so the app architecture should only read versioned local observations and leave acquisition outside the runtime scope. Traces To: FR-014, API-006, DHP-011, AQ-003.
- DD-008: Keep direct diagnostic lookup as a parallel feature path through `DirectLookupCoordinator` rather than forcing every lookup through a document session. Rationale: Direct lookup is an explicit requirement and should remain usable offline without document ingestion overhead. Traces To: FR-018, FR-019, FR-020, FR-021, FR-030, FR-031, UI-008, UX-006.
- DD-009: Introduce `CapabilityPolicy` as a first-class architectural component. Rationale: The app must enforce AI-scope boundaries, forbid autonomous decisioning, and constrain estimate-support language at both orchestration and UI layers instead of relying on developer convention alone. Traces To: FR-022, FR-027, AI-SC-003, AI-SC-004, AI-SC-008, AI-SC-009, AI-SC-010.
- DD-010: Add a document-rendering seam with image support as the guaranteed baseline and file-render adapters as pluggable extensions. Rationale: File import is required, but exact supported file types, PDF handling, and multi-page behavior are unspecified, so the architecture needs an extension seam without inventing unsupported runtime behavior. Traces To: FR-004, API-004, INPUT-003, AQ-002.

### 3.2 data_handling_enforcement

| Policy ID | Enforced By | Implementation Note |
|-----------|-------------|---------------------|
| DHP-001 | SessionArtifactRepository | Captured images are written only under `Application Support/Sessions/<session_id>/source/` in the app sandbox; retention remains a manual-delete or future-policy placeholder because the requirement leaves it unspecified. |
| DHP-002 | PermissionAndPickerGateway, SessionArtifactRepository | Photo-library assets are copied or security-scoped only long enough to create a local session artifact; subsequent processing reads the local sandbox copy. |
| DHP-003 | PermissionAndPickerGateway, DocumentRenderGateway, SessionArtifactRepository | Files selected from the Files picker are staged locally under the session folder before rendering; original external URLs are not used as the durable processing source. |
| DHP-004 | SessionArtifactRepository | OCR text is stored as `ocr_result.json` inside the session folder and is never routed to external inference services. |
| DHP-005 | SessionArtifactRepository | Normalized text and extracted line items are persisted as separate deterministic artifacts such as `normalized_document.json` and `extracted_line_items.json`. |
| DHP-006 | ReviewOverrideEngine, SessionArtifactRepository | User edits are persisted to `user_overrides.json` separately from raw OCR and original extraction output. |
| DHP-007 | SessionArtifactRepository | Verification or estimate-support outputs are stored as result artifacts in the session folder and deleted only through explicit user deletion or a future approved retention policy. |
| DHP-008 | LocalDatasetRegistry | The OBD dataset is shipped as a read-only versioned resource under `Resources/Datasets/obd_codes/` or a signed local override location. |
| DHP-009 | LocalDatasetRegistry | The symptom-to-component mapping dataset is shipped as a read-only versioned resource under `Resources/Datasets/symptoms/`. |
| DHP-010 | LocalDatasetRegistry | The diagnostic reference dataset is shipped as a read-only versioned resource under `Resources/Datasets/diagnostic_reference/`. |
| DHP-011 | LocalDatasetRegistry, MarketPriceComparisonEngine | Market price observations are consumed from a local read-only dataset under `Resources/Datasets/market_prices/` or a future installed dataset location; acquisition and refresh remain out-of-scope seams. |
| DHP-012 | PermissionAndPickerGateway | Permissions are requested only when the user taps a capture or import action; the app persists only OS authorization status indirectly through the OS, not permission-derived content. |
| DHP-013 | CapabilityPolicy | The baseline architecture includes no telemetry pipeline; if telemetry is later approved, it must be implemented as a separate no-content `TelemetrySink` seam that excludes raw images, OCR text, pricing data, and diagnostic content by default. |

## project_scaffold_blueprint

```text
PartGuard/
  PartGuardApp/
    App/
      PartGuardApp.swift
      AppEnvironment.swift
      AppRoutes.swift
    Features/
      Home/
      Ingestion/
      Review/
      Verification/
      EstimateSupport/
      DiagnosticLookup/
      SharedUI/
    Application/
      Coordinators/
        SessionCoordinator.swift
        DirectLookupCoordinator.swift
      Policies/
        CapabilityPolicy.swift
      UseCases/
        StartSessionUseCase.swift
        RunOCRUseCase.swift
        RecomputeResultsUseCase.swift
    Domain/
      Models/
        VerificationSession.swift
        SourceDocument.swift
        OCRResult.swift
        NormalizedDocument.swift
        ExtractedLineItem.swift
        PartMatchRecord.swift
        MarketPriceObservationSet.swift
        VerificationResult.swift
        DiagnosticCodeRecord.swift
        SymptomSignalRecord.swift
        EstimateSupportResult.swift
      Pipeline/
        Normalization/
        Extraction/
        Matching/
        Pricing/
        Diagnostics/
        ResultAssembly/
      Rules/
        NormalizationRules.json
        PartAliases.json
        ComparisonThresholds.placeholder.json
    Infrastructure/
      OCR/
        VisionOCRService.swift
      Ingestion/
        PermissionAndPickerGateway.swift
        DocumentRenderGateway.swift
      Persistence/
        SessionArtifactRepository.swift
      Datasets/
        LocalDatasetRegistry.swift
        DatasetManifest.swift
      Utilities/
        FileStore.swift
        JSONStore.swift
    Resources/
      Datasets/
        obd_codes/
          manifest.json
          records.json
        symptoms/
          manifest.json
          records.json
        diagnostic_reference/
          manifest.json
          records.json
        market_prices/
          manifest.json
          records.json
    PreviewContent/
  PartGuardTests/
    DomainTests/
    PipelineTests/
    ApplicationTests/
  artifacts/
    requirements_spec.md
    architecture.md
```

## module_boundaries

| Layer or Module | Owns | May Depend On | Must Not Depend On |
|-----------------|------|---------------|--------------------|
| Features | SwiftUI screens, view state, navigation, user interaction handling | Application, Domain models | Infrastructure concrete implementations except through injected environment objects |
| Application | Coordinators, use cases, workflow policies, stage ordering | Domain, Infrastructure protocols, resource version metadata | SwiftUI view code, direct dataset file parsing in screens |
| Domain | Models, deterministic rule engines, comparison formulas, lookup rules | Foundation only | UI frameworks, Vision, picker APIs, file-system concerns |
| Infrastructure | Vision OCR, pickers, rendering, persistence, dataset loading | Domain models, Foundation, Apple frameworks | SwiftUI feature state or workflow-specific UI decisions |
| Resources | Bundled datasets and static rule configuration | None | Runtime logic |

## state_management_strategy

- Use one active `VerificationSession` per document-driven workflow and treat it as the single source of truth for stage progression.
- Represent pipeline progress with an explicit `pipeline_stage` enum such as `initiated`, `ingested`, `ocr_complete`, `normalized`, `extracted`, `review_confirmed`, `verified`, `estimate_supported`, and `partial_or_failed`.
- Keep stage artifacts immutable after write; recomputation always reads original OCR artifacts plus the latest user overrides to ensure repeatability.
- Back each feature screen with an Observation-based view model that subscribes to coordinator-published state rather than duplicating domain models.
- Route all user edits through `ReviewOverrideEngine` so UI state never mutates raw OCR artifacts in place.

## persistence_strategy

- Session storage root: app sandbox `Application Support/Sessions/<session_id>/`.
- Artifact separation:
  - `manifest.json` for `VerificationSession` metadata and dataset versions.
  - `source/` for captured or imported originals.
  - `ocr_result.json` for raw Vision output.
  - `normalized_document.json` for deterministic normalization output.
  - `extracted_line_items.json` for parser output before user edits.
  - `user_overrides.json` for explicit user corrections.
  - `verification_results.json` or `estimate_support_results.json` for final workflow outputs.
- Dataset storage:
  - Bundled baseline datasets live under `PartGuardApp/Resources/Datasets/`.
  - Optional locally installed dataset overrides, if ever approved, live under `Application Support/Datasets/<dataset_name>/<version>/` and must remain read-only once installed.
- Retention seam:
  - Persisted-session retention is intentionally modeled as `unspecified_manual_delete_only` until requirements clarify retention duration and purge UX.
- No backend, cloud sync, or cross-device persistence is included in the baseline architecture.

## ui_navigation_map

- Home
  - Receipt Verification
    - Ingestion
    - Workflow Context Confirmation
    - OCR Review
    - Extracted Parts Review
    - Receipt Verification Results
    - Part Result Detail
- Home
  - Estimate Support
    - Ingestion
    - Workflow Context Confirmation
    - OCR Review
    - Extracted Parts Review
    - Estimate Support Results
    - Estimate Line Item Detail
- Home
  - Diagnostic Lookup
    - OBD Code Search
    - Symptom Lookup
    - Diagnostic Detail
- Global modal presentations
  - Camera Capture
  - Photo Library Picker
  - Files Picker
  - Permission Explanation
  - Empty, Partial, and Error States

## implementation_notes

- Day-one deterministic rules should be stored as versioned configuration files, not hard-coded string branches, so updates remain traceable and testable.
- `DocumentRenderGateway` should define a protocol such as `DocumentPageRenderer`; image rendering is required in the baseline, while PDF and multi-page adapters remain explicit follow-up seams until AQ-002 is clarified.
- `LocalDatasetRegistry` should surface a `DatasetVersionReference` structure that is copied into every `VerificationSession` at session start so reruns can prove which dataset snapshot was used.
- `MarketPriceComparisonEngine` should consume only pre-normalized local observation records and never perform live web fetches in the core workflow path.
- Thresholds for deviation categories and insufficient-data rules should be injected from a placeholder configuration file because AQ-007 leaves exact values unspecified.
- The baseline architecture intentionally omits user accounts, cloud sync, sharing, export, deletion UX beyond local session removal, and telemetry because those areas are explicitly unspecified or excluded by the requirements.