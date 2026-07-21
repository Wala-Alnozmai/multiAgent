# Architecture Document

## Metadata
- System Name: NutriCompass
- Version: 1.0
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-04-19

## component_diagram

### Component: AppShellAndNavigation
- **Responsibility**: Hosts the existing app shell, tab navigation, and screen routing for scan, discovery, library, and analysis flows.
- **Inputs**: User navigation events, app lifecycle events, presentation state updates.
- **Outputs**: Routed access to scan capture, discovery search, personal library, and analysis presentation screens.
- **Dependencies**: ScanCaptureInterface, DiscoverySearchInterface, PersonalLibraryInterface, AnalysisPresentationInterface, AnalysisSessionManager.
- **Traces To**: FR-024, FR-025, FR-026, FR-032

### Component: ScanCaptureInterface
- **Responsibility**: Accepts captured image payloads and initiates local scan ingestion for supplement label processing.
- **Inputs**: Captured label images, seeded OCR text, user scan actions.
- **Outputs**: CapturedLabelPayload records dispatched into the ingestion pipeline.
- **Dependencies**: SignalIngestionCoordinator, BoundaryEventLogger.
- **Traces To**: FR-001, FR-003, FR-027, FR-028, FR-032

### Component: DiscoverySearchInterface
- **Responsibility**: Accepts manual search queries and presents separated local result groups from personal-library and reference-database sources.
- **Inputs**: Manual search queries, local search state.
- **Outputs**: User-selected supplement records and result-group views.
- **Dependencies**: LocalSearchCoordinator, PersonalLibraryRepository, ReferenceDatabaseRepository, BoundaryEventLogger.
- **Traces To**: FR-002, FR-018, FR-025, FR-027, FR-028, FR-032

### Component: PersonalLibraryInterface
- **Responsibility**: Presents saved user supplement records with provenance-aware metadata and selection controls.
- **Inputs**: Persisted personal-library records, user browse and selection actions.
- **Outputs**: Selected supplement records, save and delete intents.
- **Dependencies**: PersonalLibraryRepository, AnalysisSessionManager, SourceProvenanceService.
- **Traces To**: FR-018, FR-024, FR-025, FR-027, FR-032

### Component: AnalysisSessionManager
- **Responsibility**: Maintains the explicit user-selected supplement set that defines the scope of an analysis request.
- **Inputs**: Supplement selections from scan review, discovery search, and personal library.
- **Outputs**: Structured AnalysisRequest records limited to explicit user selections.
- **Dependencies**: AppShellAndNavigation, AnalysisOrchestrationCoordinator, BoundaryEventLogger.
- **Traces To**: FR-019, FR-025, FR-031, FR-032

### Component: SignalIngestionCoordinator
- **Responsibility**: Orchestrates the bounded ingestion pipeline from captured payload through structured extraction and scan review draft creation.
- **Inputs**: CapturedLabelPayload, OCR text, ingestion-stage outputs.
- **Outputs**: StructuredExtractionEnvelope and ScanReviewDraft records.
- **Dependencies**: OCRExtractionEngine, EntityRecognitionStage, SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-001, FR-003, FR-004, FR-023, FR-024, FR-027, FR-030, FR-032

### Component: OCRExtractionEngine
- **Responsibility**: Performs on-device OCR over supplement label payloads and emits reviewable text extraction records.
- **Inputs**: Captured image payloads.
- **Outputs**: OCRExtractionRecord containing raw recognized text and extraction confidence markers.
- **Dependencies**: On-device Vision or equivalent local OCR framework.
- **Traces To**: FR-001, FR-023, FR-027, FR-028, AI-SC-001, AI-SC-010

### Component: EntityRecognitionStage
- **Responsibility**: Converts OCR text and manual ingredient phrases into structured ingredient candidate records without directly invoking downstream retrieval logic.
- **Inputs**: OCRExtractionRecord, manual search terms, scan-review text corrections if supported.
- **Outputs**: IngredientCandidateRecord collections with source offsets and confidence metadata.
- **Dependencies**: OCRExtractionEngine, LocalSearchCoordinator.
- **Traces To**: FR-003, FR-004, FR-023, FR-027, AI-SC-002, AI-SC-011

### Component: IngredientNormalizationStage
- **Responsibility**: Resolves ingredient candidate records against a structured ingredient ontology and canonical supplement-ingredient references before evidence retrieval begins.
- **Inputs**: IngredientCandidateRecord collections.
- **Outputs**: NormalizedIngredientRecord collections linked to canonical ingredient identifiers.
- **Dependencies**: DSLDIndexRepository, IngredientOntologyRepository, BoundaryEventLogger.
- **Traces To**: FR-003, FR-004, FR-005, FR-007, FR-011, FR-013, FR-015, FR-027

