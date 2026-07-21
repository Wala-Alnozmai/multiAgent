# component_diagram

This update preserves the current native iPhone architecture in `PartGuardApp/` and limits changes to the data layer and deterministic pipeline surfaces already present in the codebase. The existing SwiftUI views, `SessionCoordinator`, `DirectLookupCoordinator`, `VisionOCRService`, and `SessionArtifactRepository` remain the primary orchestration path. The required update is to make the observed market dataset explicitly authoritative, promote diagnostic reference data into a first-class runtime dataset, add a separate local component cache database seam, and ensure cache invalidation never changes deterministic outcomes.

## delta_graph

```mermaid
flowchart LR
  AppEnvironment[AppEnvironment<br/>composition root] --> LocalDatasetRegistry
    AppEnvironment --> LocalComponentCacheStore
    AppEnvironment --> SessionCoordinator
    AppEnvironment --> DirectLookupCoordinator

    SessionCoordinator --> SessionArtifactRepository
    SessionCoordinator --> PartMatchingEngine
    SessionCoordinator --> MarketPriceComparisonEngine
    SessionCoordinator --> DiagnosticReferenceEngine

    DirectLookupCoordinator --> DiagnosticReferenceEngine

    LocalDatasetRegistry -->|obd_codes| DiagnosticReferenceEngine
    LocalDatasetRegistry -->|diagnostic_reference| DiagnosticReferenceEngine
    LocalDatasetRegistry -->|symptoms| DiagnosticReferenceEngine
    LocalDatasetRegistry -->|market_prices| MarketPriceComparisonEngine
    LocalDatasetRegistry -->|part aliases and rules| PartMatchingEngine

    PartMatchingEngine <--> LocalComponentCacheStore
    DiagnosticReferenceEngine <--> LocalComponentCacheStore
    MarketPriceComparisonEngine <--> LocalComponentCacheStore
```

## module_boundaries

