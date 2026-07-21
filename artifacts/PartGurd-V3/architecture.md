# Architecture Document

## component_diagram

### Metadata
- System Name: PartGuard iOS App
- Version: 1.0
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-05-31

### Component: AppBootstrapAndEnvironment
- **Responsibility**: Initialize existing coordinators, dataset registry, and policies, then launch the parity shell only after deterministic startup succeeds.
- **Inputs**: App launch event, bundled datasets/resources, capability policy configuration.
- **Outputs**: Ready app environment with injected `SessionCoordinator` and `DirectLookupCoordinator`.
- **Dependencies**: `PartGuardApp/App/PartGuardApp.swift`, `PartGuardApp/App/AppEnvironment.swift`, `LocalDatasetRegistry`, `CapabilityPolicy`.
- **Traces To**: FR-022, API-001, API-002, API-003, AI-SC-001, AI-SC-002.

### Component: RootShellNavigator
- **Responsibility**: Host the custom three-tab shell and the navigation stacks that contain Home, Diagnosis flow, existing import/scan flows, Garage, and Settings.
- **Inputs**: Tab selection events, Home CTA route intents, back-navigation events.
- **Outputs**: Active tab state, pushed/popped routes, visible in-scope screen.
- **Dependencies**: `RootNavigationView` in `PartGuardApp/Features/Home/HomeView.swift`, `PGTabBar`, `HomeParityScreen`, `DiagnosisFlowNavigator`, `GarageView`, `SettingsParityScreen`.
- **Traces To**: FR-006, FR-007, FR-018, FR-019, FR-021, FR-022.

### Component: HomeParityScreen
- **Responsibility**: Render the Home brand/logo region and exactly four vertically stacked CTA buttons in required order.
- **Inputs**: Theme tokens, fixed CTA labels/order, current home navigation binding.
- **Outputs**: CTA tap intents.
- **Dependencies**: `PartGuardApp/Features/Home/HomeView.swift`, `PartGuardApp/Features/SharedUI/PartGuardButtons.swift`, `PartGuardApp/Features/SharedUI/PartGuardScreenChrome.swift`.
- **Traces To**: FR-001, FR-002, FR-021, UI-001, INPUT-001.

### Component: HomeActionRouter
- **Responsibility**: Deterministically map each Home CTA to an existing flow entry point with no extra intermediate screens.
- **Inputs**: Home CTA selection (`Scan Receipt`, `Import Photo`, `Import Repair PDF`, `Estimate Repair`).
- **Outputs**: Route to existing receipt scan, photo import, PDF import, or Diagnosis screen A.
- **Dependencies**: `RootShellNavigator`, `IngestionView`, `PermissionAndPickerGateway`, `DiagnosisFlowNavigator`, existing workflow routes.
- **Traces To**: FR-003, FR-004, FR-005, FR-006, FR-022, API-001, INPUT-001.

### Component: CustomTabBarPresenter
- **Responsibility**: Render a custom bottom tab bar with Home, My Garage, and Settings labels and an active state indicator.
- **Inputs**: Current selected tab, tab tap events.
- **Outputs**: Updated selected tab value.
- **Dependencies**: `PartGuardApp/Features/SharedUI/PartGuardTabBar.swift`, `RootShellNavigator`, `ThemeAndChromeSystem`.
- **Traces To**: FR-007, FR-021, UI-002, INPUT-002.

### Component: DiagnosisFlowNavigator
- **Responsibility**: Drive transitions across Diagnosis screen A, Diagnosis screen B, diagnosis free-entry, and Possible Codes while preserving state across back navigation.
- **Inputs**: Entry route from Home, symptom/timing/fallback selections, free-entry submissions, back actions.
- **Outputs**: Next diagnosis screen route, back-stack pop behavior, flow-exit cleanup.
- **Dependencies**: `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift` (extended for parity), `DiagnosisFlowStateStore`, `ExistingLookupBridge`.
- **Traces To**: FR-006, FR-008, FR-009, FR-010, FR-011, FR-012, FR-013, FR-018, FR-019, FR-022.

### Component: DiagnosisFlowStateStore
- **Responsibility**: Hold diagnosis state in memory for the active navigation flow (`selectedSymptom`, `selectedTiming`, `freeEntryText`).
- **Inputs**: Symptom option tap, timing option tap, free-entry text edits, flow exit event.
- **Outputs**: Readable state for screen rendering and lookup request assembly.
- **Dependencies**: `DiagnosisFlowNavigator`, existing view state in `DiagnosticLookupView` (or extracted flow model in same feature module).
- **Traces To**: FR-009, FR-012, FR-019, DHP-001, DHP-002.

### Component: DiagnosisStepAPresenter
- **Responsibility**: Render prompt `What is the main symptom?` with the exact required symptom options plus `No matching symptom` fallback.
- **Inputs**: Fixed option catalog and current diagnosis state.
- **Outputs**: Non-fallback selection update + navigate to Diagnosis B, fallback + navigate to free-entry.
- **Dependencies**: `DiagnosisFlowNavigator`, `DiagnosisFlowStateStore`, `ThemeAndChromeSystem`, shared button components.
- **Traces To**: FR-008, FR-009, FR-010, FR-021, UI-003, INPUT-003, INPUT-004.

### Component: DiagnosisStepBPresenter
- **Responsibility**: Render prompt `When does it happen?` with exact timing options plus `I don't know` fallback.
- **Inputs**: Fixed timing option catalog, selected symptom from flow state.
- **Outputs**: Non-fallback timing update + navigate to Possible Codes, fallback + navigate to free-entry.
- **Dependencies**: `DiagnosisFlowNavigator`, `DiagnosisFlowStateStore`, `ExistingLookupBridge`, shared option/fallback controls.
- **Traces To**: FR-011, FR-012, FR-013, FR-019, FR-021, UI-004, INPUT-003, INPUT-004.

### Component: DiagnosisFreeEntryPresenter
- **Responsibility**: Render title/prompt/placeholder/find button and validate user input before dispatching lookup through the existing path.
- **Inputs**: `freeEntryText`, validation rule (`trimmed text is non-empty`), submit tap.
- **Outputs**: Valid lookup request and route to Possible Codes.
- **Dependencies**: `DiagnosisFlowStateStore`, `ExistingLookupBridge`, `DiagnosisFlowNavigator`.
- **Traces To**: FR-014, FR-015, FR-019, FR-021, UI-005, INPUT-005, INPUT-006, DHP-002.

### Component: ExistingLookupBridge
- **Responsibility**: Adapt diagnosis state inputs to existing deterministic lookup/coordinator APIs and return deterministic code candidates unchanged in semantics.
- **Inputs**: Symptom+timing context or free-entry query.
- **Outputs**: Possible code list entries containing `code`, `score`, and diagnosis title text from existing deterministic data outputs.
- **Dependencies**: `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift`, `DiagnosticReferenceEngine`, `LocalDatasetRegistry`, `SQLiteComponentCacheStore`, `CapabilityPolicy`.
- **Traces To**: FR-012, FR-015, FR-017, FR-022, API-002, AI-SC-001, AI-SC-002, DHP-003.

### Component: PossibleCodesPresenter
- **Responsibility**: Render `Possible Codes` rows with code, score, diagnosis title, chevron, and maintain descending-score display order from the source list.
- **Inputs**: Deterministic candidate list, row tap events, back navigation events.
- **Outputs**: Visible list rows and downstream detail route events.
- **Dependencies**: `ExistingLookupBridge`, `DiagnosisFlowNavigator`, `PartGuardApp/Features/SharedUI/PartGuardRows.swift`.
- **Traces To**: FR-016, FR-017, FR-018, FR-019, FR-021, UI-006, INPUT-007, INPUT-008, DHP-003.

### Component: SettingsParityScreen
- **Responsibility**: Render read-only Settings sections `Data`, `About`, `Licenses` with verbatim required text.
- **Inputs**: Bundled/local constants for MSRP notice, app version text, license acknowledgements.
- **Outputs**: Static settings screen content.
- **Dependencies**: `PartGuardApp/Features/Settings/SettingsView.swift`, `ThemeAndChromeSystem`, bundled/local copy resources.
- **Traces To**: FR-020, FR-021, FR-022, UI-007, DHP-004.

### Component: ThemeAndChromeSystem
- **Responsibility**: Provide dark surfaces and rounded controls/chrome tokens reused by Home, Diagnosis, Possible Codes, Settings, and tab bar.
- **Inputs**: Local theme constants/assets.
- **Outputs**: Consistent dark-style visual primitives for all in-scope views.
- **Dependencies**: `PartGuardApp/Features/SharedUI/PartGuardTheme.swift`, `PartGuardApp/Features/SharedUI/PartGuardScreenChrome.swift`, `PartGuardApp/Features/SharedUI/PartGuardButtons.swift`, `PartGuardApp/Features/SharedUI/PartGuardRows.swift`, `PartGuardApp/Features/SharedUI/PartGuardTabBar.swift`.
- **Traces To**: FR-021, FR-022, UI-009, DHP-005.