### Component: TerminologyGroundingStage
- **Responsibility**: Expands normalized ingredient records through the MeSH 2026 terminology index to create explicit terminology grounding and synonym expansion outputs.
- **Inputs**: NormalizedIngredientRecord collections.
- **Outputs**: TerminologyGroundingRecord collections containing descriptor links, entry terms, and retrieval terms.
- **Dependencies**: MeSHOntologyRepository, BoundaryEventLogger.
- **Traces To**: FR-003, FR-004, FR-006, FR-009, FR-011, FR-012, FR-015, FR-027

### Component: DatasetIngestionAndIndexingLayer
- **Responsibility**: Preprocesses the four public datasets into deterministic local SQLite stores and registers index metadata for runtime use.
- **Inputs**: Dataset update payloads for DSLD, PubMed-derived abstracts, MeSH 2026, and FAERS snapshots.
- **Outputs**: Versioned local SQLite index files, dataset manifests, and index-availability metadata.
- **Dependencies**: SQLiteIndexRegistry, DSLDIndexRepository, PubMedAbstractIndexRepository, MeSHOntologyRepository, FAERSIndexRepository, BoundaryEventLogger.
- **Traces To**: FR-003, FR-007, FR-008, FR-009, FR-010, FR-011, FR-027, INPUT-006

### Component: SQLiteIndexRegistry
- **Responsibility**: Provides deterministic local handles, schema metadata, and lifecycle ownership for all bundled or provisioned SQLite evidence indices.
- **Inputs**: Index-open requests, dataset manifest metadata, local file paths.
- **Outputs**: Read-only or controlled-write SQLite connections and dataset version metadata.
- **Dependencies**: Local filesystem, app-managed storage services.
- **Traces To**: FR-011, FR-027, DHP-003, DHP-004, DHP-005, DHP-006

### Component: DSLDIndexRepository
- **Responsibility**: Serves canonical supplement ingredient entries from the local DSLD SQLite index for normalization and reference lookup.
- **Inputs**: Ingredient lookup queries, supplement reference queries.
- **Outputs**: Canonical ingredient records, supplement-ingredient associations, lookup metadata.
- **Dependencies**: SQLiteIndexRegistry.
- **Traces To**: FR-007, FR-011, FR-013, FR-018, FR-027, API-002, DHP-003

### Component: PubMedAbstractIndexRepository
- **Responsibility**: Serves indexed abstract metadata and abstract-linkage fields from the local PubMed-derived SQLite index.
- **Inputs**: Terminology-grounded literature queries.
- **Outputs**: AbstractMatchRecord collections and abstract metadata keyed for literature linkage.
- **Dependencies**: SQLiteIndexRegistry.
- **Traces To**: FR-008, FR-011, FR-013, FR-015, FR-027, API-003, DHP-004

### Component: MeSHOntologyRepository
- **Responsibility**: Serves MeSH 2026 descriptors, entry terms, and abstract-linkage metadata for ontology alignment and term expansion.
- **Inputs**: Normalized ingredient identifiers, terminology lookup queries.
- **Outputs**: DescriptorMatchRecord collections, entry terms, synonym expansions, abstract-linkage identifiers.
- **Dependencies**: SQLiteIndexRegistry.
- **Traces To**: FR-006, FR-009, FR-011, FR-012, FR-015, FR-027, API-004, DHP-005

### Component: FAERSIndexRepository
- **Responsibility**: Serves local adverse-event association records from the FAERS SQLite index for deterministic aggregation.
- **Inputs**: Ingredient and constituent lookup queries.
- **Outputs**: AdverseEventMatchRecord collections and aggregate reaction counts.
- **Dependencies**: SQLiteIndexRegistry.
- **Traces To**: FR-010, FR-011, FR-013, FR-016, FR-027, API-005, DHP-006

### Component: LocalSearchCoordinator
- **Responsibility**: Executes local-only search across personal-library records and reference-database records without invoking external services.
- **Inputs**: Manual search query strings.
- **Outputs**: Separated search result groups and selected supplement references.
- **Dependencies**: PersonalLibraryRepository, ReferenceDatabaseRepository, BoundaryEventLogger.
- **Traces To**: FR-002, FR-018, FR-025, FR-027, FR-028, INPUT-003, DHP-002

### Component: ReferenceDatabaseRepository
- **Responsibility**: Provides locally stored supplement reference records grounded in local reference data and linked ingredient metadata.
- **Inputs**: Search queries, selected supplement identifiers.
- **Outputs**: Reference supplement records with provenance labels.
- **Dependencies**: DSLDIndexRepository, SourceProvenanceService, LocalReferenceDataStore.
- **Traces To**: FR-002, FR-007, FR-018, FR-025, FR-027, FR-032

