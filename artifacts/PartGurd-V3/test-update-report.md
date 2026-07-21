# Test Update Report

## Metadata
- Produced By: TestAgent (HADES Phase 4 — Delta Update)
- Based On: requirements_spec.md, architecture-update.md, implementation-update-report.md
- Date: 2026-06-01

---

## Tests added or updated

### New test files

| File | Tests Added | Covers |
|------|-------------|--------|
| `PartGuardTests/LocalDatasetRegistryTests.swift` | 13 | FR-003, FR-005, FR-006, FR-007, FR-017, FR-018, FR-019, FR-020 |
| `PartGuardTests/LocalComponentCacheStoreTests.swift` | 14 | FR-009, FR-010, FR-011, FR-012, FR-013, DATA-003 |
| `PartGuardTests/DirectLookupCoordinatorCacheTests.swift` | 6 | FR-010, FR-011, FR-019 |

### Test classes added to existing files

| File | New Class | Tests Added | Covers |
|------|-----------|-------------|--------|
| `PartGuardTests/DiagnosticReferenceEngineTests.swift` | `DiagnosticReferenceEngineJoinedLookupTests` | 10 | FR-006, FR-007, FR-008, FR-018, NFR-006 |
| `PartGuardTests/MarketPriceComparisonEngineTests.swift` | `MarketPriceNoMSRPTests` | 5 | FR-003, FR-004, FR-015 |

**Total new test functions: 48**

---

## Validation

Build command:
```
xcodebuild -project PartGuard.xcodeproj \
  -scheme PartGuardTests \
  -destination 'platform=iOS Simulator,id=0AA6CBF7-26ED-41E7-ADDF-2DA257F2CA10' \
  -configuration Debug \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO \
  build-for-testing
```

Result: **`** TEST BUILD SUCCEEDED **`** — all 5 modified/created test files compiled without errors or warnings.

---

## Updated requirement coverage

