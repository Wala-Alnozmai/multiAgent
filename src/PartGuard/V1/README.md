# PartGuard

Native iPhone app for on-device automotive repair receipt verification, estimate support, and OBD diagnostic lookup. All post-OCR logic is deterministic and rule-based; no LLM or external AI inference is used.

## Requirements

- Xcode 16+
- iOS 17+ deployment target (iOS 18 required for the `Tab` API used in `HomeView`)
- No third-party dependencies — Swift Package Manager is not used

## Build

```sh
# List available simulators
xcrun simctl list devices available

# Build for a simulator by device ID
xcodebuild \
  -project PartGuard.xcodeproj \
  -scheme PartGuard \
  -destination 'id=<SIMULATOR_UDID>' \
  -configuration Debug \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO \
  build
```

Replace `<SIMULATOR_UDID>` with a UDID from `xcrun simctl list`.  
The iPhone 16 simulator (iOS 18.x) is the recommended target.

## Run Tests

```sh
xcodebuild \
  -project PartGuard.xcodeproj \
  -scheme PartGuardTests \
  -destination 'id=<SIMULATOR_UDID>' \
  -configuration Debug \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO \
  build-for-testing test
```

Eleven unit-test files cover `AIConstraintTests`, `CapabilityPolicy`, `DiagnosticReferenceEngine`, `EstimateSupportAssembler`, `ExtractionEngine`, `IngestionWorkflow`, `MarketPriceComparisonEngine`, `NormalizationEngine`, `PartMatchingEngine`, `ReviewOverrideEngine`, and `VerificationResultAssembler`.

## Bundled Datasets

Read-only datasets live under `PartGuardApp/Resources/Datasets/`:

| Directory | Contents |
|---|---|
| `obd_codes/` | OBD-II standardized code records and manifest |
| `diagnostic_reference/` | Supplemental diagnostic reference records keyed by code (aliases, extended descriptions, technical notes) |
| `symptoms/` | Symptom signal records with mapped systems and components |
| `market_prices/` | Observed market price snapshots — the only authoritative price basis for verification |

All datasets include a `manifest.json` (name, version, record count, provenance) used for dataset-version traceability in session manifests.

## Local Component Cache Seam

`SQLiteComponentCacheStore` (under `PartGuardApp/Infrastructure/Persistence/`) provides an on-device advisory cache stored at `Application Support/ComponentCache/`.  
Key properties:
- Cache key = `(lookup_key, dataset_fingerprint, cache_schema_version)` — any dataset update automatically invalidates stale entries.
- Cache hits and misses produce identical deterministic outcomes; a cache failure degrades to recompute, never to workflow failure.
- Used in the direct diagnostic code joined-lookup path (`DirectLookupCoordinator.lookupCodeJoined`) as a read-through/write-through accelerator.
- Scope is intermediate deterministic artifacts only — never session documents, OCR output, or final results.

## Project Layout

```
PartGuardApp/
  App/               — entry point, environment
  Application/       — coordinators, policies
  Domain/            — pipeline engines, models, rule configs
  Features/          — SwiftUI views per workflow
  Infrastructure/    — OCR, ingestion, persistence, datasets
  Resources/         — Info.plist, bundled dataset directories
artifacts/           — HADES phase documents and implementation report
```

## Key Constraints

- OCR: Apple Vision only (`VNRecognizeTextRequest`), on-device.
- No LLM, no generative model, no external AI API calls (AI-SC-003, AI-SC-005).
- All matching, normalization, extraction, and result generation is deterministic rule-based Swift (AI-SC-006).
- Dataset files are read-only and bundled in the app resource directories.