### Component: PersonalLibraryRepository
- **Responsibility**: Persists and retrieves user-saved supplement records, scan metadata, and provenance annotations in app-managed local storage.
- **Inputs**: Save, lookup, list, and delete requests for user supplement records.
- **Outputs**: Personal-library supplement records and persisted scan metadata.
- **Dependencies**: LocalUserDataStore, SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-018, FR-024, FR-025, FR-027, DHP-001, DHP-008, FR-032

### Component: EvidenceRetrievalCoordinator
- **Responsibility**: Orchestrates post-grounding evidence retrieval while preserving stage ordering and source separation.
- **Inputs**: AnalysisRequest, NormalizedIngredientRecord collections, TerminologyGroundingRecord collections.
- **Outputs**: RetrievalBundle containing literature matches, adverse-event matches, co-occurrence matches, and cache metadata.
- **Dependencies**: EvidenceCacheStore, LiteratureLinkageService, AdverseEventAggregationService, SupplementAssociationResolver, BoundaryEventLogger.
- **Traces To**: FR-003, FR-012, FR-013, FR-014, FR-015, FR-016, FR-017, FR-027, FR-029, FR-030

### Component: SupplementAssociationResolver
- **Responsibility**: Resolves co-occurrence relationships among supplements, ingredients, constituent compounds, and indexed evidence entities using local indices.
- **Inputs**: Normalized ingredient records, terminology grounding outputs.
- **Outputs**: AssociationLinkRecord collections keyed by supplement and constituent identifiers.
- **Dependencies**: DSLDIndexRepository, MeSHOntologyRepository, PubMedAbstractIndexRepository, FAERSIndexRepository.
- **Traces To**: FR-012, FR-013, FR-014, FR-015, FR-016, FR-027

### Component: LiteratureLinkageService
- **Responsibility**: Retrieves and structures literature evidence from the local PubMed-derived index only after normalization and MeSH grounding have completed.
- **Inputs**: TerminologyGroundingRecord collections, AssociationLinkRecord collections.
- **Outputs**: LiteratureEvidenceRecord collections with provenance and structured observation fields.
- **Dependencies**: PubMedAbstractIndexRepository, MeSHOntologyRepository, SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-008, FR-012, FR-014, FR-015, FR-017, FR-019, FR-020, FR-027, AI-SC-004

### Component: AdverseEventAggregationService
- **Responsibility**: Retrieves and aggregates FAERS adverse-event evidence separately from literature evidence before summary composition.
- **Inputs**: AssociationLinkRecord collections, normalized ingredient and constituent identifiers.
- **Outputs**: AdverseEventEvidenceRecord collections and aggregate adverse-event summaries.
- **Dependencies**: FAERSIndexRepository, SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-010, FR-013, FR-014, FR-016, FR-017, FR-019, FR-020, FR-027

### Component: EvidenceCacheStore
- **Responsibility**: Caches retrieval bundles and evidence records locally to avoid repeated local index work while preserving source traceability.
- **Inputs**: Retrieval keys, RetrievalBundle records, cache purge requests.
- **Outputs**: Cached retrieval bundles, cache hit metadata.
- **Dependencies**: Local app storage, BoundaryEventLogger.
- **Traces To**: FR-017, FR-027, FR-029, DHP-007, DHP-009

### Component: EvidenceCompositionService
- **Responsibility**: Composes evidence-linked findings, conflicts, uncertainty notes, documented gaps, and provenance citations for the selected supplements only.
- **Inputs**: AnalysisRequest, LiteratureEvidenceRecord collections, AdverseEventEvidenceRecord collections, cache metadata.
- **Outputs**: ComposedAnalysisRecord containing evidence-linked findings and documented gaps without recommendations.
- **Dependencies**: SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-014, FR-017, FR-019, FR-020, FR-026, FR-031, AI-SC-013, AI-SC-014

### Component: PolicyEnforcementService
- **Responsibility**: Reviews composed analysis content before presentation and rewrites or suppresses content that crosses policy boundaries.
- **Inputs**: ComposedAnalysisRecord.
- **Outputs**: PolicyReviewedAnalysisPresentation or policy rejection markers.
- **Dependencies**: BoundaryEventLogger.
- **Traces To**: FR-003, FR-021, FR-022, FR-026, FR-031, AI-SC-008, AI-SC-012

### Component: AnalysisOrchestrationCoordinator
- **Responsibility**: Coordinates normalization, grounding, retrieval, composition, and policy enforcement for each explicit analysis request.
- **Inputs**: AnalysisRequest.
- **Outputs**: Policy-reviewed analysis presentation state.
- **Dependencies**: IngredientNormalizationStage, TerminologyGroundingStage, EvidenceRetrievalCoordinator, EvidenceCompositionService, PolicyEnforcementService, BoundaryEventLogger.
- **Traces To**: FR-003, FR-015, FR-016, FR-019, FR-021, FR-025, FR-026, FR-030, FR-031, FR-032