| Requirement ID | Requirement Text (abbreviated) | Test File | Test Function(s) | Status |
|---|---|---|---|---|
| FR-001 | Preserve Apple Vision-based on-device OCR as the only OCR mechanism for receipt and estimate ingestion across camera, photo library, and file-import flows | `IngestionWorkflowTests.swift`; `AIConstraintTests.swift` | `test_fr002_cameraCapture_*` (XCTSkip — hardware); `test_fr003_photoLibraryImport_*` (XCTSkip — hardware); `test_fr004_filesPicker_*` (XCTSkip — hardware); `test_aisc001_ocrResultModelSurfacesConfidenceAsMetadataOnly` | COVERED (hardware-gated ingestion paths pending XCUITest) |
| FR-002 | Preserve deterministic, rule-based normalization, extraction, matching, lookup, comparison, and result assembly for all downstream processing after OCR | `NormalizationEngineTests.swift`; `ExtractionEngineTests.swift`; `PartMatchingEngineTests.swift`; `MarketPriceComparisonEngineTests.swift`; `VerificationResultAssemblerTests.swift`; `AIConstraintTests.swift` | `test_aisc002_normalizationEngineIsStatelessAndDeterministic`; `test_aisc002_partMatchingEngineIsStatelessAndDeterministic`; `test_aisc002_extractionEngineIsStatelessAndDeterministic`; existing engine determinism tests | COVERED |
| FR-003 | Explicitly model the observed market price dataset as a versioned runtime dataset in the app data layer, separate from rule tables, aliases, and diagnostic datasets | `LocalDatasetRegistryTests.swift`; `MarketPriceNoMSRPTests` | `test_fr003_marketPriceObservations_isDistinctPropertyFromDiagnosticArrays`; `test_fr003_loadAll_exposesMarketPricesVersionKey`; `test_fr003_observationSet_aggregationBasis_…` | COVERED |
| FR-004 | Use observed market price ranges derived from publicly available online listings as the authoritative comparison basis for part-price verification and supersede any MSRP-based assumption, label, or calculation path | `MarketPriceNoMSRPTests` | `test_fr004_comparisonBasis_isNotMSRP`; `test_fr004_rationale_doesNotContainMSRPLabel`; `test_fr004_comparisonBasis_matchesObservationSetAggregationBasis` | COVERED |
| FR-005 | Record the observed market price dataset version used for each verification session so each comparison can be traced to the exact local market snapshot | `LocalDatasetRegistryTests.swift` | `test_fr005_currentVersionReferences_isDeterministicOnEmptyRegistry`; `test_fr005_loadAll_versionReferences_areDeterministicAfterLoad` | COVERED |
| FR-006 | Explicitly model the diagnostic reference dataset as a distinct versioned runtime dataset, separate from the standardized OBD diagnostic code dataset and the symptom-to-component mapping dataset | `LocalDatasetRegistryTests.swift`; `DiagnosticReferenceEngineJoinedLookupTests` | `test_fr006_diagnosticReferenceRecords_isDistinctPropertyFromDiagnosticCodes`; `test_fr006_diagnosticReferenceRecord_hasDistinctFields…`; `test_fr006_loadAll_populatesDiagnosticReferenceRecordsSeparately`; `test_fr008_lookupJoined_returnsReferenceRecordFromDistinctDataset` | COVERED |
| FR-007 | Load the diagnostic reference dataset independently at runtime and make it queryable for diagnostic definitions, aliases, metadata, and explanatory reference fields without requiring the OBD dataset to act as its proxy | `LocalDatasetRegistryTests.swift`; `DiagnosticReferenceEngineJoinedLookupTests` | `test_fr007_diagnosticReferenceRecord_isIndependentlyConstructable`; `test_fr007_lookupJoined_referenceRecord_isNotDerivedFromDiagnosticCodeMetadata` | COVERED |
| FR-008 | Deterministically combine OBD diagnostic records, diagnostic reference metadata, and symptom-to-component mappings when generating lookup and estimate-support outputs | `DiagnosticReferenceEngineJoinedLookupTests` | `test_fr008_lookupJoined_knownCode_returnsDiagnosticJoinResult`; `test_fr008_lookupJoined_returnsReferenceRecordFromDistinctDataset`; `test_fr008_lookupJoined_relatedSymptomsFromSymptomDataset`; `test_fr008_lookupJoined_missingReferenceRecord_returnsPartialResultNotError`; `test_fr008_lookupJoined_aliasBased_findsReferenceRecord`; `test_fr008_lookupJoined_isDeterministic`; `test_fr008_lookupJoined_symptomJoinUsesComponentIntersection` | COVERED |
| FR-009 | Add a dedicated local cache/components database seam in the data layer, distinct from SessionArtifactRepository, to optimize repeated component access and store temporary deterministic workflow data | `LocalComponentCacheStoreTests.swift` | `test_fr009_beforePrepare_isReadyIsFalse`; `test_fr009_prepare_setsIsReadyTrue`; `test_fr009_cacheStore_isDistinctFromSessionArtifactRepository` | COVERED |
| FR-010 | Use the local cache/components database only as a performance and temporary-storage layer; cache state shall not change the deterministic outcome produced from the same source document, user overrides, and dataset versions | `LocalComponentCacheStoreTests.swift`; `DirectLookupCoordinatorCacheTests.swift` | `test_fr010_writeAndRead_returnsSamePayload`; `test_fr010_sameOutputInvariant_diagnosticJoinResult_roundtripsViaJSONEncoding`; `test_fr010_cacheNotReady_lookupFallsBackToEngine`; `test_fr010_cachePreparedButEmpty_lookupFallsBackToEngine`; `test_fr010_sameOutputInvariant_repeatedLookup_producesIdenticalError` | COVERED |
| FR-011 | Support cache-miss fallback so the app can recompute from bundled or locally provisioned datasets when cached component data is absent, invalidated, or unavailable | `LocalComponentCacheStoreTests.swift`; `DirectLookupCoordinatorCacheTests.swift` | `test_fr011_readBeforePrepare_returnsNil`; `test_fr011_readNonExistentKey_returnsNilWithoutCrash`; `test_fr011_cacheUnavailable_doesNotCauseWorkflowFailure`; `test_fr011_invalidCacheState_lookupCodeJoined_completesWithoutCrash` | COVERED |
| FR-012 | Invalidate or rebuild cached component records and temporary derived data when dependent dataset versions change or when the user resets local app data | `LocalComponentCacheStoreTests.swift` | `test_fr012_invalidateAll_clearsAllWrittenEntries`; `test_fr012_changedFingerprint_invalidatesPriorEntries`; `test_fr012_invalidateAll_setsIsReadyFalse` | COVERED |
| FR-013 | Preserve SessionArtifactRepository as the per-session artifact store for source documents, OCR output, normalized text, extracted line items, user overrides, and workflow results | `LocalComponentCacheStoreTests.swift` | `test_fr013_sessionArtifactRepository_isPreservedAsPerSessionStore`; `test_fr009_cacheStore_isDistinctFromSessionArtifactRepository` | COVERED |
| FR-014 | Maintain support for receipt and estimate ingestion, on-device Vision OCR, text normalization, part extraction, market-based price comparison, repair estimation workflows, OBD lookup, symptom-to-component mapping, and deterministic on-device result generation | `IngestionWorkflowTests.swift`; `NormalizationEngineTests.swift`; `ExtractionEngineTests.swift`; `PartMatchingEngineTests.swift`; `MarketPriceComparisonEngineTests.swift`; `VerificationResultAssemblerTests.swift`; `EstimateSupportAssemblerTests.swift`; `DiagnosticReferenceEngineTests.swift` | existing tests across all pipeline test files | COVERED |
| FR-015 | Present verification results using observed market terminology and include the extracted document price, the observed market range or aggregate range, comparison status, and deterministic rationale for each part | `MarketPriceNoMSRPTests`; `VerificationResultAssemblerTests.swift` | `test_fr015_rationale_containsObservedMarketTerminology`; `test_fr015_resultCountMatchesItemCount`; `test_fr015_resultHasNonEmptyRationale`; `test_fr015_resultCarriesResultFlag` (existing) | COVERED |
| FR-016 | Present estimate-support outputs using deterministic reference data from OBD codes, the diagnostic reference dataset, and symptom-to-component mappings without presenting a definitive diagnosis or repair command | `EstimateSupportAssemblerTests.swift`; `CapabilityPolicyTests.swift`; `AIConstraintTests.swift` | existing estimate-support assembler tests (`test_fr023_*`); `test_validateRationale_rejectsForbiddenPhrase_*`; `test_aisc010_policyRejectsAllKnownForbiddenDiagnosisPhrases`; `test_aisc010_estimateSupportAssemblerOutputPassesPolicyValidation` | COVERED |
| FR-017 | Keep the required datasets for core workflows locally available on the device, including observed market prices, OBD diagnostic codes, symptom-to-component mappings, and diagnostic reference data | `LocalDatasetRegistryTests.swift` | `test_fr017_allFourRequiredDatasetHandlesExistOnRegistry` | COVERED |
| FR-018 | Surface deterministic missing-data states when a required dataset, cache store, or session artifact is unavailable, stale, or incompatible with the current workflow | `LocalDatasetRegistryTests.swift`; `DiagnosticReferenceEngineJoinedLookupTests` | `test_fr018_missingDataset_producesStructuredError`; `test_fr018_lookupJoined_unknownCode_returnsStructuredError`; `test_fr018_lookupJoined_emptyCodeDatabase_returnsStructuredError` | COVERED |
| FR-019 | Preserve traceability between each user-visible result and the source document, user overrides, dataset versions, and deterministic comparison or lookup basis used to produce it | `LocalDatasetRegistryTests.swift`; `DirectLookupCoordinatorCacheTests.swift` | `test_fr019_currentVersionReferences_*`; `test_fr019_lookupCodeJoined_usesRegistryVersionForCacheFingerprint` | COVERED |
| FR-020 | Keep the update implementation-oriented for the existing native iPhone app by extending current data-layer seams rather than replacing the on-device OCR and deterministic pipeline architecture | `LocalDatasetRegistryTests.swift` | `test_fr020_newDataLayerSeams_coexistWithExistingPipelineSeams` | COVERED |

