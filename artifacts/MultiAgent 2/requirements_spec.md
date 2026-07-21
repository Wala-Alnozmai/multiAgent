# Requirements Specification

## Metadata
- System Name: NutriCompass
- Version: 1.0
- Produced By: RequirementsAnalyst (HADES Phase 1)
- Date: 2026-04-19

## functional_requirements
FR-001: Ingest supplement label signals through an on-device OCR pipeline that accepts captured image payloads and produces structured extraction output for downstream processing.
FR-002: Support manual supplement discovery through a text search workflow that queries locally stored supplement records without requiring network access.
FR-003: Construct the processing pipeline as distinct stages for signal ingestion, ingredient normalization, terminology grounding, adverse event aggregation, literature linkage, evidence composition, and policy enforcement.
FR-004: Prevent cross-layer leakage by requiring each processing stage to consume and emit explicit structured data contracts rather than directly interpreting another layer's internal logic.
FR-005: Normalize extracted and manually entered ingredient terms against a structured ingredient ontology before evidence retrieval begins.
FR-006: Resolve normalized ingredient terms against a MeSH 2026 terminology index that includes descriptors and entry terms to support synonym expansion and terminology grounding.
FR-007: Maintain a locally indexed DSLD dataset containing 64,444 canonical ingredient entries as a primary supplement-ingredient reference source.
FR-008: Maintain a locally indexed PubMed-derived literature index containing 23,562 indexed abstracts for evidence linkage and retrieval.
FR-009: Maintain a locally indexed MeSH 2026 ontology store containing 355,016 descriptors and 994,699 entry terms linked to PubMed-indexed abstracts.
FR-010: Maintain a locally indexed FAERS adverse event store containing one full year of data with over 470,000 drug-reaction association records.
FR-011: Preprocess all four public datasets into local SQLite stores that support deterministic query access on device.
FR-012: Use the SQLite-backed local indices to perform MeSH-based term expansion during terminology grounding and evidence retrieval.
FR-013: Use the SQLite-backed local indices to perform co-occurrence retrieval across supplement ingredients, constituent compounds, literature terms, and adverse event records.
FR-014: Aggregate structured evidence by linking ingredient inputs to indexed associations among supplement ingredients, constituent compounds, reported clinical outcomes, and reported adverse outcomes.
FR-015: Retrieve literature evidence only after ingredient normalization and terminology grounding have completed for the current analysis request.
FR-016: Aggregate adverse event evidence separately from literature evidence before composing user-facing summaries.
FR-017: Preserve provenance for each evidence item by labeling the originating dataset or local repository source used in the analysis output.
FR-018: Preserve source separation between personal-library records, reference-database records, public dataset indices, and generated analysis summaries.
FR-019: Compose analysis output as evidence-linked findings, uncertainty notes, conflicting findings, and provenance citations for only the supplements explicitly selected by the user.
FR-020: Present gaps in evidence as documented absence of matched indexed records rather than inferred safety or efficacy conclusions.
FR-021: Enforce a dedicated policy layer that evaluates every analysis presentation before it is rendered to ensure the output remains non-prescriptive and evidence-linked.
FR-022: Prevent analytical logic components from directly generating prescriptive language, medical reasoning, safety judgments, treatment advice, or dosing recommendations.
FR-023: Allow AI-assisted OCR, entity recognition, semantic matching, and literature parsing only within the bounded processing stages assigned to those functions.
FR-024: Allow the app to save scanned supplements to the personal library using locally stored scan records and provenance metadata.
FR-025: Allow the app to add selected supplements from the personal library or reference database into an analysis session before running evidence aggregation.
FR-026: Render analysis results in a user-facing screen that displays boundary disclaimers, evidence levels, observed effects, uncertainty notes, and provenance citations.
FR-027: Keep all processing and storage local to the device for OCR artifacts, user records, dataset indices, normalized terms, cached evidence, and generated analysis output.
FR-028: Operate without transmitting supplement inputs, OCR text, normalized ingredients, evidence queries, or analysis outputs to external services. [UNSPECIFIED - NEEDS CLARIFICATION: no explicit telemetry or crash-reporting policy is stated in the target overview]
FR-029: Support local caching of retrieved evidence to reduce repeated analysis work while preserving source traceability and local-only processing.
FR-030: Log component-boundary events needed for traceability of ingestion, normalization, retrieval, aggregation, and policy enforcement without converting logs into a new analytical decision source. [UNSPECIFIED - NEEDS CLARIFICATION: log retention duration and redaction rules are not specified]
FR-031: Ensure the system remains a structured evidence-navigation and decision-support tool that does not perform autonomous medical reasoning or safety adjudication.
FR-032: Keep the requirements grounded to the current app shell, scan flow, discovery search, personal library, evidence services, provenance services, storage services, and analysis presentation flows already present in the repository.