### Component: AnalysisPresentationInterface
- **Responsibility**: Renders boundary disclaimers, evidence levels, observed effects, uncertainty notes, conflicts, gaps, and provenance citations for the reviewed analysis output.
- **Inputs**: PolicyReviewedAnalysisPresentation.
- **Outputs**: User-visible analysis screen with decision-support-only messaging.
- **Dependencies**: PolicyEnforcementService, SourceProvenanceService, BoundaryEventLogger.
- **Traces To**: FR-019, FR-021, FR-026, FR-031, UI-006, UI-007, UI-008, FR-032

### Component: SourceProvenanceService
- **Responsibility**: Attaches and preserves provenance labels across personal-library records, reference records, dataset evidence, and generated summaries.
- **Inputs**: Record source metadata, dataset identifiers, evidence record identifiers.
- **Outputs**: Provenance annotations and citation labels.
- **Dependencies**: None.
- **Traces To**: FR-017, FR-018, FR-024, FR-026, UI-007, FR-032

### Component: LocalReferenceDataStore
- **Responsibility**: Stores bundled reference resources, dataset manifests, and local bootstrap assets required for offline startup and controlled dataset replacement.
- **Inputs**: Bundled resource loads, dataset manifest lookups, local update payloads.
- **Outputs**: Reference bootstrap records, dataset manifest metadata.
- **Dependencies**: Local filesystem, SQLiteIndexRegistry.
- **Traces To**: FR-011, FR-027, FR-032

### Component: LocalUserDataStore
- **Responsibility**: Owns app-managed local persistence for personal-library records, optional retained scan artifacts, cache entries, and app state.
- **Inputs**: Persistence and retrieval requests from library, cache, and scan flows.
- **Outputs**: Locally stored user records, app state snapshots, cache records.
- **Dependencies**: Local filesystem.
- **Traces To**: FR-024, FR-027, FR-029, DHP-001, DHP-008, DHP-009, FR-032

### Component: BoundaryEventLogger
- **Responsibility**: Records component-boundary events for traceability without becoming an analytical decision source.
- **Inputs**: Stage transition events, cache events, policy review events, dataset index events.
- **Outputs**: Local boundary log entries for diagnostics and test traceability.
- **Dependencies**: Local logging subsystem.
- **Traces To**: FR-030, FR-027, DHP-010, FR-032

## data_flow_spec

### Flow: Public Dataset Index Build
- **Source**: Dataset update payloads and bundled dataset resources
- **Destination**: DatasetIngestionAndIndexingLayer
- **Data**: SQLite-compatible snapshots for DSLD, PubMed-derived abstracts, MeSH 2026, FAERS, plus dataset manifest metadata.
- **Trigger**: App bundle initialization or explicit local dataset replacement workflow.
- **Traces To**: FR-007, FR-008, FR-009, FR-010, FR-011, FR-027, INPUT-006, DHP-003, DHP-004, DHP-005, DHP-006

### Flow: Index Registration
- **Source**: DatasetIngestionAndIndexingLayer
- **Destination**: SQLiteIndexRegistry
- **Data**: Index file locations, schema versions, dataset counts, source manifests.
- **Trigger**: Successful index preprocessing or dataset replacement.
- **Traces To**: FR-011, FR-027, DHP-003, DHP-004, DHP-005, DHP-006

### Flow: Scan Signal Ingestion
- **Source**: ScanCaptureInterface
- **Destination**: SignalIngestionCoordinator
- **Data**: CapturedLabelPayload containing image data, seeded OCR text, capture metadata.
- **Trigger**: User captures or selects a supplement label image.
- **Traces To**: FR-001, FR-003, FR-024, FR-027, FR-028, INPUT-001, DHP-001

### Flow: OCR to Structured Extraction
- **Source**: SignalIngestionCoordinator
- **Destination**: OCRExtractionEngine
- **Data**: Local image payload and capture metadata.
- **Trigger**: Scan ingestion request begins.
- **Traces To**: FR-001, FR-023, FR-027, FR-028, API-001, AI-SC-001, AI-SC-010

### Flow: OCR and Manual Text to Ingredient Candidates
- **Source**: OCRExtractionEngine and DiscoverySearchInterface
- **Destination**: EntityRecognitionStage
- **Data**: OCRExtractionRecord, manual text phrases, source annotations.
- **Trigger**: OCR completes or a manual ingredient term needs structured parsing.
- **Traces To**: FR-003, FR-004, FR-023, FR-027, INPUT-002, INPUT-003, AI-SC-002, AI-SC-011