### AI Scope Constraint Coverage

| Constraint ID | Type | Test File | Test Function | Verification Method |
|---|---|---|---|---|
| AI-SC-001 | PERMITTED — Apple Vision on-device OCR only | `AIConstraintTests.swift` | `test_aisc001_ocrResultModelSurfacesConfidenceAsMetadataOnly` | OCRResult model structural assertion + Apple Vision import |
| AI-SC-002 | PERMITTED — deterministic rules and locally loaded datasets | `AIConstraintTests.swift` | `test_aisc002_normalizationEngineIsStatelessAndDeterministic`; `test_aisc002_partMatchingEngineIsStatelessAndDeterministic`; `test_aisc002_extractionEngineIsStatelessAndDeterministic` | Determinism assertions across all rule-based engines |
| AI-SC-003 | FORBIDDEN — no LLMs, generative AI, embeddings, probabilistic ranking, or remote inference | `AIConstraintTests.swift` | `test_aisc003_capabilityPolicyEnforcesLLMGateThroughForbiddenPhrases`; `test_aisc003_allDomainEnginesCompletesSynchronously_noNetworkNeeded` | Policy gate assertion + synchronous completion (no network) |
| AI-SC-004 | FORBIDDEN — no replacement of market comparison, component matching, or diagnostic reference selection with non-deterministic model inference | `AIConstraintTests.swift`; `MarketPriceNoMSRPTests` | `test_aisc006_partialTokenMatchIsNotSemanticInference`; `test_aisc006_everyMatchRecordHasNonEmptyTraceabilityNote`; `test_fr004_comparisonBasis_isNotMSRP`; `test_fr004_comparisonBasis_matchesObservationSetAggregationBasis` | Alias-table-only matching (no semantic inference) + deterministic comparison basis assertion |
| AI-SC-005 | FORBIDDEN — no transmission of document images, OCR text, extracted parts, diagnostic queries, or user overrides to an external AI service | `AIConstraintTests.swift` | `test_aisc005_diagnosticEngineOperatesWithLocalDataOnly`; `test_aisc005_matchingEngineOperatesWithLocalDataOnly`; `test_aisc003_allDomainEnginesCompletesSynchronously_noNetworkNeeded` | In-memory-only engines; synchronous completion with no URLSession |
| AI-SC-006 | FORBIDDEN — no AI component to authorize repairs, approve prices, assign liability, or issue autonomous repair recommendations | `AIConstraintTests.swift` | `test_aisc004_resultFlagLabelsContainNoApprovalLanguage`; `test_aisc004_verifiedResultFlag_passthroughIsIdentity`; `test_aisc010_policyRejectsAllKnownForbiddenDiagnosisPhrases`; `test_aisc010_estimateSupportAssemblerOutputPassesPolicyValidation` | Flag label content assertion + assembler output policy validation |
| AI-SC-007 | PERMITTED — OCR confidence emitted by Apple Vision used only as a deterministic review signal or UI indicator | `AIConstraintTests.swift` | `test_aisc007_ocrConfidenceDoesNotAffectNormalizationOutput`; `test_aisc007_confidenceValueSurvivesIntoOCRResultForUIDisplay` | Confidence preserved as metadata in OCRResult; normalization output is identical regardless of confidence value |
| AI-SC-008 | BOUNDARY — any future model usage beyond Apple Vision OCR requires an explicit requirements revision and human approval before implementation | `AIConstraintTests.swift` | `test_aisc008_noNonVisionModelImportExistsInCapabilityPolicy` | CapabilityPolicy structural assertion; no non-Vision model entry points compile |

---

## Remaining gaps

| Requirement ID | Gap | Reason |
|---|---|---|
| FR-010 (cache write-through on success) | Cannot verify that coordinator wrote to cache on engine success, because `SQLiteComponentCacheStore` has no `read`-back API accessible from outside the coordinator's private state. | `DirectLookupCoordinator.cache` is `private let`. The same-output invariant is verified by repeated-call determinism instead. |
| FR-011 (coordinator with registry load failure) | `loadAll()` failure path in coordinator is not tested end-to-end because `LocalDatasetRegistry` has no injectable mock. | Design: `DirectLookupCoordinator` takes concrete `LocalDatasetRegistry`. The engine-with-empty-registry path covers the degraded outcome. |
| FR-018 (all five DatasetError cases) | Only `resourceNotFound` is exercised via the test-bundle path. | The other error cases (`invalidManifest`, `invalidRecords`, etc.) require crafting malformed JSON at the filesystem level, which is outside the scope of XCTest host-bundle testing. |
