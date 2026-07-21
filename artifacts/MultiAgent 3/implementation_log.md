# Implementation Log
- Produced By: ImplementationAgent (HADES Phase 3)
- Based On: architecture.md, requirements_spec.md
- Date: 2026-04-19

## Components Implemented

### App Shell, Navigation, and Analysis Selection Flow
- **Files**: src/app_shell/AppEnvironment.swift; src/app_shell/RootTabView.swift; src/discovery_search/DiscoveryView.swift; src/personal_library/PersonalLibraryView.swift; src/analysis_session/AnalysisSessionManager.swift; src/analysis_presentation/AnalysisView.swift; src/analysis_presentation/AnalysisViewModel.swift; src/scan_processing/ScanFlowView.swift
- **Traces To**: AppShellAndNavigation; DiscoverySearchInterface; PersonalLibraryInterface; AnalysisSessionManager; AnalysisPresentationInterface; ScanCaptureInterface
- **AI Scope Compliance**: The UI only allows user-driven assembly of the analysis set. Discovery, personal-library, and scan-review surfaces can add records into `AnalysisSessionManager`, but analysis remains blocked until the user explicitly selects at least two records and triggers `Run Analysis`. The analysis screen presents disclaimer text, provenance, pipeline-stage notes, dataset manifest summaries, and reviewed findings rather than recommendations.
- **Component Boundary Log**: `AnalysisSessionManager` logs `add_record`, `remove_record`, `clear_selection`, `make_request_blocked`, and `make_request_complete`. `AnalysisViewModel` logs `run_analysis`. `AppEnvironment` logs `environment_initialized` when wiring the local-only graph.

### Local Dataset Manifest and Index Abstractions
- **Files**: src/storage/LocalReferenceDataStore.swift; src/storage/LocalDatasetIndexing.swift; src/reference_database/PublicDatasetRepositories.swift; src/reference_database/ReferenceDatabaseRepository.swift
- **Traces To**: LocalReferenceDataStore; SQLiteIndexRegistry; DatasetIngestionAndIndexingLayer; DSLDIndexRepository; MeSHOntologyRepository; PubMedAbstractIndexRepository; FAERSIndexRepository; ReferenceDatabaseRepository
- **AI Scope Compliance**: Dataset access is mediated through `LocalReferenceDataStore`, `SQLiteIndexRegistry`, and repository-specific lookup seams. The current implementation uses bundled bootstrap manifests and seeded fallback records while preserving the intended boundaries: manifests register local handles, repositories open dataset-specific handles, and downstream layers consume explicit records rather than raw shared state.
- **Component Boundary Log**: `LocalReferenceDataStore` logs manifest and seed-record loads by dataset type. `SQLiteIndexRegistry` logs `registry_initialized` and `open_index_handle`. Each repository logs lookup events with query counts and result counts.

### Local Signal Ingestion and Personal-Library Persistence
- **Files**: src/ocr_extraction/BaselineOCRExtractionService.swift; src/scan_processing/ScanProcessingOrchestrator.swift; src/storage/LocalUserDataStore.swift; src/personal_library/PersonalLibraryRepository.swift; src/provenance/SourceProvenanceService.swift
- **Traces To**: OCRExtractionEngine; SignalIngestionCoordinator; LocalUserDataStore; PersonalLibraryRepository; SourceProvenanceService
- **AI Scope Compliance**: OCR and extraction remain bounded to the on-device scan pipeline and are converted into `StructuredExtractionResult`, `ScanReviewDraft`, and persisted `SupplementRecord` objects before later stages consume them. Saved scan records retain provenance and optional local image filenames under application-support storage only.
- **Component Boundary Log**: Scan processing logs extraction start/completion and save events. `LocalUserDataStore` logs local record load/save and image persistence/delete operations. `SourceProvenanceService` logs provenance and dataset-citation creation.

### Normalization and Terminology Grounding
- **Files**: src/interaction_analysis/LayeredAnalysisPipeline.swift; src/reference_database/PublicDatasetRepositories.swift; src/shared/Models.swift
- **Traces To**: IngredientNormalizationStage; TerminologyGroundingStage; DSLDIndexRepository; MeSHOntologyRepository
- **AI Scope Compliance**: The pipeline converts selected supplement ingredients into `IngredientCandidateRecord`, then into `NormalizedIngredientRecord`, and then into `TerminologyGroundingRecord` using explicit structs from `Models.swift`. This preserves the architecture's staged contracts and prevents retrieval from operating directly on OCR text or ungrounded ingredient strings.
- **Component Boundary Log**: `IngredientNormalizationStage` logs candidate and normalized counts. `TerminologyGroundingStage` logs normalized and grounding counts. DSLD and MeSH repositories log dataset-specific lookup activity.