| Component | Status | Concrete boundary in current repo | Responsibility in the update | Implementation-grade notes |
| --- | --- | --- | --- | --- |
| `AppEnvironment` | Edit existing | `PartGuardApp/App/AppEnvironment.swift` | Continue as the only composition root, but wire the new cache seam alongside the existing registry and repository. | Add a `LocalComponentCacheStore` dependency at startup. Bootstrap order becomes: `LocalDatasetRegistry.loadAll()`, compute dataset fingerprint, validate or invalidate cache schema, then create coordinators with both registry and cache injected. |
| `LocalDatasetRegistry` | Edit existing | `PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift` | Remain the single runtime dataset registry, but expose four explicit versioned runtime datasets: `market_prices`, `obd_codes`, `symptoms`, and `diagnostic_reference`. | Keep `marketPriceObservations` as the authoritative comparison dataset. Add `diagnosticReferenceRecords` and `loadDiagnosticReference()`. `currentVersionReferences()` must include `diagnostic_reference` whenever present. Do not proxy diagnostic reference content through `DiagnosticCodeRecord.metadata`. |
| `Observed market dataset resource` | Keep existing, tighten contract | `PartGuardApp/Resources/Datasets/market_prices/manifest.json` and `PartGuardApp/Resources/Datasets/market_prices/records.json` | Remain the only runtime price basis for comparison results. | The app must treat this dataset as authoritative for verification output wording, rationale, and traceability. `aggregationBasis` may vary inside the dataset, but the source of truth remains the observed market snapshot, never MSRP or manufacturer pricing. |
| `Diagnostic reference dataset resource` | Add missing runtime data file and loader | `PartGuardApp/Resources/Datasets/diagnostic_reference/manifest.json` and new `PartGuardApp/Resources/Datasets/diagnostic_reference/records.json` | Become a distinct read-only runtime dataset for aliases, metadata, and explanatory reference fields. | The repo currently contains only `manifest.json` under `diagnostic_reference/`. Add `records.json` and a corresponding model such as `DiagnosticReferenceRecord` in `PartGuardApp/Domain/Models/`. This dataset must be queryable independently of `obd_codes`. |
| `DiagnosticReferenceEngine` | Edit existing | `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift` | Deterministically join three inputs instead of two: OBD code records, diagnostic reference records, and symptom mappings. | Update initializer to accept `diagnosticReferenceRecords` separately. For direct lookup, return a composite output with separate OBD and diagnostic-reference sections. For estimate support, join by normalized code and alias terms, then merge symptom mappings deterministically. Do not rely on `DiagnosticCodeRecord.metadata` as the authoritative diagnostic reference payload. |
| `Diagnostic lookup and estimate-support view models` | Edit existing models or add join models | `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift`, `PartGuardApp/Domain/Models/EstimateSupportResult.swift`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift` | Surface OBD content, diagnostic reference content, and symptom mappings as separately attributable sections. | `DiagnosticLookupView` currently renders `record.metadata` inline from `DiagnosticCodeRecord`. Replace that dependency with a composite lookup result that exposes `obdRecord`, `diagnosticReferenceRecord`, and related symptom or component mappings separately. Estimate-support output should follow the same separation. |
| `MarketPriceComparisonEngine` | Edit existing | `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift` | Continue deterministic comparison, but explicitly lock the comparison basis to the observed market dataset snapshot. | Keep median or range math deterministic. Emit comparison basis as an observed-market typed concept instead of a generic or user-editable label. The engine must never accept MSRP, manufacturer price, or network-fetched price input. Cache may accelerate reusable summaries, but the authoritative values still come from `market_prices`. |
| `Verification result assembly and UI` | Edit existing | `PartGuardApp/Domain/Pipeline/ResultAssembly/VerificationResultAssembler.swift`, `PartGuardApp/Features/Verification/VerificationResultsView.swift` | Present receipt outcomes using observed market terminology only. | Show extracted document price, observed market range or aggregate range, comparison status, and rationale. Preserve dataset-version traceability from the session manifest. If market data is missing or stale, emit a deterministic missing-data state instead of falling back to another price basis. |
| `PartMatchingEngine` | Edit existing | `PartGuardApp/Domain/Pipeline/Matching/` | Use the new cache seam as a read-through accelerator for canonical component lookups only. | The matching rules remain deterministic and continue to be derived from part aliases and normalization rules loaded through `LocalDatasetRegistry`. A cache hit can skip repeated normalization or alias expansion work, but the returned canonical match must equal the recomputed result for the same input and dataset fingerprint. |
| `LocalComponentCacheStore` | Add new seam | New files under `PartGuardApp/Infrastructure/Persistence/` or a new `PartGuardApp/Infrastructure/Cache/` folder. Recommended concrete files: `LocalComponentCacheStore.swift`, `SQLiteComponentCacheStore.swift`, `ComponentCacheSchema.swift`. | Provide a cache or components database distinct from `SessionArtifactRepository` for reusable deterministic component bundles and temporary workflow data. | Use a dedicated on-device store such as `Application Support/ComponentCache/component-cache.sqlite`. The store must not live inside the `Sessions/` tree and must not contain source documents, OCR artifacts, or final verification or estimate results. Recommended key: `(lookup_key, dataset_fingerprint, cache_schema_version)`. Recommended payloads: canonical component bundles, diagnostic join bundles, and market summary bundles. |
| `SessionArtifactRepository` | Keep existing, no cache scope | `PartGuardApp/Infrastructure/Persistence/SessionArtifactRepository.swift` | Remain the per-session artifact store only. | Keep persisting source documents, OCR output, normalized text, extracted items, user overrides, results, and dataset version references. Do not add reusable component cache data here. If a user resets local app data, session artifacts and cache can both be deleted, but they remain separate storage concerns and separate code paths. |
| `SessionCoordinator` | Edit existing | `PartGuardApp/Application/Coordinators/SessionCoordinator.swift` | Snapshot runtime dataset versions at session start, pass the dataset fingerprint into cache-aware engines, and surface deterministic stale or missing data states. | Continue to create `VerificationSession(datasetVersionReferences:)` at workflow start. Add a cache-aware path for receipt verification and estimate support: attempt cache read, fall back to recompute from registry, then optionally write-through to cache. Cache failure must degrade to recompute, not to workflow failure, unless the underlying dataset is also unavailable. |
| `DirectLookupCoordinator` | Edit existing | `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift` | Build lookup outputs from distinct runtime datasets and surface missing dataset states deterministically. | Inject `LocalComponentCacheStore` and initialize `DiagnosticReferenceEngine` with `diagnosticCodes`, `diagnosticReferenceRecords`, and `symptomSignals`. If `diagnostic_reference` is missing or incompatible, show a deterministic missing-data state instead of silently dropping the reference section. |

## required_file_additions

The following additions keep the update implementation-oriented and aligned to the current module layout.

| File or resource | Purpose |
| --- | --- |
| `PartGuardApp/Domain/Models/DiagnosticReferenceRecord.swift` | Represents the distinct diagnostic reference dataset payload keyed by normalized diagnostic code and optional aliases. |
| `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift` | Defines the cache interface used by coordinators and deterministic engines. |
| `PartGuardApp/Infrastructure/Persistence/SQLiteComponentCacheStore.swift` | Default on-device cache database implementation without introducing a non-native stack. |
| `PartGuardApp/Infrastructure/Persistence/ComponentCacheSchema.swift` | Centralizes cache schema version, dataset fingerprint rules, and invalidation policy. |
| `PartGuardApp/Resources/Datasets/diagnostic_reference/records.json` | Makes the existing diagnostic reference dataset directory loadable at runtime instead of manifest-only. |

# data_flow_spec

## flow_01_bootstrap_runtime_datasets_and_cache

- Source: `AppEnvironment.bootstrap()`.
- Destination: `LocalDatasetRegistry`, then `LocalComponentCacheStore`, then `SessionCoordinator` and `DirectLookupCoordinator`.
- Data contract:
  - Runtime dataset manifests and records for `market_prices`, `obd_codes`, `symptoms`, and `diagnostic_reference`.
  - Sorted dataset version map from `LocalDatasetRegistry.currentVersionReferences()`.
  - Derived `dataset_fingerprint`, computed deterministically from the sorted version map plus a fixed `cache_schema_version` string.
- Required behavior:
  - `LocalDatasetRegistry` loads all available runtime datasets and records per-dataset readiness.
  - `LocalComponentCacheStore.prepare(currentFingerprint:schemaVersion:)` compares the persisted fingerprint and schema version with the current values.
  - If the fingerprint or schema version changed, the cache store invalidates only cache tables or records derived from the old fingerprint before the coordinators become ready.
  - If `diagnostic_reference` is missing, the app still boots into a deterministic missing-data state for lookup and estimate-support flows rather than treating OBD data as its proxy.
- Concrete code seams:
  - `PartGuardApp/App/AppEnvironment.swift`
  - `PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift`
  - `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift`

## flow_02_receipt_verification_with_observed_market_authority

- Source: `SessionCoordinator.runReceiptVerification()`.
- Destination: `PartMatchingEngine`, `MarketPriceComparisonEngine`, `VerificationResultAssembler`, `VerificationResultsView`.
- Data contract:
  - Confirmed `ExtractedLineItem[]`.
  - Part alias and normalization rules from `LocalDatasetRegistry`.
  - `MarketPriceObservationSet[]` from the `market_prices` runtime dataset.
  - Session-level `datasetVersionReferences` persisted through `VerificationSession`.
  - Optional cached canonical component bundle or market summary bundle keyed by `(lookup_key, dataset_fingerprint, cache_schema_version)`.
- Required behavior:
  - The matching path may use the cache store to accelerate canonical component lookup, but must recompute from registry data on cache miss or invalidation.
  - `MarketPriceComparisonEngine` computes price comparison only from the observed market dataset snapshot and never falls back to MSRP, manufacturer price, or network data.
  - `VerificationResultAssembler` and `VerificationResultsView` use observed market terminology in all user-visible rationale and detail rows.
  - If `market_prices` is absent or incompatible with the current session fingerprint, emit a deterministic missing-data result instead of selecting another price source.
- Concrete code seams:
  - `PartGuardApp/Application/Coordinators/SessionCoordinator.swift`
  - `PartGuardApp/Domain/Pipeline/Matching/`
  - `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift`
  - `PartGuardApp/Domain/Pipeline/ResultAssembly/VerificationResultAssembler.swift`
  - `PartGuardApp/Features/Verification/VerificationResultsView.swift`

## flow_03_diagnostic_lookup_and_estimate_support_with_distinct_reference_dataset

- Source: `DirectLookupCoordinator.lookupCode()`, `DirectLookupCoordinator.lookupSymptom()`, and `SessionCoordinator.runEstimateSupport()`.
- Destination: `DiagnosticReferenceEngine`, then either `DiagnosticLookupView` or `EstimateSupportAssembler` and `EstimateSupportView`.
- Data contract:
  - `DiagnosticCodeRecord[]` from `obd_codes`.
  - `DiagnosticReferenceRecord[]` from `diagnostic_reference`.
  - `SymptomSignalRecord[]` from `symptoms`.
  - Optional cache entries for deterministic join results or canonical component bundles.
- Required behavior:
  - `DiagnosticReferenceEngine` queries OBD codes and diagnostic reference records independently, then joins them deterministically by normalized diagnostic code and alias set.
  - Symptom mappings remain a separate dataset input and are added after the code or alias join, not embedded inside diagnostic reference storage.
  - Direct lookup returns a composite result with separate OBD and diagnostic-reference sections so the UI can attribute fields correctly.
  - Estimate-support assembly uses the same joined reference data without turning it into diagnosis or repair commands.
  - If one dataset is missing, the engine returns a deterministic partial result describing which dataset was unavailable; it does not silently substitute fields from another dataset.
- Concrete code seams:
  - `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift`
  - `PartGuardApp/Application/Coordinators/SessionCoordinator.swift`
  - `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift`
  - `PartGuardApp/Domain/Pipeline/ResultAssembly/EstimateSupportAssembler.swift`
  - `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`
  - `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift`

## flow_04_cache_read_through_and_write_through_behavior

- Source: `PartMatchingEngine`, `DiagnosticReferenceEngine`, and `MarketPriceComparisonEngine`.
- Destination: `LocalComponentCacheStore`, then fallback to `LocalDatasetRegistry` if the cache cannot serve a valid entry.
- Data contract:
  - `lookup_key`: normalized item label, normalized diagnostic code, or canonical component key.
  - `dataset_fingerprint`: stable hash or stable concatenation of sorted dataset names and versions plus `cache_schema_version`.
  - `cache payload`: deterministic reusable intermediate artifact only, never a mutable session artifact.
- Required behavior:
  - On cache hit with matching fingerprint and schema version, return the cached deterministic intermediate artifact.
  - On cache miss, stale fingerprint, or incompatible schema version, recompute from `LocalDatasetRegistry`, then optionally write the exact deterministic intermediate artifact back to the cache.
  - Cache read or write failures degrade to recomputation from runtime datasets.
  - Final user-visible outputs remain authored by the deterministic engines and assemblers, not by the cache layer directly.
- Concrete code seams:
  - `PartGuardApp/Domain/Pipeline/Matching/`
  - `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift`
  - `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift`
  - `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift`

## flow_05_cache_invalidation_and_user_reset

- Source: dataset version change, cache schema version bump, or explicit local reset action.
- Destination: `LocalComponentCacheStore`, optionally `SessionArtifactRepository` if the reset scope includes session artifacts.
- Data contract:
  - Previous and current `dataset_fingerprint` values.
  - Previous and current `cache_schema_version` values.
  - Explicit reset scope: cache only, sessions only, or all local data.
- Required behavior:
  - Dataset version changes invalidate cache records derived from the old fingerprint before reuse.
  - Cache schema changes force a rebuild even if the dataset versions are unchanged.
  - User reset may clear both session artifacts and cache, but the code paths remain separate so cache eviction does not alter the semantics of session persistence.
  - After invalidation, the next workflow run recomputes from the bundled or locally provisioned datasets and repopulates the cache deterministically.
- Concrete code seams:
  - `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift`
  - `PartGuardApp/Infrastructure/Persistence/SessionArtifactRepository.swift`
  - `PartGuardApp/App/AppEnvironment.swift`

# constraint_map

| Requirement IDs | Constraint text | Enforced by | Implementation note | Concrete edit targets |
| --- | --- | --- | --- | --- |
| `FR-003`, `FR-004`, `FR-005`, `FR-015`, `DHP-003`, `DHP-004` | The observed market price dataset is the authoritative comparison basis and supersedes MSRP assumptions or any alternative price basis in verification flows. | `LocalDatasetRegistry`, `MarketPriceComparisonEngine`, `VerificationResultAssembler`, `VerificationResultsView` | Keep `market_prices` as the only comparison dataset accepted by the pricing engine. Represent comparison basis as observed-market snapshot plus aggregation method and dataset version. Persist the dataset version through `VerificationSession.datasetVersionReferences`. | `PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift`, `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift`, `PartGuardApp/Domain/Pipeline/ResultAssembly/VerificationResultAssembler.swift`, `PartGuardApp/Features/Verification/VerificationResultsView.swift` |
| `FR-006`, `FR-007`, `FR-008`, `FR-016`, `FR-017`, `DATA-001`, `DATA-004`, `UI-003` | Diagnostic reference data is a distinct runtime dataset concern and must not be represented only as metadata hanging off the OBD dataset. | `LocalDatasetRegistry`, `DiagnosticReferenceEngine`, `DirectLookupCoordinator`, `EstimateSupportAssembler`, diagnostic lookup and estimate-support UI | Add a separate `DiagnosticReferenceRecord` dataset and loader. Join it with OBD and symptom datasets deterministically at the engine boundary. Replace direct UI dependence on `DiagnosticCodeRecord.metadata` with a composite result model that attributes OBD fields and diagnostic reference fields separately. | `PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift`, `PartGuardApp/Domain/Models/DiagnosticReferenceRecord.swift`, `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift`, `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift`, `PartGuardApp/Domain/Pipeline/ResultAssembly/EstimateSupportAssembler.swift`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift`, `PartGuardApp/Resources/Datasets/diagnostic_reference/records.json` |
| `FR-009`, `FR-013`, `DATA-002`, `DATA-003`, `DHP-008` | A distinct local cache or components database seam must exist separately from `SessionArtifactRepository`. | `AppEnvironment`, `LocalComponentCacheStore`, `SessionCoordinator`, `SessionArtifactRepository` | Introduce a dedicated cache interface and a concrete on-device database implementation with its own storage root. Keep `SessionArtifactRepository` limited to session-scoped artifacts and version references. Do not co-mingle cache payloads with session artifact files. | `PartGuardApp/App/AppEnvironment.swift`, `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift`, `PartGuardApp/Infrastructure/Persistence/SQLiteComponentCacheStore.swift`, `PartGuardApp/Infrastructure/Persistence/SessionArtifactRepository.swift`, `PartGuardApp/Application/Coordinators/SessionCoordinator.swift` |
| `FR-010`, `FR-011`, `FR-012`, `INPUT-005`, `DHP-009`, `FR-019` | Cache state is advisory only and must not change the deterministic outcome produced from the same source document, user overrides, and dataset versions. | `PartMatchingEngine`, `DiagnosticReferenceEngine`, `MarketPriceComparisonEngine`, `LocalComponentCacheStore`, `SessionCoordinator` | Key every cache record by normalized lookup key, dataset fingerprint, and cache schema version. On miss or incompatibility, recompute from runtime datasets and write the identical deterministic intermediate artifact back to cache. Never treat cache content as a new source of truth. | `PartGuardApp/Domain/Pipeline/Matching/`, `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift`, `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift`, `PartGuardApp/Infrastructure/Persistence/ComponentCacheSchema.swift`, `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift`, `PartGuardApp/Application/Coordinators/SessionCoordinator.swift` |
| `FR-018`, `UI-004`, `UI-005`, `DHP-010` | Missing datasets, stale cache, or incompatible cache state must surface deterministic missing-data states while preserving traceability to dataset versions. | `LocalDatasetRegistry`, `SessionCoordinator`, `DirectLookupCoordinator`, result views | Keep version references in the session manifest. Add typed missing-data or partial-data states for missing `market_prices`, missing `diagnostic_reference`, and stale cache rebuilds. The UI should show why a result is partial and which dataset version set the workflow expected to use. | `PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift`, `PartGuardApp/Application/Coordinators/SessionCoordinator.swift`, `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift`, `PartGuardApp/Features/Verification/VerificationResultsView.swift`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift` |
| `AI-SC-002`, `AI-SC-003`, `AI-SC-004`, `AI-SC-005` | The new dataset and cache seams must remain local, deterministic, and non-generative. | `CapabilityPolicy`, all deterministic engines, `LocalComponentCacheStore` | The cache database can only store deterministic intermediates derived from local datasets. It must not be hydrated from network requests, embeddings, remote inference, or probabilistic ranking. The observed market and diagnostic reference joins remain rule-based and on-device. | `PartGuardApp/Application/Policies/CapabilityPolicy.swift`, `PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift`, `PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift`, `PartGuardApp/Infrastructure/Persistence/LocalComponentCacheStore.swift` |

## implementation_boundary_summary

- Keep the current native iOS stack, coordinators, and OCR flow unchanged.
- Extend `LocalDatasetRegistry` rather than replacing it.
- Add one new data model family for diagnostic reference records and one new persistence family for the component cache store.
- Preserve `SessionArtifactRepository` as the only session artifact owner.
- Make cache invalidation purely version-driven and schema-driven so deterministic outcomes are preserved on cache hit, cache miss, rebuild, and reset.