### Existing Module Arrangement/Update Plan
| Module | Update Type | Parity Change |
|---|---|---|
| `PartGuardApp/Features/Home/HomeView.swift` | Modify | Replace current CTA labels/order with required 4 CTA set and route Estimate Repair to Diagnosis screen A entry point. |
| `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift` | Modify | Recompose into Diagnosis A, Diagnosis B, free-entry, and Possible Codes screens with back/state retention behavior. |
| `PartGuardApp/Application/Coordinators/DirectLookupCoordinator.swift` | Extend (adapter-only) | Expose/bridge existing deterministic lookup outputs for Possible Codes rendering without changing lookup semantics. |
| `PartGuardApp/Features/Settings/SettingsView.swift` | Modify | Enforce Data/About/Licenses section names and verbatim copy requirements. |
| `PartGuardApp/Features/SharedUI/*.swift` | Reuse/Extend | Apply dark/rounded screenshot-parity style across all in-scope screens and custom tab bar. |
| `PartGuardApp/App/PartGuardApp.swift` and `PartGuardApp/App/AppEnvironment.swift` | Keep wiring stable | Preserve dependency injection and existing coordinator lifetimes; no new business/data layer injections required. |

## data_flow_spec

### Flow: home_render_and_cta_stack
- **Source**: `RootShellNavigator`
- **Destination**: `HomeParityScreen`
- **Data**: Branding/logo metadata, ordered CTA labels `[Scan Receipt, Import Photo, Import Repair PDF, Estimate Repair]`, theme tokens.
- **Trigger**: Home tab becomes active or app launches into Home.
- **Traces To**: FR-001, FR-002, FR-021, UI-001, UI-009, DHP-005.

### Flow: cta_to_existing_flow_routing
- **Source**: User tap on Home CTA.
- **Destination**: `HomeActionRouter` then existing integration entry point (`scan`, `photo import`, `pdf import`) or `DiagnosisFlowNavigator`.
- **Data**: CTA identifier and deterministic route mapping.
- **Trigger**: Single tap activation.
- **Traces To**: FR-003, FR-004, FR-005, FR-006, FR-022, API-001, API-003, INPUT-001, AI-SC-005.

### Flow: tab_selection_transition
- **Source**: `CustomTabBarPresenter`
- **Destination**: `RootShellNavigator`
- **Data**: Selected tab enum value (`Home`, `My Garage`, `Settings`) and active-state indicator.
- **Trigger**: Single tab tap.
- **Traces To**: FR-007, UI-002, INPUT-002, FR-021, DHP-005.

### Flow: diagnosis_a_selection_progression
- **Source**: `DiagnosisStepAPresenter`
- **Destination**: `DiagnosisFlowStateStore` and `DiagnosisFlowNavigator`
- **Data**: Selected symptom option or fallback `No matching symptom`.
- **Trigger**: Symptom option tap on Diagnosis screen A.
- **Traces To**: FR-008, FR-009, FR-010, UI-003, INPUT-003, INPUT-004, DHP-001.

### Flow: diagnosis_b_selection_progression
- **Source**: `DiagnosisStepBPresenter`
- **Destination**: `DiagnosisFlowStateStore`, `ExistingLookupBridge`, and `DiagnosisFlowNavigator`
- **Data**: Selected timing option or fallback `I don't know`; previously selected symptom from state.
- **Trigger**: Timing option tap on Diagnosis screen B.
- **Traces To**: FR-011, FR-012, FR-013, FR-019, UI-004, INPUT-003, INPUT-004, API-002, DHP-001.

### Flow: free_entry_validation_and_lookup_submit
- **Source**: `DiagnosisFreeEntryPresenter`
- **Destination**: `DiagnosisFlowStateStore` then `ExistingLookupBridge` and `PossibleCodesPresenter`
- **Data**: Free-entry text, validation result, lookup request payload.
- **Trigger**: `Find Codes` tap when validation passes.
- **Traces To**: FR-014, FR-015, FR-019, UI-005, INPUT-005, INPUT-006, DHP-002, AI-SC-005.

### Flow: possible_codes_render_and_row_navigation
- **Source**: `ExistingLookupBridge`
- **Destination**: `PossibleCodesPresenter` and existing downstream detail route.
- **Data**: Ordered rows `{code, score, diagnosisTitle}` plus row identifier for disclosure.
- **Trigger**: Successful deterministic lookup result.
- **Traces To**: FR-016, FR-017, FR-018, UI-006, INPUT-007, API-002, DHP-003.

### Flow: back_navigation_state_restore
- **Source**: Back button affordance in Diagnosis A/B/free-entry/Possible Codes.
- **Destination**: `DiagnosisFlowNavigator` and `DiagnosisFlowStateStore`.
- **Data**: Navigation pop intent and prior in-memory state snapshot.
- **Trigger**: Back tap.
- **Traces To**: FR-018, FR-019, UI-008, INPUT-008, DHP-001, DHP-002.

### Flow: settings_copy_resolution
- **Source**: `SettingsParityScreen`
- **Destination**: Settings UI sections.
- **Data**: Static strings (`MSRP update unavailable`, `PartGuard Version 1.0`, `OBDIICodes MIT`, `NHTSA-derived datasets`).
- **Trigger**: Settings tab activation.
- **Traces To**: FR-020, UI-007, DHP-004, AI-SC-004.

### Flow: parity_style_application
- **Source**: `ThemeAndChromeSystem`
- **Destination**: Home, Diagnosis screens, Possible Codes, Settings, and tab bar.
- **Data**: Dark palette, corner radii, spacing/chrome tokens.
- **Trigger**: Screen composition/render.
- **Traces To**: FR-021, FR-022, UI-009, DHP-005.

## constraint_map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
|---|---|---|---|
| AI-SC-001 | PERMITTED - Deterministic UI rendering and deterministic ranking display using existing app logic/data pipelines. | `HomeParityScreen`, `DiagnosisFlowNavigator`, `ExistingLookupBridge`, `PossibleCodesPresenter` | Presentation layer reads deterministic outputs only; no stochastic generation path is introduced. |
| AI-SC-002 | PERMITTED - Rule-based code lookup and symptom-to-code flow transitions already present in the app. | `ExistingLookupBridge`, `DirectLookupCoordinator`, `DiagnosticReferenceEngine` | Diagnosis A/B and Find Codes route into existing deterministic lookup engines and keep contract unchanged. |
| AI-SC-003 | FORBIDDEN - Any autonomous diagnosis generation, repair recommendation generation, or treatment/advice synthesis beyond existing deterministic outputs. | `CapabilityPolicy`, `ExistingLookupBridge`, `PossibleCodesPresenter`, `SettingsParityScreen` | No new generated diagnosis/advice text is created in UI or coordinator adapters; only existing deterministic fields are rendered. |
| AI-SC-004 | FORBIDDEN - Any runtime rewriting of legal/license text, app version text, or mandated UI labels captured in this specification. | `SettingsParityScreen`, `HomeParityScreen`, `DiagnosisStepAPresenter`, `DiagnosisStepBPresenter` | Required labels/copy are hard-coded constants or bundled resources; no runtime transformation pipeline is allowed. |
| AI-SC-005 | FORBIDDEN - Any hidden or automatic user-action execution (imports, scans, submissions) without explicit user interaction. | `HomeActionRouter`, `DiagnosisFreeEntryPresenter`, existing import/scan gateways | Every integration and submission flow is initiated only by explicit tap events; no auto-submit/auto-import path is added. |
| AI-SC-006 | BOUNDARY - Any future AI-generated recommendations, cloud-model calls, or model-based ranking changes require explicit human product/legal approval before release. | `AppBootstrapAndEnvironment`, `CapabilityPolicy`, architecture governance process | No cloud/model dependency is introduced in this parity scope; any future AI expansion must be gated behind explicit approved requirements and policy updates. |

### 3.1 Design Decisions Log
DD-001: Keep all lookup/ranking semantics in existing deterministic coordinators and engines; implement parity in presentation/navigation layers only. - Rationale: FR-022 forbids new business logic and AI-SC-001/002 require deterministic reuse. - Traces To: FR-022, AI-SC-001, AI-SC-002.

DD-002: Introduce a dedicated in-memory `DiagnosisFlowStateStore` for symptom/timing/free-entry values scoped to the active diagnosis navigation flow. - Rationale: FR-019 and DHP-001 require state persistence on back without introducing new persistence semantics. - Traces To: FR-009, FR-012, FR-019, DHP-001.