### Evidence Retrieval, Adverse-Event Aggregation, Composition, and Policy Enforcement
- **Files**: src/interaction_analysis/InteractionAnalysisOrchestrator.swift; src/interaction_analysis/LayeredAnalysisPipeline.swift; src/evidence/EvidenceCache.swift; src/evidence/ScientificEvidenceIntegrationService.swift; src/interaction_analysis/EvidenceSummaryComposer.swift; src/provenance/SourceProvenanceService.swift
- **Traces To**: AnalysisOrchestrationCoordinator; EvidenceRetrievalCoordinator; SupplementAssociationResolver; LiteratureLinkageService; AdverseEventAggregationService; EvidenceCacheStore; EvidenceCompositionService; PolicyEnforcementService
- **AI Scope Compliance**: The orchestrator executes the required order: normalization, terminology grounding, retrieval, composition, then policy review. Literature and adverse-event evidence are retrieved by separate services and only merged during composition. Post-Phase-3 fixes kept behavior within the same boundary by making the layered pipeline compile-stable with explicit typed intermediates, restoring the explicit evidence-gap uncertainty note on no-match paths, falling back to a single inconclusive finding unless retrieved evidence covers the full explicit selection set, and expanding policy sanitization so lingering safety wording is removed before presentation.
- **Component Boundary Log**: `InteractionAnalysisOrchestrator` logs `analysis_start` and `analysis_complete`. `EvidenceRetrievalCoordinator` logs cache hits and retrieval completion. Literature, FAERS aggregation, composition, and policy review all log completion counts. `EvidenceSummaryComposer` logs presentation composition start/completion.

### Provenance-Preserving Local-Only Presentation
- **Files**: src/analysis_presentation/AnalysisView.swift; src/analysis_presentation/AnalysisViewModel.swift; src/provenance/SourceProvenanceService.swift; src/shared/Models.swift; src/shared/BoundaryLogger.swift
- **Traces To**: AnalysisPresentationInterface; SourceProvenanceService; BoundaryEventLogger
- **AI Scope Compliance**: Presentation models carry provenance labels, dataset manifest summaries, uncertainty notes, conflicts, and stage/policy notes. The screen distinguishes personal-library and reference-database records, surfaces dataset citations from local indices, and does not introduce recommendation, risk-score, or safety-classification fields.
- **Component Boundary Log**: `BoundaryLogger` serializes component/event/metadata payloads to the local logging subsystem. Presentation and provenance services emit boundary logs for analysis runs, citation creation, and view composition.

## Architectural Seams Reflected In The Current Repo

### Local dataset manifest/index abstractions
- `LocalReferenceDataStore` loads bundled dataset manifests plus bootstrap ontology, descriptor, abstract, and adverse-event records.
- `SQLiteIndexRegistry` converts manifests into local handles keyed by `PublicDataset` and exposes those handles through `handle(for:)` and `allHandles()`.
- `DatasetIngestionAndIndexingLayer` currently exposes registered manifests from the registry rather than performing a separate import pipeline, which is a conservative bootstrap implementation of the architecture seam.
- Dataset-specific repositories (`DSLDIndexRepository`, `MeSHOntologyRepository`, `PubMedAbstractIndexRepository`, `FAERSIndexRepository`) each request their own handle and perform scoped local lookups.

### Normalization and terminology grounding
- `IngredientNormalizationStage` derives explicit `IngredientCandidateRecord` values from selected supplement ingredients, resolves ontology matches, merges DSLD identifiers, and emits deduplicated `NormalizedIngredientRecord` values.
- `TerminologyGroundingStage` transforms normalized ingredients into `TerminologyGroundingRecord` values with descriptor identifiers, entry terms, retrieval terms, and linked PubMed identifiers.
- Shared model types in `Models.swift` enforce stage boundaries between raw ingredients, normalized identifiers, grounded descriptors, association links, retrieval bundles, and reviewed presentation output.