## ai_scope_constraints
AI-SC-001: PERMITTED — Use AI components for on-device OCR of supplement labels from captured images.
AI-SC-002: PERMITTED — Use AI components for entity recognition over supplement label text and manually entered search terms to extract ingredient candidates.
AI-SC-003: PERMITTED — Use AI components for semantic matching between extracted ingredient candidates, ontology-backed ingredient records, and terminology indices.
AI-SC-004: PERMITTED — Use AI components for bounded literature parsing that converts indexed abstracts into structured evidence fields linked to provenance.
AI-SC-005: PERMITTED — Use deterministic local search, normalization, ontology lookup, evidence retrieval, and aggregation layers to organize public evidence for user-selected supplements.
AI-SC-006: FORBIDDEN — Do not generate diagnoses, treatment plans, dosing instructions, contraindications, medical clearances, or personalized safety recommendations.
AI-SC-007: FORBIDDEN — Do not infer that an ingredient or supplement is safe, unsafe, effective, ineffective, indicated, or contraindicated when the indexed evidence does not explicitly support that statement.
AI-SC-008: FORBIDDEN — Do not collapse evidence aggregation and policy enforcement into a single component that could blend analytical retrieval with user-facing judgment.
AI-SC-009: FORBIDDEN — Do not use AI outputs as autonomous decision authority for medical reasoning, safety adjudication, or prescriptive triage.
AI-SC-010: FORBIDDEN — Do not send OCR text, ingredient entities, normalized terms, literature snippets, adverse event matches, or analysis results to remote AI services.
AI-SC-011: BOUNDARY — AI-generated intermediate outputs must be converted into structured, reviewable records before they can be consumed by normalization, retrieval, or presentation layers.
AI-SC-012: BOUNDARY — The policy layer must review user-facing analysis content before display and must suppress or rewrite any content that crosses into prescriptive or medical-reasoning behavior.
AI-SC-013: BOUNDARY — Evidence summaries may describe documented observations, uncertainty, conflicts, and gaps, but they must remain linked to source provenance and must not be phrased as recommendations.
AI-SC-014: BOUNDARY — The system may support decision support for explicitly user-selected supplements only and must not autonomously expand the scope to unselected products, conditions, or patient-specific scenarios.

## data_handling_policies
DHP-001: Captured supplement label images and OCR text — stored locally on device only when needed for the scan workflow and saved-record support — accessible only to local scan-processing, storage, and review components — retained under the local scan and personal-library lifecycle. [UNSPECIFIED - NEEDS CLARIFICATION: exact deletion timing for unsaved scan artifacts is not stated]
DHP-002: Manual search queries and selected supplement records — processed locally through discovery search, personal library, and reference database components — accessible only to local search and analysis-session flows — retained only as required by local app state and saved record history. [UNSPECIFIED - NEEDS CLARIFICATION: exact persistence of raw search history is not specified]
DHP-003: DSLD ingredient dataset with 64,444 canonical ingredient entries — stored in a local SQLite index — accessible to normalization and reference retrieval layers only — retained until the bundled or provisioned dataset is replaced by a local update mechanism. [UNSPECIFIED - NEEDS CLARIFICATION: dataset refresh cadence is not specified]
DHP-004: PubMed-derived literature index with 23,562 indexed abstracts — stored in a local SQLite index — accessible to terminology grounding, literature linkage, and evidence retrieval layers only — retained until replaced by a local dataset update.
DHP-005: MeSH 2026 ontology with 355,016 descriptors and 994,699 entry terms — stored in a local SQLite index — accessible to normalization, term expansion, and ontology alignment layers only — retained until replaced by a local dataset update.
DHP-006: FAERS one-year adverse event dataset with over 470,000 drug-reaction association records — stored in a local SQLite index — accessible to adverse event aggregation and evidence composition layers only — retained until replaced by a local dataset update.
DHP-007: Normalized ingredient terms, ontology mappings, term-expansion results, and co-occurrence query results — stored locally in transient analysis state or local caches only — accessible to normalization, retrieval, and aggregation layers only — retained no longer than needed for the active analysis and local cache policy. [UNSPECIFIED - NEEDS CLARIFICATION: cache eviction policy is not specified]
DHP-008: Personal-library supplement records, scan metadata, and provenance annotations — stored locally on device in app-managed user storage — accessible to personal-library, search, scan-processing, and analysis-session components only — retained until the user deletes the record or the app data is removed.
DHP-009: Evidence cache entries and generated analysis summaries — stored locally only — accessible to evidence integration, analysis orchestration, and presentation layers only — retained according to local cache and app-state lifecycles without external transmission. [UNSPECIFIED - NEEDS CLARIFICATION: whether completed analyses must persist across launches is not specified]
DHP-010: Boundary logs and traceability events — stored locally if logging persistence is enabled — accessible only to internal diagnostics and testing workflows — retained according to a local diagnostic retention policy. [UNSPECIFIED - NEEDS CLARIFICATION: persistence and retention settings for logs are not specified]
DHP-011: All user inputs, public dataset indices, intermediate AI outputs, and generated evidence summaries — must not be transmitted to external services — accessible only within local app components — retained under local-only storage policies.