DD-003: Use exact fixed option catalogs and label constants for Diagnosis A/B prompts and fallback options. - Rationale: FR-008 and FR-011 require verbatim labels, and AI-SC-004 forbids runtime rewriting. - Traces To: FR-008, FR-010, FR-011, FR-013, AI-SC-004.

DD-004: Route Home CTAs directly to existing integration endpoints (scan/photo/pdf) and diagnosis entry with single tap and no intermediate chooser. - Rationale: FR-003 through FR-006 require one-tap routing while FR-022 forbids introducing new flows. - Traces To: FR-003, FR-004, FR-005, FR-006, FR-022, API-001.

DD-005: Keep `Find Codes` validation at deterministic non-empty trimmed text unless stricter validation is later specified. - Rationale: INPUT-005 leaves regex/length unspecified; this satisfies FR-014 acceptance without inventing unsupported constraints. - Traces To: FR-014, INPUT-005, DHP-002.

DD-006: Render Possible Codes ordering exactly as returned by existing deterministic source, with descending-score display when scores are returned. - Rationale: FR-017 requires descending-score behavior but FR-022 disallows new ranking semantics. - Traces To: FR-017, FR-022, API-002, AI-SC-001.

DD-007: Keep settings parity copy in bundled/local constants and avoid any runtime text transformation pipeline. - Rationale: FR-020 and AI-SC-004 require verbatim legal/version/copy stability. - Traces To: FR-020, DHP-004, AI-SC-004.

