# functional_requirements
FR-001: Preserve Apple Vision-based on-device OCR as the only OCR mechanism for receipt and estimate ingestion across camera, photo library, and file-import flows.
FR-002: Preserve deterministic, rule-based normalization, extraction, matching, lookup, comparison, and result assembly for all downstream processing after OCR.
FR-003: Explicitly model the observed market price dataset as a versioned runtime dataset in the app data layer, separate from rule tables, aliases, and diagnostic datasets.
FR-004: Use observed market price ranges derived from publicly available online listings as the authoritative comparison basis for part-price verification and supersede any MSRP-based assumption, label, or calculation path.
FR-005: Record the observed market price dataset version used for each verification session so each comparison can be traced to the exact local market snapshot.
FR-006: Explicitly model the diagnostic reference dataset as a distinct versioned runtime dataset, separate from the standardized OBD diagnostic code dataset and the symptom-to-component mapping dataset.
FR-007: Load the diagnostic reference dataset independently at runtime and make it queryable for diagnostic definitions, aliases, metadata, and explanatory reference fields without requiring the OBD dataset to act as its proxy.
FR-008: Deterministically combine OBD diagnostic records, diagnostic reference metadata, and symptom-to-component mappings when generating lookup and estimate-support outputs.
FR-009: Add a dedicated local cache/components database seam in the data layer, distinct from SessionArtifactRepository, to optimize repeated component access and store temporary deterministic workflow data.
FR-010: Use the local cache/components database only as a performance and temporary-storage layer; cache state shall not change the deterministic outcome produced from the same source document, user overrides, and dataset versions.
FR-011: Support cache-miss fallback so the app can recompute from bundled or locally provisioned datasets when cached component data is absent, invalidated, or unavailable.
FR-012: Invalidate or rebuild cached component records and temporary derived data when dependent dataset versions change or when the user resets local app data.
FR-013: Preserve SessionArtifactRepository as the per-session artifact store for source documents, OCR output, normalized text, extracted line items, user overrides, and workflow results.
FR-014: Maintain support for receipt and estimate ingestion, on-device Vision OCR, text normalization, part extraction, market-based price comparison, repair estimation workflows, OBD lookup, symptom-to-component mapping, and deterministic on-device result generation.
FR-015: Present verification results using observed market terminology and include the extracted document price, the observed market range or aggregate range, comparison status, and deterministic rationale for each part.
FR-016: Present estimate-support outputs using deterministic reference data from OBD codes, the diagnostic reference dataset, and symptom-to-component mappings without presenting a definitive diagnosis or repair command.
FR-017: Keep the required datasets for core workflows locally available on the device, including observed market prices, OBD diagnostic codes, symptom-to-component mappings, and diagnostic reference data.
FR-018: Surface deterministic missing-data states when a required dataset, cache store, or session artifact is unavailable, stale, or incompatible with the current workflow.
FR-019: Preserve traceability between each user-visible result and the source document, user overrides, dataset versions, and deterministic comparison or lookup basis used to produce it.
FR-020: Keep the update implementation-oriented for the existing native iPhone app by extending current data-layer seams rather than replacing the on-device OCR and deterministic pipeline architecture.

# ai_scope_constraints
AI-SC-001: PERMITTED - Use Apple Vision on-device only for OCR of locally available receipt and estimate content.
AI-SC-002: PERMITTED - Use deterministic rules and locally loaded datasets for normalization, extraction, component matching, market comparison, diagnostic lookup, symptom mapping, and result assembly.
AI-SC-003: FORBIDDEN - Use LLMs, generative AI, embeddings, probabilistic ranking, or remote inference services in the core verification, estimate-support, lookup, or explanation paths.
AI-SC-004: FORBIDDEN - Replace observed market comparison, component matching, or diagnostic reference selection with non-deterministic model inference.
AI-SC-005: FORBIDDEN - Transmit document images, OCR text, extracted parts, diagnostic queries, or user overrides to an external AI service for core workflow execution.
AI-SC-006: FORBIDDEN - Use any AI component to authorize repairs, approve prices, assign liability, or issue autonomous repair recommendations.
AI-SC-007: PERMITTED - Use OCR confidence emitted by Apple Vision only as a deterministic review signal or UI indicator.
AI-SC-008: BOUNDARY - Any future model usage beyond Apple Vision OCR requires an explicit requirements revision and human approval before implementation or activation.