### Flow: Candidate Normalization
- **Source**: EntityRecognitionStage
- **Destination**: IngredientNormalizationStage
- **Data**: IngredientCandidateRecord collections with offsets, confidence, and source markers.
- **Trigger**: Structured candidate records are ready for canonical mapping.
- **Traces To**: FR-004, FR-005, FR-007, FR-015, DHP-007, AI-SC-003, AI-SC-011

### Flow: Ontology Alignment and Term Expansion
- **Source**: IngredientNormalizationStage
- **Destination**: TerminologyGroundingStage
- **Data**: Canonical ingredient identifiers, normalized ingredient labels, constituent mappings.
- **Trigger**: Ingredient normalization completes for the current analysis request.
- **Traces To**: FR-006, FR-009, FR-012, FR-015, INPUT-005, DHP-005, DHP-007

### Flow: Local Discovery Search
- **Source**: DiscoverySearchInterface
- **Destination**: LocalSearchCoordinator
- **Data**: Manual search query string.
- **Trigger**: User submits or updates a discovery search query.
- **Traces To**: FR-002, FR-018, FR-025, FR-027, FR-028, INPUT-003, DHP-002

### Flow: Scan Save to Personal Library
- **Source**: SignalIngestionCoordinator
- **Destination**: PersonalLibraryRepository
- **Data**: ScanReviewDraft, structured extraction output, provenance metadata, optional retained image reference.
- **Trigger**: User chooses to save a scanned supplement.
- **Traces To**: FR-024, FR-027, DHP-001, DHP-008

### Flow: Selection Set Creation
- **Source**: ScanCaptureInterface, DiscoverySearchInterface, PersonalLibraryInterface
- **Destination**: AnalysisSessionManager
- **Data**: Explicitly selected SupplementRecord items with source provenance.
- **Trigger**: User adds or removes supplements in the analysis selection flow.
- **Traces To**: FR-018, FR-019, FR-025, INPUT-004, AI-SC-014, DHP-002, DHP-008

### Flow: Analysis Request Dispatch
- **Source**: AnalysisSessionManager
- **Destination**: AnalysisOrchestrationCoordinator
- **Data**: AnalysisRequest containing only explicit user selections and session metadata.
- **Trigger**: User runs analysis for the current selection set.
- **Traces To**: FR-019, FR-025, FR-031, AI-SC-014

### Flow: Retrieval Bundle Resolution
- **Source**: AnalysisOrchestrationCoordinator
- **Destination**: EvidenceRetrievalCoordinator
- **Data**: AnalysisRequest, normalized ingredient records, terminology grounding records.
- **Trigger**: Normalization and terminology grounding complete.
- **Traces To**: FR-012, FR-013, FR-014, FR-015, FR-016, FR-029, DHP-007, DHP-009

### Flow: Literature Linkage
- **Source**: EvidenceRetrievalCoordinator
- **Destination**: LiteratureLinkageService
- **Data**: Terminology grounding records, supplement-association links, cache key metadata.
- **Trigger**: Retrieval coordinator requests literature evidence after grounding completes.
- **Traces To**: FR-008, FR-012, FR-014, FR-015, FR-017, FR-020, AI-SC-004, DHP-004, DHP-007

### Flow: Adverse Event Aggregation
- **Source**: EvidenceRetrievalCoordinator
- **Destination**: AdverseEventAggregationService
- **Data**: Normalized ingredient identifiers, constituent links, supplement-association records.
- **Trigger**: Retrieval coordinator requests adverse-event evidence in parallel with literature retrieval.
- **Traces To**: FR-010, FR-013, FR-014, FR-016, FR-017, FR-020, DHP-006, DHP-007

### Flow: Retrieval Cache Read and Write
- **Source**: EvidenceRetrievalCoordinator
- **Destination**: EvidenceCacheStore
- **Data**: Deterministic retrieval keys, RetrievalBundle records, cache hit metadata.
- **Trigger**: Retrieval begins or completes for a given explicit selection set.
- **Traces To**: FR-017, FR-027, FR-029, DHP-007, DHP-009

### Flow: Evidence Composition
- **Source**: LiteratureLinkageService and AdverseEventAggregationService
- **Destination**: EvidenceCompositionService
- **Data**: LiteratureEvidenceRecord collections, AdverseEventEvidenceRecord collections, provenance labels, documented absence markers.
- **Trigger**: Both literature and adverse-event aggregation have completed or returned explicit no-match results.
- **Traces To**: FR-014, FR-016, FR-017, FR-019, FR-020, AI-SC-013, DHP-009

### Flow: Policy Review Before Presentation
- **Source**: EvidenceCompositionService
- **Destination**: PolicyEnforcementService
- **Data**: ComposedAnalysisRecord with findings, conflicts, uncertainty notes, gaps, and provenance citations.
- **Trigger**: Evidence composition completes for the current analysis request.
- **Traces To**: FR-021, FR-022, FR-026, FR-031, AI-SC-008, AI-SC-012, AI-SC-013