## interface_specifications
### 4.1 User Interface Requirements
UI-001: Scan capture screen — accept supplement label image capture or selection for on-device OCR ingestion — interaction model: user initiates capture and advances into local scan processing.
UI-002: Scan review screen — display OCR text, extracted ingredients, active compounds, dosage facts, formulation details, uncertainty markers, and candidate matches for the current draft — interaction model: user reviews extracted data before saving or adding to analysis.
UI-003: Discovery search screen — accept manual supplement search queries and display separated result groups for personal-library and reference-database matches — interaction model: user types a query and selects records locally.
UI-004: Personal library screen — display saved supplement records with provenance-aware metadata — interaction model: user browses previously saved local records and selects them for analysis.
UI-005: Analysis selection flow — allow the user to curate the set of supplements included in an analysis session — interaction model: user explicitly adds or removes selected records before running analysis.
UI-006: Analysis results screen — display a boundary disclaimer, documented findings, evidence level labels, observed effects, uncertainty notes, conflicting findings, global gaps, and provenance citations — interaction model: user reviews evidence-linked results without receiving prescriptive guidance.
UI-007: Provenance surfaces — preserve source labels distinguishing personal-library records, reference-database records, and public-evidence citations — interaction model: user can inspect where each displayed record or finding originated.
UI-008: Policy boundary messaging — present clear decision-support-only language anywhere analysis findings are shown — interaction model: user is informed that the system does not provide medical advice or safety judgments.

### 4.2 External API / Integration Requirements
API-001: On-device Vision or equivalent local OCR framework — inbound to the signal-ingestion layer — data contract: captured image payload in, recognized supplement-label text out.
API-002: DSLD local SQLite index — inbound to normalization and reference retrieval layers — data contract: canonical supplement ingredient entries, identifiers, and lookup metadata.
API-003: PubMed-derived local SQLite index — inbound to literature linkage and evidence retrieval layers — data contract: indexed abstract metadata and retrieval fields linked to terminology records.
API-004: MeSH 2026 local SQLite index — inbound to terminology grounding and ontology alignment layers — data contract: descriptors, entry terms, and abstract-linkage metadata for synonym expansion.
API-005: FAERS local SQLite index — inbound to adverse event aggregation layers — data contract: drug-reaction association records and related aggregation fields.
API-006: Local user storage subsystem — bidirectional with personal-library and scan-persistence layers — data contract: supplement records, provenance metadata, scan metadata, and optional retained images.
API-007: Local evidence cache — bidirectional with evidence retrieval and analysis orchestration layers — data contract: keyed evidence record collections derived from local indices.
API-008: Network transport — direction forbidden for runtime analysis operations — data contract: no outbound transmission of OCR content, ingredient entities, normalized terms, evidence queries, or analysis results.

### 4.3 Data Input Methods
INPUT-001: Captured image payload — supplement label image data — validation rules: image must be processable by the on-device OCR pipeline and remain local.
INPUT-002: Seeded or recognized OCR text — raw supplement-label text — validation rules: text must be transformed into structured extraction records before entering normalization or retrieval layers.
INPUT-003: Manual search query — free-text supplement name or ingredient term — validation rules: query must be processed only against local stores and must not trigger remote lookup.
INPUT-004: Selected supplement records — personal-library or reference-database entries chosen by the user — validation rules: only explicitly selected records may enter an analysis request.
INPUT-005: Normalized ingredient candidates — ontology-aligned ingredient identifiers and terms — validation rules: mappings must be derived from local normalization and MeSH grounding layers before evidence retrieval.
INPUT-006: Dataset update payloads — replacement SQLite-compatible public dataset snapshots — validation rules: datasets must correspond to the declared DSLD, PubMed-derived, MeSH 2026, and FAERS sources and must remain locally indexed. [UNSPECIFIED - NEEDS CLARIFICATION: no concrete update workflow is defined in the current repo or overview]