### Evidence retrieval, adverse-event aggregation, composition, and policy enforcement
- `SupplementAssociationResolver` links normalized ingredients to selected supplements, constituent compounds, descriptor identifiers, and related PubMed identifiers.
- `LiteratureLinkageService` retrieves local abstract matches only after grounding and annotates them with PubMed-derived provenance citations.
- `AdverseEventAggregationService` separately retrieves FAERS-derived matches and adds non-causal uncertainty language at the evidence-record level.
- `EvidenceRetrievalCoordinator` builds a `RetrievalBundle` containing associations, literature evidence, adverse-event evidence, dataset manifests, and cache metadata; `EvidenceCache` caches bundles by explicit selection key.
- `EvidenceCompositionService` merges literature and adverse-event outputs into `ComposedFinding` values, preserves conflicts and uncertainty, restores the explicit retrieval-gap note on no-match paths, and collapses to one inconclusive gap finding unless the retrieved findings cover the full explicit user-selected set.
- The no-match summary wording now states that the local bootstrap indices did not contain a documented interaction record for the exact combination, which keeps the gap language aligned with FR-020 and AI-SC-013.
- `PolicyEnforcementService` rewrites potentially directive language before any presentation model is created and now also strips lingering safety wording from user-facing findings and uncertainty text.

### Provenance-preserving local-only behavior
- `SourceProvenanceService` stamps reference records with source labels and generates dataset-specific local citation strings.
- `LocalUserDataStore` persists records and retained images under the app's local application-support directory.
- The analysis presentation shows dataset manifest metadata, evidence provenance strings, source labels, global gaps, and policy review notes.
- The current implementation contains no runtime network client or outbound transport path for OCR text, normalized ingredients, evidence queries, or analysis output; the architecture is wired entirely through local repositories and stores in `AppEnvironment`.

### UI and flow changes actually implemented
- `DiscoveryView` is the home flow for local search, scan entry, and explicit analysis-set assembly.
- `SupplementDetailView` allows records from either source to be added to the explicit analysis set, while its footer states that analysis does not run until started from the Analysis tab.
- `PersonalLibraryView` surfaces saved scans separately from bundled reference records and can add saved records into the analysis session.
- `ScanFlowView` preserves the pre-save review flow and can save a scan directly into the personal library or save-and-add it to the analysis set.
- `AnalysisView` now exposes the selected-set review, run-analysis trigger, decision-support disclaimer, local-index manifests, findings, uncertainty/gap notes, pipeline-stage notes, policy-review notes, and provenance footer.

## AI Scope Constraint Compliance Summary
For each FORBIDDEN and BOUNDARY constraint from requirements_spec.md:

| AI-SC-ID | Constraint | Compliant | Evidence (file:line) |
|----------|------------|-----------|----------------------|
| AI-SC-006 | Do not generate diagnoses, treatment plans, dosing instructions, contraindications, medical clearances, or personalized safety recommendations. | Yes | src/interaction_analysis/LayeredAnalysisPipeline.swift:347; src/interaction_analysis/LayeredAnalysisPipeline.swift:410; src/analysis_presentation/AnalysisView.swift:52 |
| AI-SC-007 | Do not infer safety, efficacy, indication, or contraindication claims unsupported by indexed evidence. | Yes | src/interaction_analysis/LayeredAnalysisPipeline.swift:340; src/interaction_analysis/LayeredAnalysisPipeline.swift:348; src/interaction_analysis/LayeredAnalysisPipeline.swift:351 |
| AI-SC-008 | Do not collapse evidence aggregation and policy enforcement into a single component. | Yes | src/interaction_analysis/InteractionAnalysisOrchestrator.swift:28; src/interaction_analysis/InteractionAnalysisOrchestrator.swift:29; src/interaction_analysis/InteractionAnalysisOrchestrator.swift:30 |
| AI-SC-009 | Do not use AI outputs as autonomous decision authority for medical reasoning, safety adjudication, or prescriptive triage. | Yes | src/analysis_session/AnalysisSessionManager.swift:43; src/analysis_presentation/AnalysisViewModel.swift:22; src/analysis_presentation/AnalysisViewModel.swift:29 |
| AI-SC-010 | Do not send OCR text, ingredient entities, normalized terms, literature snippets, adverse-event matches, or analysis results to remote AI services. | Yes | src/app_shell/AppEnvironment.swift:34; src/storage/LocalUserDataStore.swift:80; src/storage/LocalDatasetIndexing.swift:7 |
| AI-SC-011 | AI-generated intermediate outputs must be converted into structured, reviewable records before later stages consume them. | Yes | src/shared/Models.swift:82; src/shared/Models.swift:104; src/shared/Models.swift:111 |
| AI-SC-012 | The policy layer must review user-facing analysis content before display and suppress or rewrite prescriptive content. | Yes | src/interaction_analysis/InteractionAnalysisOrchestrator.swift:30; src/interaction_analysis/LayeredAnalysisPipeline.swift:393; src/interaction_analysis/LayeredAnalysisPipeline.swift:419 |
| AI-SC-013 | Evidence summaries may describe observations, uncertainty, conflicts, and gaps, but must remain linked to provenance and not be phrased as recommendations. | Yes | src/interaction_analysis/LayeredAnalysisPipeline.swift:342; src/interaction_analysis/LayeredAnalysisPipeline.swift:348; src/analysis_presentation/AnalysisView.swift:75 |
| AI-SC-014 | Analysis must remain limited to explicitly user-selected supplements and must not autonomously expand scope. | Yes | src/analysis_session/AnalysisSessionManager.swift:14; src/analysis_session/AnalysisSessionManager.swift:51; src/interaction_analysis/LayeredAnalysisPipeline.swift:321 |