### Flow: User-Facing Analysis Rendering
- **Source**: PolicyEnforcementService
- **Destination**: AnalysisPresentationInterface
- **Data**: PolicyReviewedAnalysisPresentation including disclaimer text, evidence levels, observed effects, uncertainty notes, conflicts, gaps, and provenance citations.
- **Trigger**: Policy review passes or rewrites the composed analysis for safe presentation.
- **Traces To**: FR-019, FR-021, FR-026, UI-006, UI-007, UI-008, AI-SC-012, AI-SC-013

### Flow: Provenance Attachment
- **Source**: ReferenceDatabaseRepository, PersonalLibraryRepository, LiteratureLinkageService, AdverseEventAggregationService
- **Destination**: SourceProvenanceService
- **Data**: Source identifiers, dataset identifiers, record identifiers, annotations.
- **Trigger**: Any record or evidence item is created, hydrated, or emitted for presentation.
- **Traces To**: FR-017, FR-018, FR-024, UI-007, DHP-008, DHP-009

### Flow: Boundary Trace Logging
- **Source**: SignalIngestionCoordinator, IngredientNormalizationStage, TerminologyGroundingStage, EvidenceRetrievalCoordinator, PolicyEnforcementService
- **Destination**: BoundaryEventLogger
- **Data**: Component names, stage transitions, local identifiers, counts, policy actions.
- **Trigger**: Stage transition, cache event, or policy review event occurs.
- **Traces To**: FR-030, DHP-010