# data_handling_policies
DHP-001: Source receipt and estimate images or files - Store locally in the app sandbox as session artifacts only - Access limited to the current device user through the app and app-internal ingestion and OCR flows - Retention until user deletion or [UNSPECIFIED - NEEDS CLARIFICATION] session cleanup policy.
DHP-002: OCR output, normalized text, extracted line items, user overrides, and workflow results - Store locally as session-scoped artifacts through SessionArtifactRepository - Access limited to deterministic processing and on-device review screens - Retention until user deletion or [UNSPECIFIED - NEEDS CLARIFICATION] retention policy.
DHP-003: Observed market price dataset - Store locally as a read-only bundled or locally provisioned dataset snapshot - Access limited to deterministic price comparison, dataset version tracking, and result display - Retention until replaced by app update or dataset refresh.
DHP-004: Observed market price dataset provenance - Label and track as publicly available online-listing observations rather than MSRP or manufacturer pricing - Access limited to data-layer loading, traceability, and review surfaces - Retention with the dataset snapshot while installed.
DHP-005: OBD diagnostic code dataset - Store locally as a read-only standardized dataset - Access limited to lookup and estimate-support features - Retention until replaced by app update or dataset refresh.
DHP-006: Symptom-to-component mapping dataset - Store locally as a read-only dataset derived from NHTSA complaint records - Access limited to lookup and estimate-support features - Retention until replaced by app update or dataset refresh.
DHP-007: Diagnostic reference dataset - Store locally as a read-only dataset distinct from the OBD code and symptom datasets - Access limited to diagnostic lookup, estimate-support, and deterministic reference assembly - Retention until replaced by app update or dataset refresh.
DHP-008: Local cache/components database - Store locally as a writable on-device cache for canonical component records, lookup accelerators, and temporary deterministic workflow data - Access limited to the data layer and deterministic processing services - Retention until eviction, invalidation, user reset, or [UNSPECIFIED - NEEDS CLARIFICATION] cache policy.
DHP-009: Cached component records and temporary derived data - Invalidate when dependent dataset versions change or when the cache schema changes - Access limited to cache management and deterministic recomputation flows - Retention shall not outlive the validity of the dataset versions they depend on.
DHP-010: Dataset version references - Store locally with each processing session or equivalent traceability record - Access limited to on-device persistence and audit views - Retention for the life of the related session artifact.
DHP-011: Permissions for camera, photo library, and file access - Request only in response to explicit user action - Access limited to the selected ingestion path - Retain no permission-derived data beyond the user-selected local asset or session artifact.
DHP-012: Network access for core workflows - Not required once datasets are present on-device - Access policy for any future dataset refresh transport is [UNSPECIFIED - NEEDS CLARIFICATION] - Retention not applicable to the on-device processing path.

# interface_specifications
## user_interface_requirements
UI-001: Home and workflow entry surfaces - Preserve separate entry points for receipt verification, repair estimation support, and direct diagnostic lookup - Interaction model: tap-based selection into the existing native navigation flow.
UI-002: Review and verification results surfaces - Display observed market comparison wording and never label the comparison basis as MSRP - Interaction model: list and detail review with deterministic per-part rationale.
UI-003: Estimate-support and diagnostic lookup surfaces - Display standardized OBD code content, diagnostic reference metadata, and symptom-to-component mappings as separately attributable reference content - Interaction model: search, select, and inspect supporting details.
UI-004: Dataset and cache state surfaces - Display deterministic missing-dataset, stale-cache, or cache-rebuild-needed states when required local data is unavailable - Interaction model: informative state plus retry or return actions.
UI-005: Traceability surfaces - Allow the user to inspect source text, extracted values, and dataset-version-backed comparison or lookup rationale - Interaction model: drill-down detail from existing review and result screens.

## data_layer_interfaces
DATA-001: LocalDatasetRegistry or equivalent runtime dataset seam - App-internal inbound load of versioned local datasets - Data contract: separately load and expose queryable records and manifest versions for market_prices, obd_codes, symptoms, and diagnostic_reference.
DATA-002: SessionArtifactRepository - App-internal session persistence seam - Data contract: write and read per-session source documents, OCR artifacts, normalized documents, extracted line items, user overrides, result artifacts, and dataset-version references without becoming the reusable component cache.
DATA-003: Local cache/components database seam - App-internal writable cache seam - Data contract: keyed read and write, invalidation, rebuild, and version-aware lookup for canonical component data, lookup accelerators, and temporary deterministic artifacts.
DATA-004: Deterministic reference assembly boundary - App-internal domain seam - Data contract: combine OBD code records, diagnostic reference records, symptom mappings, and cached component data using deterministic joins only.

## external_api_and_framework_requirements
API-001: Apple Vision OCR framework - App-to-framework integration - Data contract: input is a locally available image or rendered page and output is recognized text, text regions, and Vision-provided confidence metadata.
API-002: iPhone camera, photo library, and Files picker integrations - App-to-device integrations - Data contract: input is a user-initiated capture or import request and output is a locally accessible asset for on-device OCR processing.
API-003: Public-listing-derived market data acquisition - Out of core runtime scope for the on-device app update - Data contract: the app consumes locally materialized observed market dataset snapshots; the external collection pipeline is [UNSPECIFIED - NEEDS CLARIFICATION].
API-004: External AI inference integration - Prohibited for core workflows - Data contract: no outbound AI inference contract is permitted for OCR beyond Apple Vision, normalization, extraction, matching, price comparison, lookup, or result generation.

## data_input_methods
INPUT-001: Camera capture, photo import, and file import - Receipt or estimate document content - Validation rules: require successful user selection or capture, locally readable content, and conversion to an OCR-processable representation.
INPUT-002: Manual field correction - Part names, quantities, prices, and related extracted fields - Validation rules: require type-valid values and explicit user confirmation before deterministic recomputation.
INPUT-003: OBD code lookup entry - Standardized diagnostic code string - Validation rules: require supported code formatting or exact deterministic normalization into a local dataset match.
INPUT-004: Symptom lookup entry or selection - Supported symptom signal identifier or label - Validation rules: require deterministic normalization into the local symptom vocabulary.
INPUT-005: Cache management triggers - Dataset version change, schema change, or explicit local reset event - Validation rules: require deterministic invalidation or rebuild before stale cached data can be reused.