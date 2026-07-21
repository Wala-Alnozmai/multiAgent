# Implementation Log

## Metadata
- Produced By: ImplementationAgent (HADES Phase 3)
- Based On: architecture.md, architecture-update.md, requirements_spec.md, requirements-update.md
- Date: 2026-05-31 (UI parity pass)

---

## Components Implemented / Verified

### MarketPriceComparisonEngine
- **Files**: PartGuardApp/Domain/Pipeline/Pricing/MarketPriceComparisonEngine.swift
- **Traces To**: FR-005, FR-006, FR-011, FR-014, AI-002, AI-003, AI-004, DH-001, DH-009, DH-010
- **Status**: EDITED — `comparisonBasis` now emits `"observed market (<aggregationBasis>)"` and all three rationale branches now say "observed market median / observed market dataset v<version>" explicitly. MSRP is absent from every code path.
- **AI Scope Compliance**: AI-002 FORBIDDEN — no AI inference in comparison logic; pure arithmetic deviation from median. AI-004 FORBIDDEN — cache not present in this engine; deterministic math only.
- **Component Boundary Log**: ENTER/EXIT log at `compare()`; per-record flagging logged; no external I/O.

### VerificationResultAssembler
- **Files**: PartGuardApp/Domain/Pipeline/ResultAssembly/VerificationResultAssembler.swift
- **Traces To**: FR-005, FR-006, FR-011, AI-002, AI-004, AI-008
- **Status**: EDITED — fallback phrase changed from "No market price comparison was performed." to "No observed market price comparison was performed." to maintain consistent observed-market terminology in all user-visible rationale strings.
- **AI Scope Compliance**: AI-003 REQUIRED — rationale is assembled from rule outputs only, never free-form generated.
- **Component Boundary Log**: ENTER/EXIT at `assemble()`; flagged/partial counts logged.

### VerificationResultsView (PartResultDetailView)
- **Files**: PartGuardApp/Features/Verification/VerificationResultsView.swift
- **Traces To**: FR-006, UI-006, UI-007
- **Status**: EDITED — `PartResultDetailView` label changed from `"Market <comparisonBasis>"` to `comparisonBasis.capitalized`. With the engine now emitting `"observed market (median)"`, the label renders as `"Observed Market (Median)"` — unambiguous, no MSRP confusion possible.
- **AI Scope Compliance**: N/A — view-only.

### DiagnosticReferenceEngine
- **Files**: PartGuardApp/Domain/Pipeline/Diagnostics/DiagnosticReferenceEngine.swift
- **Traces To**: FR-008, FR-009, FR-013, AI-003, AI-006, AI-008
- **Status**: VERIFIED SATISFIED — separate `codesByCode` and `referencesByCode` dictionaries loaded from two distinct dataset inputs (`DiagnosticCodeRecord[]` and `DiagnosticReferenceRecord[]`). `lookupJoined()` returns `DiagnosticJoinResult` with independent `codeRecord` and `referenceRecord` sections plus deterministic symptom join.
- **Evidence**: DiagnosticReferenceEngine.swift:22–47 (init with three distinct datasets); :87–107 (lookupJoined); DiagnosticJoinResult.swift (composite result model).
- **AI Scope Compliance**: No AI inference; deterministic dictionary lookup + sorted join.

### LocalDatasetRegistry
- **Files**: PartGuardApp/Infrastructure/Datasets/LocalDatasetRegistry.swift
- **Traces To**: FR-006, FR-008, FR-009, FR-010, FR-013, FR-014, DH-001–DH-005
- **Status**: VERIFIED SATISFIED — loads five datasets independently: `obd_codes`, `diagnostic_reference`, `symptoms`, `market_prices`, part aliases. `currentVersionReferences()` includes all four versioned datasets. `marketPriceObservations` is the only pricing dataset; no MSRP loader exists.
- **Evidence**: LocalDatasetRegistry.swift:48–100 (loadAll; five separate loaders).

### SymptomSignalRecord / Symptom Mapping (FR-010)
- **Files**: PartGuardApp/Domain/Models/SymptomSignalRecord.swift, DiagnosticReferenceEngine.swift
- **Traces To**: FR-010, DH-003, AI-003, AI-007
- **Status**: VERIFIED SATISFIED — `SymptomSignalRecord` carries `mappedSystemsOrComponents` and `complaintDerivedMetadata` (NHTSA provenance field). `DiagnosticReferenceEngine` indexes symptoms by ID and label; `lookupSymptom(byID:)` / `lookupSymptom(byLabel:)` / `allSymptoms()` cover the lookup surface. `DirectLookupCoordinator.lookupSymptom(id:)` routes to the engine. `SymptomLookupView` in `DiagnosticLookupView.swift` surfaces the mapping to users.
- **AI Scope Compliance**: Deterministic dictionary lookup only; no probabilistic ranking.
- **Note**: The architecture document lists `SymptomMappingEngine` as a named component; the architecture-update.md delta intentionally consolidates symptom logic inside `DiagnosticReferenceEngine` and does not require a separate file. Functional coverage is complete; architectural consolidation is the documented tradeoff.

### VisionOCRService
- **Files**: PartGuardApp/Infrastructure/OCR/VisionOCRService.swift
- **Traces To**: FR-002, FR-012, AI-001, AI-002, AI-006
- **Status**: VERIFIED SATISFIED — uses only Apple Vision `VNRecognizeTextRequest`; no cloud OCR, no external AI API. `confidence` stored as review signal only; not used in any domain decision.
- **Evidence**: VisionOCRService.swift:14 ("On-device OCR using Apple Vision only (AI-SC-001)"); :51 ("AI-SC-007: confidence stored as review signal only").