## constraint_map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
|---------------|-----------------|-------------|---------------------|
| AI-SC-001 | PERMITTED — Use AI components for on-device OCR of supplement labels from captured images. | OCRExtractionEngine | OCR is confined to the on-device ingestion stage and must emit a structured OCRExtractionRecord before any downstream stage can consume it. |
| AI-SC-002 | PERMITTED — Use AI components for entity recognition over supplement label text and manually entered search terms to extract ingredient candidates. | EntityRecognitionStage | Entity recognition is limited to producing IngredientCandidateRecord values with source markers; it cannot perform retrieval, summarization, or policy review. |
| AI-SC-003 | PERMITTED — Use AI components for semantic matching between extracted ingredient candidates, ontology-backed ingredient records, and terminology indices. | IngredientNormalizationStage, TerminologyGroundingStage | Any AI-assisted semantic match must resolve into explicit normalized IDs and terminology records that are reviewable and deterministic for downstream queries. |
| AI-SC-004 | PERMITTED — Use AI components for bounded literature parsing that converts indexed abstracts into structured evidence fields linked to provenance. | LiteratureLinkageService | Literature parsing is bounded to indexed local abstracts and can only emit structured evidence fields plus provenance; it cannot produce recommendations or independent judgments. |
| AI-SC-005 | PERMITTED — Use deterministic local search, normalization, ontology lookup, evidence retrieval, and aggregation layers to organize public evidence for user-selected supplements. | LocalSearchCoordinator, IngredientNormalizationStage, TerminologyGroundingStage, EvidenceRetrievalCoordinator, EvidenceCompositionService | The core retrieval pipeline runs against local SQLite indices only and is keyed by explicit user selection state. |
| AI-SC-006 | FORBIDDEN — Do not generate diagnoses, treatment plans, dosing instructions, contraindications, medical clearances, or personalized safety recommendations. | PolicyEnforcementService, AnalysisPresentationInterface | Policy review suppresses or rewrites any prescriptive or medical-advice language before presentation, and the presentation layer only renders reviewed content. |
| AI-SC-007 | FORBIDDEN — Do not infer that an ingredient or supplement is safe, unsafe, effective, ineffective, indicated, or contraindicated when the indexed evidence does not explicitly support that statement. | EvidenceCompositionService, PolicyEnforcementService | Composition emits documented observations, uncertainty, conflicts, and explicit no-match gaps; policy review blocks unsupported safety or efficacy verdicts. |
| AI-SC-008 | FORBIDDEN — Do not collapse evidence aggregation and policy enforcement into a single component that could blend analytical retrieval with user-facing judgment. | EvidenceCompositionService, PolicyEnforcementService | Evidence composition and policy enforcement are separate components with a one-way data contract from composed analysis to policy review. |
| AI-SC-009 | FORBIDDEN — Do not use AI outputs as autonomous decision authority for medical reasoning, safety adjudication, or prescriptive triage. | AnalysisOrchestrationCoordinator, PolicyEnforcementService | AI-originated outputs remain intermediate records; final user-facing output requires deterministic orchestration plus policy review and never uses AI as final authority. |
| AI-SC-010 | FORBIDDEN — Do not send OCR text, ingredient entities, normalized terms, literature snippets, adverse event matches, or analysis results to remote AI services. | OCRExtractionEngine, EntityRecognitionStage, AnalysisOrchestrationCoordinator, SQLiteIndexRegistry | All runtime components are local-only and operate on local frameworks and SQLite stores; no network transport path is available to the analysis pipeline. |
| AI-SC-011 | BOUNDARY — AI-generated intermediate outputs must be converted into structured, reviewable records before they can be consumed by normalization, retrieval, or presentation layers. | OCRExtractionEngine, EntityRecognitionStage, IngredientNormalizationStage, LiteratureLinkageService | Stage interfaces require typed records such as OCRExtractionRecord, IngredientCandidateRecord, NormalizedIngredientRecord, and LiteratureEvidenceRecord rather than free-form text. |
| AI-SC-012 | BOUNDARY — The policy layer must review user-facing analysis content before display and must suppress or rewrite any content that crosses into prescriptive or medical-reasoning behavior. | PolicyEnforcementService | No composed analysis reaches the presentation interface until policy review produces a PolicyReviewedAnalysisPresentation. |
| AI-SC-013 | BOUNDARY — Evidence summaries may describe documented observations, uncertainty, conflicts, and gaps, but they must remain linked to source provenance and must not be phrased as recommendations. | EvidenceCompositionService, SourceProvenanceService, AnalysisPresentationInterface | Summary composition requires provenance on every evidence item and restricts output categories to findings, uncertainty, conflicts, and documented absence markers. |
| AI-SC-014 | BOUNDARY — The system may support decision support for explicitly user-selected supplements only and must not autonomously expand the scope to unselected products, conditions, or patient-specific scenarios. | AnalysisSessionManager, AnalysisOrchestrationCoordinator | AnalysisRequest is constructed only from the explicit selection set, and retrieval keys are derived solely from selected records rather than inferred expansions of product scope. |

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
|---------------|-----------------|-------------|---------------------|
| DHP-001 | Captured supplement label images and OCR text — stored locally on device only when needed for the scan workflow and saved-record support — accessible only to local scan-processing, storage, and review components — retained under the local scan and personal-library lifecycle. | ScanCaptureInterface, SignalIngestionCoordinator, PersonalLibraryRepository, LocalUserDataStore | Scan payloads and OCR artifacts stay in local storage paths owned by scan and library flows; architecture does not expose them to evidence retrieval or external transport. |
| DHP-002 | Manual search queries and selected supplement records — processed locally through discovery search, personal library, and reference database components — accessible only to local search and analysis-session flows — retained only as required by local app state and saved record history. | DiscoverySearchInterface, LocalSearchCoordinator, AnalysisSessionManager | Manual queries remain inside local search/session state; no remote lookup or cross-domain persistence path is introduced. |
| DHP-003 | DSLD ingredient dataset with 64,444 canonical ingredient entries — stored in a local SQLite index — accessible to normalization and reference retrieval layers only — retained until the bundled or provisioned dataset is replaced by a local update mechanism. | DatasetIngestionAndIndexingLayer, SQLiteIndexRegistry, DSLDIndexRepository | DSLD access is bounded to normalization and reference lookup interfaces backed by the registered local SQLite index. |
| DHP-004 | PubMed-derived literature index with 23,562 indexed abstracts — stored in a local SQLite index — accessible to terminology grounding, literature linkage, and evidence retrieval layers only — retained until replaced by a local dataset update. | DatasetIngestionAndIndexingLayer, SQLiteIndexRegistry, PubMedAbstractIndexRepository, LiteratureLinkageService | The abstract index is exposed only through repository/service boundaries needed for local literature linkage. |
| DHP-005 | MeSH 2026 ontology with 355,016 descriptors and 994,699 entry terms — stored in a local SQLite index — accessible to normalization, term expansion, and ontology alignment layers only — retained until replaced by a local dataset update. | DatasetIngestionAndIndexingLayer, SQLiteIndexRegistry, MeSHOntologyRepository, TerminologyGroundingStage | MeSH data access is constrained to ontology and term-expansion stages rather than UI or policy layers. |
| DHP-006 | FAERS one-year adverse event dataset with over 470,000 drug-reaction association records — stored in a local SQLite index — accessible to adverse event aggregation and evidence composition layers only — retained until replaced by a local dataset update. | DatasetIngestionAndIndexingLayer, SQLiteIndexRegistry, FAERSIndexRepository, AdverseEventAggregationService | FAERS records remain isolated from search and scan flows and are consumed only for adverse-event aggregation and downstream composition. |
| DHP-007 | Normalized ingredient terms, ontology mappings, term-expansion results, and co-occurrence query results — stored locally in transient analysis state or local caches only — accessible to normalization, retrieval, and aggregation layers only — retained no longer than needed for the active analysis and local cache policy. | IngredientNormalizationStage, TerminologyGroundingStage, EvidenceRetrievalCoordinator, EvidenceCacheStore | Intermediate mappings are kept in transient analysis state or cache records keyed to explicit analyses, not in broader user-facing stores. |
| DHP-008 | Personal-library supplement records, scan metadata, and provenance annotations — stored locally on device in app-managed user storage — accessible to personal-library, search, scan-processing, and analysis-session components only — retained until the user deletes the record or the app data is removed. | PersonalLibraryRepository, LocalUserDataStore, PersonalLibraryInterface | Library persistence stays in app-managed local storage and is surfaced only through repository/session flows. |
| DHP-009 | Evidence cache entries and generated analysis summaries — stored locally only — accessible to evidence integration, analysis orchestration, and presentation layers only — retained according to local cache and app-state lifecycles without external transmission. | EvidenceCacheStore, AnalysisOrchestrationCoordinator, AnalysisPresentationInterface, LocalUserDataStore | Retrieval bundles and reviewed analysis outputs are cached locally and exposed only to orchestration and presentation paths. |
| DHP-010 | Boundary logs and traceability events — stored locally if logging persistence is enabled — accessible only to internal diagnostics and testing workflows — retained according to a local diagnostic retention policy. | BoundaryEventLogger | Boundary logs are kept separate from analytical stores and are written solely for diagnostics and traceability. |
| DHP-011 | All user inputs, public dataset indices, intermediate AI outputs, and generated evidence summaries — must not be transmitted to external services — accessible only within local app components — retained under local-only storage policies. | AppShellAndNavigation, SQLiteIndexRegistry, AnalysisOrchestrationCoordinator, LocalUserDataStore | The architecture has no runtime dependency on remote transport for scanning, search, normalization, retrieval, composition, caching, or presentation. |