DD-008: Add no telemetry for this parity task and reuse existing runtime logging only. - Rationale: DHP-006 states no additional collection is required and FR-022 limits scope. - Traces To: DHP-006, FR-022.{
  "component_diagram": {
    "metadata": {
      "system_name": "PartGuard",
      "version": "1.0",
      "produced_by": "DesignModeler (HADES Phase 2)",
      "based_on": "requirements_spec.md",
      "date": "2026-05-30"
    },
    "components": [
      {
        "name": "AppShellUI",
        "responsibility": "Hosts user entry points for ingestion, receipt verification results, estimate support, and direct lookup workflows.",
        "inputs": [
          "User workflow selections",
          "Navigation intents",
          "Rendered deterministic results"
        ],
        "outputs": [
          "Ingestion requests",
          "Lookup requests",
          "Workflow stage actions"
        ],
        "dependencies": [
          "SessionCoordinator",
          "DirectLookupCoordinator",
          "CapabilityPolicy"
        ],
        "traces_to": [
          "FR-001",
          "FR-007",
          "FR-008",
          "FR-010",
          "FR-011"
        ]
      },
      {
        "name": "IngestionInputAdapter",
        "responsibility": "Normalizes camera capture, image upload, and file import into a single local SourceDocument contract.",
        "inputs": [
          "Camera image captures",
          "Local media selections",
          "Local file selections"
        ],
        "outputs": [
          "SourceDocument payloads",
          "Ingestion status",
          "Input errors"
        ],
        "dependencies": [
          "SessionCoordinator",
          "DocumentRenderGateway"
        ],
        "traces_to": [
          "FR-001",
          "FR-011",
          "DH-006",
          "IF-001",
          "IF-002",
          "IF-003",
          "IF-004"
        ]
      },
      {
        "name": "SessionCoordinator",
        "responsibility": "Orchestrates deterministic end to end document workflows and stage transitions on device.",
        "inputs": [
          "SourceDocument payloads",
          "Workflow type",
          "User correction actions",
          "Dataset version references"
        ],
        "outputs": [
          "OCR execution requests",
          "Normalization and extraction requests",
          "Verification and estimate support runs",
          "Final deterministic outcomes"
        ],
        "dependencies": [
          "DocumentRenderGateway",
          "VisionOCRService",
          "NormalizationEngine",
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "LocalDatasetRegistry",
          "LocalComponentCacheStore",
          "TraceabilityLedger",
          "SessionArtifactRepository",
          "CapabilityPolicy"
        ],
        "traces_to": [
          "FR-001",
          "FR-002",
          "FR-003",
          "FR-004",
          "FR-005",
          "FR-007",
          "FR-011",
          "FR-012",
          "FR-014",
          "AI-003",
          "AI-006",
          "AI-007"
        ]
      },
      {
        "name": "DirectLookupCoordinator",
        "responsibility": "Executes deterministic direct OBD and symptom lookup workflows outside document ingestion.",
        "inputs": [
          "Diagnostic code query",
          "Symptom signal query",
          "Dataset version references"
        ],
        "outputs": [
          "Diagnostic lookup result",
          "Symptom mapping result",
          "Lookup trace metadata"
        ],
        "dependencies": [
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "LocalDatasetRegistry",
          "LocalComponentCacheStore",
          "TraceabilityLedger",
          "CapabilityPolicy"
        ],
        "traces_to": [
          "FR-008",
          "FR-009",
          "FR-010",
          "FR-011",
          "FR-013",
          "FR-014",
          "AI-003",
          "AI-008"
        ]
      },
      {
        "name": "DocumentRenderGateway",
        "responsibility": "Converts ingested files and images into OCR ready page images while preserving local provenance.",
        "inputs": [
          "SourceDocument"
        ],
        "outputs": [
          "RenderedPageImage[]",
          "Render metadata",
          "Unsupported format errors"
        ],
        "dependencies": [
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-001",
          "FR-002",
          "FR-011",
          "DH-006",
          "IF-009"
        ]
      },
      {
        "name": "VisionOCRService",
        "responsibility": "Performs on device OCR exclusively through Apple Vision and emits raw OCR text artifacts.",
        "inputs": [
          "RenderedPageImage[]"
        ],
        "outputs": [
          "OCRResult[]"
        ],
        "dependencies": [
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-002",
          "FR-011",
          "FR-012",
          "AI-001",
          "AI-002",
          "AI-006",
          "DH-007"
        ]
      },
      {
        "name": "NormalizationEngine",
        "responsibility": "Applies deterministic text normalization rules to OCR output before structured extraction.",
        "inputs": [
          "OCRResult[]",
          "Normalization rules"
        ],
        "outputs": [
          "NormalizedDocument"
        ],
        "dependencies": [
          "LocalDatasetRegistry",
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-003",
          "FR-011",
          "AI-003",
          "AI-007",
          "DH-007",
          "IF-010"
        ]
      },
      {
        "name": "ExtractionEngine",
        "responsibility": "Deterministically extracts part numbers and billed prices from normalized text.",
        "inputs": [
          "NormalizedDocument"
        ],
        "outputs": [
          "ExtractedPartPrice[]"
        ],
        "dependencies": [
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-004",
          "FR-011",
          "AI-003",
          "AI-007",
          "DH-007",
          "IF-011"
        ]
      },
      {
        "name": "PartMatchingEngine",
        "responsibility": "Maps extracted parts to canonical component keys deterministically prior to price comparison.",
        "inputs": [
          "ExtractedPartPrice[]",
          "Part alias rules"
        ],
        "outputs": [
          "PartMatchRecord[]"
        ],
        "dependencies": [
          "LocalDatasetRegistry",
          "LocalComponentCacheStore"
        ],
        "traces_to": [
          "FR-005",
          "FR-011",
          "FR-014",
          "AI-003",
          "AI-007",
          "DH-005",
          "IF-012",
          "IF-017"
        ]
      },
      {
        "name": "MarketPriceComparisonEngine",
        "responsibility": "Computes billed price versus observed market range comparisons using local authoritative market data only.",
        "inputs": [
          "PartMatchRecord[]",
          "ExtractedPartPrice[]",
          "Observed market price records"
        ],
        "outputs": [
          "PriceComparisonResult[]",
          "Overcharge evidence payload"
        ],
        "dependencies": [
          "LocalDatasetRegistry",
          "LocalComponentCacheStore",
          "TraceabilityLedger"
        ],
        "traces_to": [
          "FR-005",
          "FR-006",
          "FR-011",
          "FR-014",
          "AI-002",
          "AI-003",
          "AI-004",
          "DH-001",
          "DH-009",
          "DH-010",
          "IF-013",
          "IF-017"
        ]
      },
      {
        "name": "DiagnosticReferenceEngine",
        "responsibility": "Resolves standardized OBD codes with independently constructed diagnostic reference definitions and metadata.",
        "inputs": [
          "Diagnostic code query",
          "OBD code dataset records",
          "Diagnostic reference dataset records"
        ],
        "outputs": [
          "DiagnosticLookupRecord",
          "Reference metadata bundle"
        ],
        "dependencies": [
          "LocalDatasetRegistry",
          "LocalComponentCacheStore",
          "TraceabilityLedger"
        ],
        "traces_to": [
          "FR-008",
          "FR-009",
          "FR-011",
          "FR-013",
          "FR-014",
          "AI-003",
          "AI-008",
          "DH-002",
          "DH-004",
          "IF-014",
          "IF-015",
          "IF-017"
        ]
      },
      {
        "name": "SymptomMappingEngine",
        "responsibility": "Maps supported high frequency symptom signals to components and systems via deterministic lookup.",
        "inputs": [
          "Symptom signal query",
          "Symptom mapping dataset"
        ],
        "outputs": [
          "SymptomComponentMapping[]"
        ],
        "dependencies": [
          "LocalDatasetRegistry",
          "LocalComponentCacheStore",
          "TraceabilityLedger"
        ],
        "traces_to": [
          "FR-010",
          "FR-011",
          "FR-014",
          "AI-003",
          "AI-007",
          "DH-003",
          "IF-016",
          "IF-017"
        ]
      },
      {
        "name": "AuxiliaryEstimateSignalEngine",
        "responsibility": "Generates intermediate estimation support signals that are advisory and never final outcomes.",
        "inputs": [
          "ExtractedPartPrice[]",
          "Diagnostic lookup context",
          "Symptom mapping context"
        ],
        "outputs": [
          "AuxiliarySupportSignal[]"
        ],
        "dependencies": [
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "LocalComponentCacheStore"
        ],
        "traces_to": [
          "FR-007",
          "FR-011",
          "FR-012",
          "FR-014",
          "AI-005",
          "AI-004",
          "DH-005",
          "IF-018"
        ]
      },
      {
        "name": "DeterministicValidationEngine",
        "responsibility": "Computes final user visible validation states strictly from deterministic rules and local dataset records.",
        "inputs": [
          "PriceComparisonResult[]",
          "DiagnosticLookupRecord",
          "SymptomComponentMapping[]",
          "AuxiliarySupportSignal[]",
          "Rule configuration",
          "Dataset version references"
        ],
        "outputs": [
          "FinalValidationDecision[]",
          "Deterministic rule trace"
        ],
        "dependencies": [
          "TraceabilityLedger",
          "CapabilityPolicy"
        ],
        "traces_to": [
          "FR-011",
          "FR-012",
          "AI-002",
          "AI-003",
          "AI-004",
          "AI-005",
          "AI-007",
          "AI-008",
          "IF-018"
        ]
      },
      {
        "name": "VerificationResultAssembler",
        "responsibility": "Assembles deterministic validation outputs into receipt verification, estimate support, and lookup presentation payloads.",
        "inputs": [
          "FinalValidationDecision[]",
          "Comparison and lookup evidence",
          "Traceability records"
        ],
        "outputs": [
          "User visible result models",
          "Result summaries"
        ],
        "dependencies": [
          "DeterministicValidationEngine",
          "TraceabilityLedger",
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-005",
          "FR-007",
          "FR-009",
          "FR-010",
          "FR-011",
          "FR-012",
          "FR-006",
          "AI-003",
          "AI-008",
          "DH-008",
          "DH-009",
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008"
        ]
      },
      {
        "name": "LocalDatasetRegistry",
        "responsibility": "Loads and serves versioned local datasets for market pricing, OBD codes, diagnostic references, and symptom mappings.",
        "inputs": [
          "Bundled dataset manifests and records"
        ],
        "outputs": [
          "Dataset record collections",
          "Dataset version references",
          "Dataset readiness states"
        ],
        "dependencies": [],
        "traces_to": [
          "FR-005",
          "FR-006",
          "FR-008",
          "FR-009",
          "FR-010",
          "FR-013",
          "FR-014",
          "AI-006",
          "AI-007",
          "AI-008",
          "DH-001",
          "DH-002",
          "DH-003",
          "DH-004",
          "DH-009",
          "DH-010",
          "IF-013",
          "IF-014",
          "IF-015",
          "IF-016"
        ]
      },
      {
        "name": "LocalComponentCacheStore",
        "responsibility": "Provides local components database capabilities for temporary deterministic intermediate artifacts and optimized retrieval.",
        "inputs": [
          "Lookup keys",
          "Dataset fingerprints",
          "Cache schema version",
          "Deterministic intermediate payloads"
        ],
        "outputs": [
          "Cache hit payloads",
          "Cache miss responses",
          "Invalidation outcomes"
        ],
        "dependencies": [
          "LocalDatasetRegistry"
        ],
        "traces_to": [
          "FR-014",
          "FR-011",
          "AI-007",
          "AI-008",
          "DH-005",
          "IF-017"
        ]
      },
      {
        "name": "TraceabilityLedger",
        "responsibility": "Captures rule IDs, dataset record IDs, and version references for every final outcome.",
        "inputs": [
          "Deterministic rule execution details",
          "Dataset lookup references",
          "Final decisions"
        ],
        "outputs": [
          "Traceability records",
          "Audit payloads"
        ],
        "dependencies": [
          "SessionArtifactRepository"
        ],
        "traces_to": [
          "FR-011",
          "AI-008",
          "DH-008",
          "DH-009"
        ]
      },
      {
        "name": "SessionArtifactRepository",
        "responsibility": "Persists local workflow artifacts, outputs, and traceability records for deterministic replay and audit.",
        "inputs": [
          "SourceDocument artifacts",
          "OCR and extraction artifacts",
          "Result payloads",
          "Traceability records"
        ],
        "outputs": [
          "Local persisted session files",
          "Reloaded session artifacts"
        ],
        "dependencies": [],
        "traces_to": [
          "FR-011",
          "FR-014",
          "AI-008",
          "DH-006",
          "DH-007",
          "DH-008",
          "DH-009"
        ]
      },
      {
        "name": "CapabilityPolicy",
        "responsibility": "Enforces AI scope boundaries, local only execution, and deterministic decision ownership.",
        "inputs": [
          "Operation intent",
          "Pipeline stage",
          "Configuration policy"
        ],
        "outputs": [
          "Allow or deny decisions",
          "Policy violation states"
        ],
        "dependencies": [],
        "traces_to": [
          "FR-012",
          "AI-001",
          "AI-002",
          "AI-003",
          "AI-004",
          "AI-005",
          "AI-006"
        ]
      }
    ],
    "dependency_edges": [
      {
        "from": "AppShellUI",
        "to": "SessionCoordinator",
        "dependency_type": "orchestration",
        "purpose": "Starts and advances document workflows"
      },
      {
        "from": "AppShellUI",
        "to": "DirectLookupCoordinator",
        "dependency_type": "orchestration",
        "purpose": "Runs direct diagnostic and symptom lookups"
      },
      {
        "from": "IngestionInputAdapter",
        "to": "SessionCoordinator",
        "dependency_type": "handoff",
        "purpose": "Submits normalized SourceDocument payloads"
      },
      {
        "from": "SessionCoordinator",
        "to": "DocumentRenderGateway",
        "dependency_type": "pipeline",
        "purpose": "Transforms inputs into OCR ready pages"
      },
      {
        "from": "SessionCoordinator",
        "to": "VisionOCRService",
        "dependency_type": "pipeline",
        "purpose": "Executes on device OCR"
      },
      {
        "from": "SessionCoordinator",
        "to": "NormalizationEngine",
        "dependency_type": "pipeline",
        "purpose": "Runs deterministic normalization"
      },
      {
        "from": "SessionCoordinator",
        "to": "ExtractionEngine",
        "dependency_type": "pipeline",
        "purpose": "Extracts structured part and price tuples"
      },
      {
        "from": "SessionCoordinator",
        "to": "PartMatchingEngine",
        "dependency_type": "pipeline",
        "purpose": "Resolves canonical parts"
      },
      {
        "from": "SessionCoordinator",
        "to": "MarketPriceComparisonEngine",
        "dependency_type": "pipeline",
        "purpose": "Computes market based comparison evidence"
      },
      {
        "from": "SessionCoordinator",
        "to": "AuxiliaryEstimateSignalEngine",
        "dependency_type": "pipeline",
        "purpose": "Produces intermediate estimate support signals"
      },
      {
        "from": "SessionCoordinator",
        "to": "DeterministicValidationEngine",
        "dependency_type": "pipeline",
        "purpose": "Computes final deterministic outcomes"
      },
      {
        "from": "SessionCoordinator",
        "to": "VerificationResultAssembler",
        "dependency_type": "pipeline",
        "purpose": "Builds user visible result payloads"
      },
      {
        "from": "DirectLookupCoordinator",
        "to": "DiagnosticReferenceEngine",
        "dependency_type": "pipeline",
        "purpose": "Resolves OBD and diagnostic reference data"
      },
      {
        "from": "DirectLookupCoordinator",
        "to": "SymptomMappingEngine",
        "dependency_type": "pipeline",
        "purpose": "Resolves symptom to component mappings"
      },
      {
        "from": "PartMatchingEngine",
        "to": "LocalDatasetRegistry",
        "dependency_type": "data",
        "purpose": "Loads canonical part mappings"
      },
      {
        "from": "MarketPriceComparisonEngine",
        "to": "LocalDatasetRegistry",
        "dependency_type": "data",
        "purpose": "Reads authoritative observed market prices"
      },
      {
        "from": "DiagnosticReferenceEngine",
        "to": "LocalDatasetRegistry",
        "dependency_type": "data",
        "purpose": "Reads OBD and diagnostic reference datasets"
      },
      {
        "from": "SymptomMappingEngine",
        "to": "LocalDatasetRegistry",
        "dependency_type": "data",
        "purpose": "Reads symptom mapping dataset"
      },
      {
        "from": "PartMatchingEngine",
        "to": "LocalComponentCacheStore",
        "dependency_type": "cache",
        "purpose": "Read through and write through intermediate part match artifacts"
      },
      {
        "from": "MarketPriceComparisonEngine",
        "to": "LocalComponentCacheStore",
        "dependency_type": "cache",
        "purpose": "Read through and write through deterministic comparison intermediates"
      },
      {
        "from": "DiagnosticReferenceEngine",
        "to": "LocalComponentCacheStore",
        "dependency_type": "cache",
        "purpose": "Caches deterministic code join intermediates"
      },
      {
        "from": "SymptomMappingEngine",
        "to": "LocalComponentCacheStore",
        "dependency_type": "cache",
        "purpose": "Caches deterministic symptom lookup intermediates"
      },
      {
        "from": "DeterministicValidationEngine",
        "to": "TraceabilityLedger",
        "dependency_type": "audit",
        "purpose": "Records rule and dataset evidence"
      },
      {
        "from": "VerificationResultAssembler",
        "to": "SessionArtifactRepository",
        "dependency_type": "persistence",
        "purpose": "Persists deterministic result payloads"
      },
      {
        "from": "TraceabilityLedger",
        "to": "SessionArtifactRepository",
        "dependency_type": "persistence",
        "purpose": "Persists traceability records"
      },
      {
        "from": "SessionCoordinator",
        "to": "CapabilityPolicy",
        "dependency_type": "policy",
        "purpose": "Enforces AI and determinism boundaries in workflow stages"
      },
      {
        "from": "DirectLookupCoordinator",
        "to": "CapabilityPolicy",
        "dependency_type": "policy",
        "purpose": "Enforces lookup scope boundaries"
      }
    ]
  },
  "data_flow_spec": {
    "flows": [
      {
        "id": "F-001",
        "name": "Document Ingestion and Local Staging",
        "source": "User via AppShellUI",
        "destination": "IngestionInputAdapter -> SessionCoordinator -> DocumentRenderGateway",
        "data": {
          "input": "SourceDocument{sourceType,captureMetadata,localURI,workflowType}",
          "output": "Rendered page candidates queued for OCR"
        },
        "trigger": "User captures image, uploads image, or imports file",
        "datasets_touchpoints": [
          "DH-006"
        ],
        "cache_touchpoints": "None",
        "interfaces": [
          "IF-001",
          "IF-002",
          "IF-003",
          "IF-004",
          "IF-009"
        ],
        "traces_to": [
          "FR-001",
          "FR-011",
          "AI-006",
          "DH-006"
        ]
      },
      {
        "id": "F-002",
        "name": "On Device OCR Execution",
        "source": "DocumentRenderGateway",
        "destination": "VisionOCRService -> SessionCoordinator",
        "data": {
          "input": "RenderedPageImage[]",
          "output": "OCRResult[]{rawText,regions,confidence}"
        },
        "trigger": "Rendered pages are available for OCR",
        "datasets_touchpoints": [
          "DH-006",
          "DH-007"
        ],
        "cache_touchpoints": "None",
        "interfaces": [
          "IF-009",
          "IF-010"
        ],
        "traces_to": [
          "FR-002",
          "FR-011",
          "FR-012",
          "AI-001",
          "AI-002",
          "AI-006",
          "DH-006",
          "DH-007"
        ]
      },
      {
        "id": "F-003",
        "name": "Deterministic Normalization and Extraction",
        "source": "SessionCoordinator",
        "destination": "NormalizationEngine -> ExtractionEngine",
        "data": {
          "input": "OCRResult[]",
          "intermediate": "NormalizedDocument",
          "output": "ExtractedPartPrice[]{partNumber,billedPrice,currency,sourceSpan}"
        },
        "trigger": "OCR completes successfully",
        "datasets_touchpoints": [
          "DH-007"
        ],
        "cache_touchpoints": "None",
        "interfaces": [
          "IF-010",
          "IF-011",
          "IF-012"
        ],
        "traces_to": [
          "FR-003",
          "FR-004",
          "FR-011",
          "AI-003",
          "AI-007",
          "DH-007"
        ]
      },
      {
        "id": "F-004",
        "name": "Receipt Verification and Overcharge Detection",
        "source": "SessionCoordinator",
        "destination": "PartMatchingEngine -> MarketPriceComparisonEngine -> DeterministicValidationEngine -> VerificationResultAssembler",
        "data": {
          "input": "ExtractedPartPrice[] + observed market records + deterministic rules",
          "output": "VerificationResult[]{comparisonStatus,overchargeFlag,rationale,traceRef}"
        },
        "trigger": "User confirms extracted items for receipt verification",
        "datasets_touchpoints": [
          "DH-001",
          "DH-005",
          "DH-008",
          "DH-009",
          "DH-010"
        ],
        "cache_touchpoints": "Read through and write through on LocalComponentCacheStore for deterministic intermediate artifacts keyed by lookup key and dataset fingerprint",
        "interfaces": [
          "IF-012",
          "IF-013",
          "IF-017",
          "IF-018",
          "IF-005"
        ],
        "traces_to": [
          "FR-005",
          "FR-006",
          "FR-011",
          "FR-012",
          "FR-014",
          "AI-002",
          "AI-003",
          "AI-004",
          "AI-007",
          "AI-008",
          "DH-001",
          "DH-009",
          "DH-010"
        ]
      },
      {
        "id": "F-005",
        "name": "Direct OBD Lookup and Reference Enrichment",
        "source": "User via AppShellUI",
        "destination": "DirectLookupCoordinator -> DiagnosticReferenceEngine",
        "data": {
          "input": "DiagnosticCodeQuery{standardizedCode}",
          "output": "DiagnosticLookupRecord{obdRecord,referenceMetadata,traceRef}"
        },
        "trigger": "User submits diagnostic code query",
        "datasets_touchpoints": [
          "DH-002",
          "DH-004",
          "DH-005"
        ],
        "cache_touchpoints": "Optional deterministic cache hit for previously joined code lookup artifacts",
        "interfaces": [
          "IF-007",
          "IF-014",
          "IF-015",
          "IF-017"
        ],
        "traces_to": [
          "FR-008",
          "FR-009",
          "FR-011",
          "FR-013",
          "FR-014",
          "AI-003",
          "AI-006",
          "AI-008",
          "DH-002",
          "DH-004"
        ]
      },
      {
        "id": "F-006",
        "name": "Symptom to Component Lookup",
        "source": "User via AppShellUI",
        "destination": "DirectLookupCoordinator -> SymptomMappingEngine -> DiagnosticReferenceEngine",
        "data": {
          "input": "SymptomQuery{symptomSignalID}",
          "output": "SymptomComponentMapping[]{component,system,signalEvidence,traceRef}"
        },
        "trigger": "User selects supported symptom signal",
        "datasets_touchpoints": [
          "DH-003",
          "DH-005"
        ],
        "cache_touchpoints": "Optional deterministic cache hit for normalized symptom mapping payloads",
        "interfaces": [
          "IF-008",
          "IF-016",
          "IF-017"
        ],
        "traces_to": [
          "FR-010",
          "FR-011",
          "FR-014",
          "AI-003",
          "AI-006",
          "AI-007",
          "DH-003"
        ]
      },
      {
        "id": "F-007",
        "name": "Estimate Support with Auxiliary Signals",
        "source": "SessionCoordinator",
        "destination": "AuxiliaryEstimateSignalEngine -> DeterministicValidationEngine -> VerificationResultAssembler",
        "data": {
          "input": "ExtractedPartPrice[] + lookup context + auxiliary support signals",
          "output": "EstimateSupportResult[]{supportSignals,deterministicValidation,rationale,traceRef}"
        },
        "trigger": "Estimate support workflow is selected and extraction is complete",
        "datasets_touchpoints": [
          "DH-002",
          "DH-003",
          "DH-004",
          "DH-005",
          "DH-008"
        ],
        "cache_touchpoints": "Optional deterministic cache acceleration for joined support intermediates",
        "interfaces": [
          "IF-006",
          "IF-018"
        ],
        "traces_to": [
          "FR-007",
          "FR-011",
          "FR-012",
          "FR-013",
          "FR-014",
          "AI-002",
          "AI-003",
          "AI-004",
          "AI-005",
          "AI-008"
        ]
      },
      {
        "id": "F-008",
        "name": "Dataset and Cache Fingerprint Management",
        "source": "App bootstrap and dataset refresh events",
        "destination": "LocalDatasetRegistry -> LocalComponentCacheStore",
        "data": {
          "input": "Dataset manifests and schema version",
          "output": "DatasetFingerprint + cache readiness or invalidation state"
        },
        "trigger": "App launch, dataset update, or cache schema version change",
        "datasets_touchpoints": [
          "DH-001",
          "DH-002",
          "DH-003",
          "DH-004",
          "DH-005",
          "DH-009",
          "DH-010"
        ],
        "cache_touchpoints": "Primary flow for prepare, invalidate, and deterministic reuse",
        "interfaces": [
          "IF-017"
        ],
        "traces_to": [
          "FR-006",
          "FR-011",
          "FR-013",
          "FR-014",
          "AI-007",
          "AI-008"
        ]
      },
      {
        "id": "F-009",
        "name": "Final Outcome Traceability Persistence",
        "source": "DeterministicValidationEngine and VerificationResultAssembler",
        "destination": "TraceabilityLedger -> SessionArtifactRepository -> AppShellUI",
        "data": {
          "input": "Final deterministic outcomes with rule execution context",
          "output": "Persisted traceable outcomes with dataset references and audit pointers"
        },
        "trigger": "A verification, estimate support, or lookup outcome reaches finalization",
        "datasets_touchpoints": [
          "DH-008",
          "DH-009"
        ],
        "cache_touchpoints": "No direct cache read required for final outcome persistence",
        "interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ],
        "traces_to": [
          "FR-011",
          "FR-012",
          "AI-003",
          "AI-007",
          "AI-008",
          "DH-008",
          "DH-009"
        ]
      }
    ]
  },
  "constraint_map": {
    "constraints": [
      {
        "id": "AI-001",
        "constraint_type": "PERMITTED",
        "constraint": "AI usage is limited to on-device OCR with Apple Vision.",
        "enforced_by": [
          "CapabilityPolicy",
          "VisionOCRService",
          "SessionCoordinator"
        ],
        "architectural_controls": [
          "Only VisionOCRService is allowed to execute AI-like inference and it is bound to Apple Vision APIs.",
          "No other component exposes AI model invocation interfaces.",
          "OCR execution path is local and invoked only through F-002."
        ],
        "implementation_note": "Any non-OCR AI provider registration is rejected by CapabilityPolicy at composition and runtime checks.",
        "linked_flows": [
          "F-002"
        ],
        "linked_interfaces": [
          "IF-009",
          "IF-010"
        ]
      },
      {
        "id": "AI-002",
        "constraint_type": "FORBIDDEN",
        "constraint": "AI components must not determine overcharging outcomes, diagnostic conclusions, component mappings, or final validation states.",
        "enforced_by": [
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "CapabilityPolicy"
        ],
        "architectural_controls": [
          "All final states originate from deterministic rules in DeterministicValidationEngine.",
          "OCR confidence values are carried as review metadata only and excluded from final decision formulas.",
          "Diagnostic and symptom outputs are deterministic dataset lookups, not AI-generated conclusions."
        ],
        "implementation_note": "Final outcome schemas accept deterministic rule evidence and dataset references only.",
        "linked_flows": [
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ]
      },
      {
        "id": "AI-003",
        "constraint_type": "REQUIRED",
        "constraint": "All final user-visible outcomes must be computed by deterministic on-device logic.",
        "enforced_by": [
          "SessionCoordinator",
          "NormalizationEngine",
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler"
        ],
        "architectural_controls": [
          "Outcome pipelines run only on local deterministic engines with local datasets.",
          "DeterministicValidationEngine is mandatory before any user-facing result assembly.",
          "No external service calls are required in mandatory result paths."
        ],
        "implementation_note": "Interfaces IF-005 through IF-008 consume assembled deterministic payloads only.",
        "linked_flows": [
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ]
      },
      {
        "id": "AI-004",
        "constraint_type": "FORBIDDEN",
        "constraint": "Non-deterministic AI outputs must not override deterministic pipeline outputs.",
        "enforced_by": [
          "DeterministicValidationEngine",
          "AuxiliaryEstimateSignalEngine",
          "CapabilityPolicy"
        ],
        "architectural_controls": [
          "Auxiliary signals are typed as advisory and cannot write final decision fields.",
          "DeterministicValidationEngine ignores non-deterministic fields when computing final status.",
          "VerificationResultAssembler receives finalized deterministic decisions only."
        ],
        "implementation_note": "Result schemas separate advisory support signals from final validation fields.",
        "linked_flows": [
          "F-004",
          "F-007",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-006",
          "IF-018"
        ]
      },
      {
        "id": "AI-005",
        "constraint_type": "BOUNDARY",
        "constraint": "Auxiliary inference mechanisms may provide intermediate estimation support signals only if deterministic on-device logic performs final decision and validation.",
        "enforced_by": [
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "SessionCoordinator"
        ],
        "architectural_controls": [
          "AuxiliaryEstimateSignalEngine outputs only AuxiliarySupportSignal artifacts.",
          "DeterministicValidationEngine remains the single writer of final validation states.",
          "IF-018 contract requires deterministic context and returns deterministic decisions."
        ],
        "implementation_note": "Estimate workflow remains functional even when auxiliary support generation is disabled.",
        "linked_flows": [
          "F-007"
        ],
        "linked_interfaces": [
          "IF-006",
          "IF-018"
        ]
      },
      {
        "id": "AI-006",
        "constraint_type": "FORBIDDEN",
        "constraint": "External or cloud AI inference must not be required for OCR, extraction, pricing comparison, code lookup, symptom mapping, or final validation.",
        "enforced_by": [
          "CapabilityPolicy",
          "LocalDatasetRegistry",
          "SessionCoordinator",
          "DirectLookupCoordinator",
          "VisionOCRService"
        ],
        "architectural_controls": [
          "All required datasets are local and served by LocalDatasetRegistry.",
          "All mandatory flows F-001 through F-009 execute without cloud dependencies.",
          "Vision OCR is on-device and does not require external AI endpoints."
        ],
        "implementation_note": "Network loss does not block mandatory workflows or deterministic final output generation.",
        "linked_flows": [
          "F-001",
          "F-002",
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-008",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-001",
          "IF-002",
          "IF-003",
          "IF-004",
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-009",
          "IF-010",
          "IF-011",
          "IF-012",
          "IF-013",
          "IF-014",
          "IF-015",
          "IF-016",
          "IF-017",
          "IF-018"
        ]
      },
      {
        "id": "AI-007",
        "constraint_type": "REQUIRED",
        "constraint": "For identical inputs and dataset versions, final outputs must be identical across repeated executions.",
        "enforced_by": [
          "NormalizationEngine",
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "DeterministicValidationEngine",
          "LocalComponentCacheStore"
        ],
        "architectural_controls": [
          "Deterministic rule sets with stable ordering and deterministic numeric handling.",
          "Cache keys include lookup key plus dataset fingerprint and schema version.",
          "Cache misses and hits converge to the same deterministic outputs."
        ],
        "implementation_note": "Dataset fingerprinting from LocalDatasetRegistry versions is required before cache activation.",
        "linked_flows": [
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-008",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-017",
          "IF-018"
        ]
      },
      {
        "id": "AI-008",
        "constraint_type": "REQUIRED",
        "constraint": "Every final outcome must be traceable to deterministic rules and local dataset records used in computation.",
        "enforced_by": [
          "TraceabilityLedger",
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "SessionArtifactRepository",
          "LocalDatasetRegistry"
        ],
        "architectural_controls": [
          "Each final outcome stores rule IDs and dataset record IDs.",
          "Dataset version references are persisted with outcome artifacts.",
          "Traceability pointers are included in all user-facing result payloads."
        ],
        "implementation_note": "Traceability payloads are persisted on-device for replay and audit.",
        "linked_flows": [
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "linked_interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ]
      }
    ]
  },
  "interface_realization": {
    "interfaces": [
      {
        "id": "IF-001",
        "name": "Document Ingestion Interface",
        "kind": "user_facing",
        "realized_by": [
          "AppShellUI",
          "IngestionInputAdapter",
          "SessionCoordinator"
        ],
        "request_contract": "Workflow selection plus ingestion method and local input source",
        "response_contract": "Ingestion acceptance state with local staging result",
        "flow_bindings": [
          "F-001"
        ],
        "traces_to": [
          "FR-001",
          "FR-011",
          "DH-006"
        ]
      },
      {
        "id": "IF-002",
        "name": "Camera Capture Interface",
        "kind": "user_facing",
        "realized_by": [
          "IngestionInputAdapter",
          "SessionCoordinator"
        ],
        "request_contract": "Capture command and workflow context",
        "response_contract": "Captured local image packaged as SourceDocument",
        "flow_bindings": [
          "F-001"
        ],
        "traces_to": [
          "FR-001",
          "DH-006"
        ]
      },
      {
        "id": "IF-003",
        "name": "Image Upload Interface",
        "kind": "user_facing",
        "realized_by": [
          "IngestionInputAdapter",
          "SessionCoordinator"
        ],
        "request_contract": "Local media selection and workflow context",
        "response_contract": "Uploaded local image packaged as SourceDocument",
        "flow_bindings": [
          "F-001"
        ],
        "traces_to": [
          "FR-001",
          "DH-006"
        ]
      },
      {
        "id": "IF-004",
        "name": "File Import Interface",
        "kind": "user_facing",
        "realized_by": [
          "IngestionInputAdapter",
          "DocumentRenderGateway",
          "SessionCoordinator"
        ],
        "request_contract": "Local file selection and workflow context",
        "response_contract": "Imported file packaged as SourceDocument and rendered pages",
        "flow_bindings": [
          "F-001"
        ],
        "traces_to": [
          "FR-001",
          "DH-006"
        ]
      },
      {
        "id": "IF-005",
        "name": "Market Price Comparison Results Interface",
        "kind": "user_facing",
        "realized_by": [
          "VerificationResultAssembler",
          "AppShellUI"
        ],
        "request_contract": "Session or result query for receipt verification outputs",
        "response_contract": "Per item market comparison, overcharge flags, deterministic rationale, and trace references",
        "flow_bindings": [
          "F-004",
          "F-009"
        ],
        "traces_to": [
          "FR-005",
          "FR-006",
          "FR-011",
          "DH-008",
          "DH-009",
          "DH-010"
        ]
      },
      {
        "id": "IF-006",
        "name": "Repair Estimation Workflow Interface",
        "kind": "user_facing",
        "realized_by": [
          "SessionCoordinator",
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "AppShellUI"
        ],
        "request_contract": "Estimate support run request on extracted line items",
        "response_contract": "Support outputs with deterministic final validation and rationale",
        "flow_bindings": [
          "F-007",
          "F-009"
        ],
        "traces_to": [
          "FR-007",
          "FR-011",
          "AI-005",
          "DH-008"
        ]
      },
      {
        "id": "IF-007",
        "name": "OBD Diagnostic Lookup Interface",
        "kind": "user_facing",
        "realized_by": [
          "DirectLookupCoordinator",
          "DiagnosticReferenceEngine",
          "AppShellUI"
        ],
        "request_contract": "Standardized diagnostic code query",
        "response_contract": "OBD lookup result enriched with reference metadata and trace references",
        "flow_bindings": [
          "F-005",
          "F-009"
        ],
        "traces_to": [
          "FR-008",
          "FR-009",
          "FR-013",
          "DH-002",
          "DH-004"
        ]
      },
      {
        "id": "IF-008",
        "name": "Symptom-to-Component Lookup Interface",
        "kind": "user_facing",
        "realized_by": [
          "DirectLookupCoordinator",
          "SymptomMappingEngine",
          "DiagnosticReferenceEngine",
          "AppShellUI"
        ],
        "request_contract": "Supported symptom signal selection",
        "response_contract": "Mapped component and system outputs with signal evidence and trace references",
        "flow_bindings": [
          "F-006",
          "F-009"
        ],
        "traces_to": [
          "FR-010",
          "FR-011",
          "DH-003"
        ]
      },
      {
        "id": "IF-009",
        "name": "Ingestion-to-OCR Interface",
        "kind": "internal_data",
        "realized_by": [
          "SessionCoordinator",
          "DocumentRenderGateway",
          "VisionOCRService"
        ],
        "request_contract": "SourceDocument payload",
        "response_contract": "OCR ready rendered document data",
        "flow_bindings": [
          "F-001",
          "F-002"
        ],
        "traces_to": [
          "FR-001",
          "FR-002",
          "DH-006"
        ]
      },
      {
        "id": "IF-010",
        "name": "OCR-to-Normalization Interface",
        "kind": "internal_data",
        "realized_by": [
          "VisionOCRService",
          "NormalizationEngine"
        ],
        "request_contract": "Raw OCR text and region metadata",
        "response_contract": "Normalized deterministic text representation",
        "flow_bindings": [
          "F-002",
          "F-003"
        ],
        "traces_to": [
          "FR-002",
          "FR-003",
          "DH-007"
        ]
      },
      {
        "id": "IF-011",
        "name": "Normalization-to-Extraction Interface",
        "kind": "internal_data",
        "realized_by": [
          "NormalizationEngine",
          "ExtractionEngine"
        ],
        "request_contract": "Normalized deterministic text",
        "response_contract": "Structured extracted part and billed price tuples",
        "flow_bindings": [
          "F-003"
        ],
        "traces_to": [
          "FR-003",
          "FR-004",
          "DH-007"
        ]
      },
      {
        "id": "IF-012",
        "name": "Extraction-to-Market-Comparison Interface",
        "kind": "internal_data",
        "realized_by": [
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine"
        ],
        "request_contract": "Extracted part and billed price tuples",
        "response_contract": "Per item market range comparison output",
        "flow_bindings": [
          "F-004"
        ],
        "traces_to": [
          "FR-004",
          "FR-005",
          "FR-006",
          "DH-001",
          "DH-010"
        ]
      },
      {
        "id": "IF-013",
        "name": "Observed Market Pricing Data Interface",
        "kind": "internal_data",
        "realized_by": [
          "LocalDatasetRegistry",
          "MarketPriceComparisonEngine"
        ],
        "request_contract": "Canonical part key lookup with optional deterministic context",
        "response_contract": "Observed market range records with authoritative provenance",
        "flow_bindings": [
          "F-004",
          "F-008"
        ],
        "traces_to": [
          "FR-005",
          "FR-006",
          "DH-001",
          "DH-009",
          "DH-010"
        ]
      },
      {
        "id": "IF-014",
        "name": "OBD Code Data Interface",
        "kind": "internal_data",
        "realized_by": [
          "LocalDatasetRegistry",
          "DiagnosticReferenceEngine"
        ],
        "request_contract": "Standardized diagnostic code query",
        "response_contract": "OBD diagnostic code dataset record",
        "flow_bindings": [
          "F-005"
        ],
        "traces_to": [
          "FR-008",
          "DH-002"
        ]
      },
      {
        "id": "IF-015",
        "name": "Diagnostic Reference Data Interface",
        "kind": "internal_data",
        "realized_by": [
          "LocalDatasetRegistry",
          "DiagnosticReferenceEngine"
        ],
        "request_contract": "Normalized code key and alias terms",
        "response_contract": "Independent diagnostic definitions and metadata records",
        "flow_bindings": [
          "F-005",
          "F-007"
        ],
        "traces_to": [
          "FR-009",
          "FR-013",
          "DH-004"
        ]
      },
      {
        "id": "IF-016",
        "name": "Symptom Mapping Data Interface",
        "kind": "internal_data",
        "realized_by": [
          "LocalDatasetRegistry",
          "SymptomMappingEngine"
        ],
        "request_contract": "Supported symptom signal id",
        "response_contract": "Mapped component and system records",
        "flow_bindings": [
          "F-006",
          "F-007"
        ],
        "traces_to": [
          "FR-010",
          "DH-003"
        ]
      },
      {
        "id": "IF-017",
        "name": "Local Cache Access Interface",
        "kind": "internal_data",
        "realized_by": [
          "LocalComponentCacheStore",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine"
        ],
        "request_contract": "lookupKey plus datasetFingerprint plus schemaVersion",
        "response_contract": "Deterministic cached intermediate artifact or cache miss",
        "flow_bindings": [
          "F-004",
          "F-005",
          "F-006",
          "F-008"
        ],
        "traces_to": [
          "FR-014",
          "DH-005",
          "AI-007"
        ]
      },
      {
        "id": "IF-018",
        "name": "Deterministic Validation Interface",
        "kind": "internal_data",
        "realized_by": [
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler"
        ],
        "request_contract": "Auxiliary support signals with deterministic context",
        "response_contract": "Final deterministic validation decision with rule and dataset trace references",
        "flow_bindings": [
          "F-004",
          "F-007",
          "F-009"
        ],
        "traces_to": [
          "FR-011",
          "FR-012",
          "AI-003",
          "AI-005",
          "AI-008",
          "DH-008",
          "DH-009"
        ]
      }
    ]
  },
  "traceability_matrix": {
    "functional_requirements": [
      {
        "id": "FR-001",
        "components": [
          "AppShellUI",
          "IngestionInputAdapter",
          "SessionCoordinator",
          "DocumentRenderGateway"
        ],
        "flows": [
          "F-001"
        ],
        "interfaces": [
          "IF-001",
          "IF-002",
          "IF-003",
          "IF-004",
          "IF-009"
        ],
        "data_policies": [
          "DH-006"
        ]
      },
      {
        "id": "FR-002",
        "components": [
          "DocumentRenderGateway",
          "VisionOCRService",
          "SessionCoordinator"
        ],
        "flows": [
          "F-002"
        ],
        "interfaces": [
          "IF-009",
          "IF-010"
        ],
        "data_policies": [
          "DH-006",
          "DH-007"
        ]
      },
      {
        "id": "FR-003",
        "components": [
          "NormalizationEngine",
          "SessionCoordinator"
        ],
        "flows": [
          "F-003"
        ],
        "interfaces": [
          "IF-010",
          "IF-011"
        ],
        "data_policies": [
          "DH-007"
        ]
      },
      {
        "id": "FR-004",
        "components": [
          "ExtractionEngine",
          "SessionCoordinator"
        ],
        "flows": [
          "F-003",
          "F-004"
        ],
        "interfaces": [
          "IF-011",
          "IF-012"
        ],
        "data_policies": [
          "DH-007"
        ]
      },
      {
        "id": "FR-005",
        "components": [
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler"
        ],
        "flows": [
          "F-004"
        ],
        "interfaces": [
          "IF-012",
          "IF-013",
          "IF-005"
        ],
        "data_policies": [
          "DH-001",
          "DH-008",
          "DH-009"
        ]
      },
      {
        "id": "FR-006",
        "components": [
          "LocalDatasetRegistry",
          "MarketPriceComparisonEngine",
          "VerificationResultAssembler",
          "CapabilityPolicy"
        ],
        "flows": [
          "F-004",
          "F-008",
          "F-009"
        ],
        "interfaces": [
          "IF-013",
          "IF-005"
        ],
        "data_policies": [
          "DH-001",
          "DH-009",
          "DH-010"
        ]
      },
      {
        "id": "FR-007",
        "components": [
          "SessionCoordinator",
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler"
        ],
        "flows": [
          "F-007"
        ],
        "interfaces": [
          "IF-006",
          "IF-018"
        ],
        "data_policies": [
          "DH-002",
          "DH-003",
          "DH-004",
          "DH-008"
        ]
      },
      {
        "id": "FR-008",
        "components": [
          "DirectLookupCoordinator",
          "DiagnosticReferenceEngine",
          "LocalDatasetRegistry"
        ],
        "flows": [
          "F-005"
        ],
        "interfaces": [
          "IF-007",
          "IF-014"
        ],
        "data_policies": [
          "DH-002"
        ]
      },
      {
        "id": "FR-009",
        "components": [
          "DiagnosticReferenceEngine",
          "DirectLookupCoordinator",
          "VerificationResultAssembler",
          "LocalDatasetRegistry"
        ],
        "flows": [
          "F-005",
          "F-007"
        ],
        "interfaces": [
          "IF-007",
          "IF-015"
        ],
        "data_policies": [
          "DH-004"
        ]
      },
      {
        "id": "FR-010",
        "components": [
          "SymptomMappingEngine",
          "DiagnosticReferenceEngine",
          "DirectLookupCoordinator",
          "LocalDatasetRegistry"
        ],
        "flows": [
          "F-006",
          "F-007"
        ],
        "interfaces": [
          "IF-008",
          "IF-016"
        ],
        "data_policies": [
          "DH-003"
        ]
      },
      {
        "id": "FR-011",
        "components": [
          "SessionCoordinator",
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "TraceabilityLedger",
          "SessionArtifactRepository"
        ],
        "flows": [
          "F-001",
          "F-002",
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-008",
          "F-009"
        ],
        "interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ],
        "data_policies": [
          "DH-006",
          "DH-007",
          "DH-008",
          "DH-009"
        ]
      },
      {
        "id": "FR-012",
        "components": [
          "CapabilityPolicy",
          "DeterministicValidationEngine",
          "SessionCoordinator",
          "VerificationResultAssembler"
        ],
        "flows": [
          "F-002",
          "F-004",
          "F-007",
          "F-009"
        ],
        "interfaces": [
          "IF-018"
        ],
        "data_policies": [
          "DH-008"
        ]
      },
      {
        "id": "FR-013",
        "components": [
          "LocalDatasetRegistry",
          "DiagnosticReferenceEngine",
          "DirectLookupCoordinator"
        ],
        "flows": [
          "F-005",
          "F-007",
          "F-008"
        ],
        "interfaces": [
          "IF-014",
          "IF-015"
        ],
        "data_policies": [
          "DH-002",
          "DH-004"
        ]
      },
      {
        "id": "FR-014",
        "components": [
          "LocalComponentCacheStore",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "SessionCoordinator",
          "DirectLookupCoordinator"
        ],
        "flows": [
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-008"
        ],
        "interfaces": [
          "IF-017"
        ],
        "data_policies": [
          "DH-005"
        ]
      }
    ],
    "ai_constraints": [
      {
        "id": "AI-001",
        "components": [
          "VisionOCRService",
          "CapabilityPolicy",
          "SessionCoordinator"
        ],
        "flows": [
          "F-002"
        ],
        "interfaces": [
          "IF-009",
          "IF-010"
        ]
      },
      {
        "id": "AI-002",
        "components": [
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "CapabilityPolicy"
        ],
        "flows": [
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ]
      },
      {
        "id": "AI-003",
        "components": [
          "SessionCoordinator",
          "NormalizationEngine",
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "DeterministicValidationEngine",
          "VerificationResultAssembler"
        ],
        "flows": [
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-011",
          "IF-012",
          "IF-018"
        ]
      },
      {
        "id": "AI-004",
        "components": [
          "DeterministicValidationEngine",
          "AuxiliaryEstimateSignalEngine",
          "CapabilityPolicy"
        ],
        "flows": [
          "F-004",
          "F-007",
          "F-009"
        ],
        "interfaces": [
          "IF-006",
          "IF-018"
        ]
      },
      {
        "id": "AI-005",
        "components": [
          "AuxiliaryEstimateSignalEngine",
          "DeterministicValidationEngine",
          "SessionCoordinator"
        ],
        "flows": [
          "F-007"
        ],
        "interfaces": [
          "IF-006",
          "IF-018"
        ]
      },
      {
        "id": "AI-006",
        "components": [
          "CapabilityPolicy",
          "SessionCoordinator",
          "DirectLookupCoordinator",
          "VisionOCRService",
          "LocalDatasetRegistry"
        ],
        "flows": [
          "F-001",
          "F-002",
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-008",
          "F-009"
        ],
        "interfaces": [
          "IF-001",
          "IF-002",
          "IF-003",
          "IF-004",
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-009",
          "IF-010",
          "IF-011",
          "IF-012",
          "IF-013",
          "IF-014",
          "IF-015",
          "IF-016",
          "IF-017",
          "IF-018"
        ]
      },
      {
        "id": "AI-007",
        "components": [
          "NormalizationEngine",
          "ExtractionEngine",
          "PartMatchingEngine",
          "MarketPriceComparisonEngine",
          "DiagnosticReferenceEngine",
          "SymptomMappingEngine",
          "DeterministicValidationEngine",
          "LocalComponentCacheStore"
        ],
        "flows": [
          "F-003",
          "F-004",
          "F-005",
          "F-006",
          "F-008",
          "F-009"
        ],
        "interfaces": [
          "IF-017",
          "IF-018"
        ]
      },
      {
        "id": "AI-008",
        "components": [
          "TraceabilityLedger",
          "DeterministicValidationEngine",
          "VerificationResultAssembler",
          "SessionArtifactRepository",
          "LocalDatasetRegistry"
        ],
        "flows": [
          "F-004",
          "F-005",
          "F-006",
          "F-007",
          "F-009"
        ],
        "interfaces": [
          "IF-005",
          "IF-006",
          "IF-007",
          "IF-008",
          "IF-018"
        ]
      }
    ],
    "coverage_summary": {
      "functional_requirements_covered": 14,
      "functional_requirements_total": 14,
      "ai_constraints_covered": 8,
      "ai_constraints_total": 8,
      "data_policies_referenced": [
        "DH-001",
        "DH-002",
        "DH-003",
        "DH-004",
        "DH-005",
        "DH-006",
        "DH-007",
        "DH-008",
        "DH-009",
        "DH-010"
      ],
      "interfaces_realized": [
        "IF-001",
        "IF-002",
        "IF-003",
        "IF-004",
        "IF-005",
        "IF-006",
        "IF-007",
        "IF-008",
        "IF-009",
        "IF-010",
        "IF-011",
        "IF-012",
        "IF-013",
        "IF-014",
        "IF-015",
        "IF-016",
        "IF-017",
        "IF-018"
      ]
    }
  }
}