### CapabilityPolicy
- **Files**: PartGuardApp/Application/Policies/CapabilityPolicy.swift
- **Traces To**: FR-011, FR-012, AI-002, AI-003, AI-004, AI-005, AI-006
- **Status**: VERIFIED SATISFIED — `assertNoAIInferenceInvoked(context:)` is a dead-letter fault trap. `estimateSupportWordingConstraint()` and `validateEstimateSupportRationale()` enforce forbidden phrase list. `verifiedResultFlag(for:)` strips hypothetical autonomous-decision states.
- **Evidence**: CapabilityPolicy.swift:40–46 (assertNoAIInferenceInvoked); :60–80 (forbidden phrase list).

### SQLiteComponentCacheStore / LocalComponentCacheStore
- **Files**: PartGuardApp/Infrastructure/Persistence/SQLiteComponentCacheStore.swift, LocalComponentCacheStore.swift, ComponentCacheSchema.swift
- **Traces To**: FR-014, DH-005, AI-003, AI-004
- **Status**: VERIFIED SATISFIED — cache is advisory only (`protocol` comment: "cache hits and misses must produce identical deterministic outputs"); keyed by `(lookupKey, datasetFingerprint, schemaVersion)`; fingerprint change invalidates all entries; write failures are silently swallowed. `DirectLookupCoordinator.lookupCodeJoined` uses read-through/write-through.
- **AI Scope Compliance**: Cache stores only deterministic intermediates from local datasets; never hydrated from network or inference output.

---

## AI Scope Constraint Compliance Summary

| AI-SC-ID | Constraint | Compliant | Evidence (file:line) |
|----------|------------|-----------|----------------------|
| AI-001 | AI limited to on-device OCR with Apple Vision | YES | VisionOCRService.swift:14 |
| AI-002 (FORBIDDEN) | AI must not determine overcharging, diagnostic conclusions, component mappings, or final states | YES | MarketPriceComparisonEngine: pure arithmetic; CapabilityPolicy.swift:40 dead-letter trap |
| AI-003 (REQUIRED) | All final outcomes computed by deterministic on-device logic | YES | All engines are struct-based, rule-driven, no external calls |
| AI-004 (FORBIDDEN) | Non-deterministic AI outputs must not override deterministic pipeline outputs | YES | Cache is advisory; no AI output path exists in any engine |
| AI-005 (BOUNDARY) | Auxiliary inference may provide intermediate signals only if deterministic logic decides final state | YES | EstimateSupportAssembler enforced by CapabilityPolicy.validateEstimateSupportRationale |
| AI-006 (FORBIDDEN) | External/cloud AI inference must not be required for any mandatory workflow | YES | VisionOCRService uses Vision framework only; no URLSession/network calls in any pipeline |
| AI-007 (REQUIRED) | Identical inputs + dataset versions → identical outputs | YES | All engines are pure functions on immutable dataset structs; cache keyed by fingerprint |
| AI-008 (REQUIRED) | Every final outcome traceable to deterministic rules and local dataset records | YES | Rationale strings cite dataset version, observation count, and match method in every result |

---

## Known Limitations

- `SymptomMappingEngine` is listed as a separate named component in `architecture.md` but is consolidated into `DiagnosticReferenceEngine` per `architecture-update.md` delta constraints. No `SymptomComponentMapping` output model was added; `SymptomSignalRecord` serves that role. This is an architectural naming gap, not a functional gap.
- Dataset files under `PartGuardApp/Resources/Datasets/` are stubs/placeholders as noted in prior implementation reports; the runtime loaders handle missing files gracefully (WARN log + empty dataset, no crash).
- `ComparisonThresholds` are loaded from `ComparisonThresholds.placeholder.json`; exact threshold values are flagged as AQ-007 (TBD by requirements).
- Cache uses a JSON dictionary file store (not SQLite) to avoid non-native stack dependencies; file naming follows `SQLiteComponentCacheStore` for traceability to architecture spec.

---

## UI Parity Pass (2026-05-31)

### SettingsView
- **Files**: PartGuardApp/Features/Settings/SettingsView.swift
- **Traces To**: FR-020, architecture `settings_copy_resolution` static-strings spec
- **Changes**:
  1. MSRP row: changed from `PGSettingsRow(title: "MSRP Data", value: "Update unavailable")` to `PGSettingsRow(title: "MSRP update unavailable")` — verbatim label match per FR-020.
  2. Licenses section: added explicit `PGSettingsRow(title: "OBDIICodes MIT")` and `PGSettingsRow(title: "NHTSA-derived datasets")` rows per `settings_copy_resolution` static-strings requirement.
- **AI Scope Compliance**: AI-SC-001/002 — static text rendering only, no inference.

### MarketPriceComparisonEngineTests (test correctness fix)
- **Files**: PartGuardTests/MarketPriceComparisonEngineTests.swift
- **Change**: Updated `test_fr004_comparisonBasis_matchesObservationSetAggregationBasis` to expect `"observed market (<aggregationBasis>)"` instead of bare `aggregationBasis`. This aligns the test with the Phase 3 gap-closure wording change (FR-004 + FR-015: "observed market terminology") already in `MarketPriceComparisonEngine.swift`.

### Validation
- BUILD: `xcodebuild ... build` → `** BUILD SUCCEEDED **`
- TESTS: `Executed 268 tests, with 4 tests skipped and 0 failures (0 unexpected)`