### 3.1 Design Decisions Log
DD-001: Replace the current JSON-seeded evidence retrieval path with a DatasetIngestionAndIndexingLayer plus four SQLite-backed repositories. — Rationale: the updated requirements explicitly require local indexed DSLD, PubMed-derived, MeSH 2026, and FAERS datasets with deterministic SQLite access. — Traces To: FR-007, FR-008, FR-009, FR-010, FR-011

DD-002: Keep the current app shell, scan flow, discovery search, personal library, provenance, storage, and analysis presentation surfaces, but re-center them around a layered orchestration pipeline. — Rationale: preserves continuity with the existing repo structure while satisfying the new stage-separation requirement. — Traces To: FR-003, FR-004, FR-032

DD-003: Introduce explicit structured record contracts between OCR, entity recognition, normalization, terminology grounding, retrieval, composition, and policy review stages. — Rationale: prevents cross-layer leakage and makes the system directly consumable by ImplementationAgent as bounded modules. — Traces To: FR-003, FR-004, AI-SC-011

DD-004: Separate EvidenceCompositionService from PolicyEnforcementService with a mandatory review handoff before presentation. — Rationale: enforces analytical and policy separation and avoids blending retrieval logic with user-facing judgment. — Traces To: FR-021, FR-022, AI-SC-008, AI-SC-012

DD-005: Run literature linkage only after normalization and MeSH grounding, and run FAERS aggregation as a parallel but distinct evidence stream. — Rationale: satisfies the required ordering and preserves separate literature versus adverse-event aggregation before summary composition. — Traces To: FR-015, FR-016

DD-006: Scope every analysis to AnalysisSessionManager selections only, with no autonomous supplement, condition, or patient-context expansion. — Rationale: preserves the decision-support boundary and prevents the system from expanding beyond explicit user intent. — Traces To: FR-019, FR-025, FR-031, AI-SC-014

DD-007: Preserve source separation among personal-library data, reference-database data, public evidence indices, and generated summaries by enforcing provenance at repository and evidence-service boundaries. — Rationale: the target system must remain evidence-indexed and auditable rather than flattening all sources into a single opaque store. — Traces To: FR-017, FR-018, UI-007

DD-008: Treat boundary logging as a diagnostic side channel only, never as input to normalization, retrieval, composition, or policy decisions. — Rationale: preserves traceability without creating a secondary analytical signal path. — Traces To: FR-030, DHP-010

DD-009: Keep all runtime processing, storage, caching, and policy review local to the device, with no runtime network transport dependency. — Rationale: the updated requirements prohibit outbound transmission of analysis inputs and outputs. — Traces To: FR-027, FR-028, API-008, AI-SC-010, DHP-011

DD-010: Ground ReferenceDatabaseRepository in local DSLD-backed and local reference assets rather than preserving the current lightweight JSON seed model as the long-term analysis substrate. — Rationale: the prior baseline is adequate for bootstrapping but does not meet the target evidence-indexed architecture. — Traces To: FR-007, FR-011, FR-032