## Verification Anchors
- AI-scope regression coverage exists in `tests/ai_scope/AIConstraintTests.swift` for non-prescriptive disclaimers, evidence-gap handling, and explicit user-selection gating.
- Functional analysis-flow coverage exists in `tests/functional/AnalysisFlowTests.swift` for explicit selection, mixed-source analysis inputs, and evidence-based presentation behavior.
- Functional search, scan, and persistence coverage exists in `tests/functional/DiscoverySearchTests.swift`, `tests/functional/ScanProcessingTests.swift`, and `tests/functional/PersonalLibraryPersistenceTests.swift`.
- Verification updated after the post-Phase-3 fixes: `xcodebuild test -project NutriCompass.xcodeproj -scheme NutriCompass -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.4'` passed with 26 tests and 0 failures.

## Phase 3 UI Refresh Addendum

### RefreshThemeTokenCatalog and RefreshSurfaceStyleLibrary
- **Files**: src/shared/RefreshTheme.swift; src/app_shell/NutriCompassApp.swift; src/app_shell/RootTabView.swift
- **Traces To**: RefreshThemeTokenCatalog; RefreshSurfaceStyleLibrary; BottomNavigationBar
- **AI Scope Compliance**: The new theme layer is presentation-only. It changes colors, spacing, translucency, card/button/chip styles, and tab chrome without adding decision logic, recommendation behavior, or hidden safety messaging.
- **Component Boundary Log**: No new business-logic boundary was introduced; the theme components wrap existing screen content and continue routing through the same app shell.

### Refreshed Home, Library, Analysis, Detail, and Scan Review Surfaces
- **Files**: src/discovery_search/DiscoveryView.swift; src/personal_library/PersonalLibraryView.swift; src/analysis_presentation/AnalysisView.swift; src/scan_processing/ScanFlowView.swift
- **Traces To**: HomeRefreshScreen; SharedCardComponentLibrary; CTAButtonSet; LibraryRefreshScreen; AnalysisRefreshScreen; ScanFlowRefreshWrapper; DisclaimerAndProvenanceSurface; PlaceholderCapabilityPolicy
- **AI Scope Compliance**: Existing search, scan, save, library, and run-analysis actions are preserved. Disclaimer and provenance content remain visible. Screenshot-inspired hierarchy and terminology controls are presented only as disabled placeholders where backend support is absent, avoiding fake functionality and recommendation drift.
- **Component Boundary Log**: Existing user actions continue to flow through `DiscoveryViewModel`, `PersonalLibraryRepository`, `AnalysisSessionManager`, `AnalysisViewModel`, and `ScanReviewViewModel` without new data mutations outside current boundaries.

## Known Limitations
- The architecture calls for deterministic local SQLite datasets; the current repo implements the seam through dataset manifests, local index handles, and seeded bootstrap records rather than shipping full SQLite-backed query engines for the complete public datasets.
- `EvidenceCache` is currently in-memory only, so FR-029 is only partially realized compared with the architecture's longer-lived local cache/store concept.
- `PolicyEnforcementService` uses conservative string sanitization and fixed disclaimer/policy notes; this satisfies the separation boundary but is narrower than a richer policy rules engine.
- `BoundaryLogger` emits structured local logs through `OSLog`, but the repo does not yet implement configurable persistent retention or redaction policy beyond the local logging boundary.