# Architecture Document

- System Name: PartGuard iOS App UI Refresh
- Version: 1.0
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-05-31
- Scope: Screenshot-parity visual refresh only. Existing coordinators, deterministic workflows, datasets, models, and route outcomes remain unchanged unless a view shell is required to expose the refreshed presentation.

## component_diagram

This architecture layers a screenshot-matching presentation shell over the existing SwiftUI app. The refresh is intentionally view-first: it adds a centralized theme/token layer, a reusable component library, and a custom root shell for tab presentation, while preserving the current deterministic coordinators and data sources.

```mermaid
flowchart TD
    A[PartGuardApp.swift] --> B[RootAppShell]
    B --> C[ThemeTokenLayer]
    B --> D[ScreenChromeAndBackgroundLayer]
    B --> E[BottomTabBarPresenter]
    B --> F[HomeScreenComposer]
    B --> G[GarageShellView]
    B --> H[SettingsShellView]
    F --> I[Existing IngestionView Destinations]
    F --> J[DiagnosticEntryRouter]
    J --> K[DiagnosticFlowShell]
    K --> L[PossibleCodesListComposer]
    K --> M[JoinedCodeDetailPresenter]
    D --> N[Shared Loading/Empty/Error Surfaces]
    C --> O[Reusable Component Library]
    O --> F
    O --> K
    O --> G
    O --> H
    K --> P[DirectLookupCoordinator]
    I --> Q[SessionCoordinator]
```

### Component: RootAppShell
- Responsibility: Own the screenshot-matching root composition, selected tab state, shared safe-area chrome, and navigation entry points while preserving existing feature destinations.
- Inputs: App readiness from `PartGuardApp`, selected tab state, theme tokens, environment coordinators, and screenshot-derived layout rules.
- Outputs: Home, My Garage, and Settings root tabs; deep links into existing `IngestionView` and `DiagnosticLookupView` destinations.
- Dependencies: `PartGuardApp.swift`, `HomeView`, `DiagnosticLookupView`, `NavigationStack`, `ThemeTokenLayer`, `BottomTabBarPresenter`, `ScreenChromeAndBackgroundLayer`.
- Modify Or Extend: `PartGuardApp/App/PartGuardApp.swift`, `PartGuardApp/Features/Home/HomeView.swift`.
- Traces To: FR-001, FR-006, FR-007, FR-008, FR-019, FR-020, UI-001, UI-003, UI-004, NFR-001.

### Component: ThemeTokenLayer
- Responsibility: Define a single source of truth for dark-theme colors, typography, spacing, radii, strokes, shadows, and interaction-state styling.
- Inputs: Screenshot-derived token values, system accessibility settings, and bundled asset names.
- Outputs: Token sets consumed by all refreshed screens and shared components.
- Dependencies: SwiftUI environment values, bundled resources, `SharedUI` views.
- Modify Or Extend: New `PartGuardApp/Features/SharedUI/PartGuardTheme.swift` and optional token extensions split from `SharedComponents.swift`.
- Traces To: FR-002, FR-003, FR-017, FR-018, FR-019, NFR-001, NFR-002, NFR-003, NFR-004, NFR-009, NFR-010, NFR-011, DHP-002, DHP-004.

### Component: ScreenChromeAndBackgroundLayer
- Responsibility: Apply the dark textured background, top safe-area status treatment, vignette, and screen container styling consistently across all in-scope screens.
- Inputs: Theme tokens, bundled texture asset, gradient stops, and per-screen title metadata.
- Outputs: A reusable background and header wrapper around Home, diagnostic, possible-codes, garage, and settings screens.
- Dependencies: `ThemeTokenLayer`, bundled texture assets, SwiftUI safe-area APIs.
- Modify Or Extend: New `PartGuardApp/Features/SharedUI/PartGuardScreenChrome.swift`; new bundled assets under `PartGuardApp/Resources/` or the asset catalog.
- Traces To: FR-002, FR-003, FR-019, UI-001, UI-004, UI-005, NFR-001, DHP-002.

### Component: BottomTabBarPresenter
- Responsibility: Render the screenshot-matching bottom tab bar with Home, My Garage, and Settings items, including the active pill highlight and pressed states.
- Inputs: `selectedTab`, icon/title metadata, focus state, and accessibility settings.
- Outputs: Visual tab selection updates and deterministic tab routing inside `RootAppShell`.
- Dependencies: `RootAppShell`, `ThemeTokenLayer`, reusable tab item view.
- Modify Or Extend: New `PartGuardApp/Features/SharedUI/PartGuardTabBar.swift`; `PartGuardApp/Features/Home/HomeView.swift` for root-shell integration.
- Traces To: FR-007, FR-008, FR-017, FR-019, UI-003, UI-012, NFR-003, NFR-008, NFR-011, DHP-003.

### Component: Reusable Component Library
- Responsibility: Supply screenshot-matched reusable views for logo card, primary CTA buttons, diagnosis option buttons, fallback option button, list rows, section headers, and restyled loading/empty/error states.
- Inputs: Theme tokens, button/list content, state flags, and optional badge values.
- Outputs: Consistent view building blocks used by Home, diagnostic flows, settings, and any restyled result surfaces.
- Dependencies: `ThemeTokenLayer`, `SharedComponents.swift`, `ScreenChromeAndBackgroundLayer`.
- Modify Or Extend: `PartGuardApp/Features/SharedUI/SharedComponents.swift`; new `PartGuardApp/Features/SharedUI/PartGuardButtons.swift`; new `PartGuardApp/Features/SharedUI/PartGuardRows.swift`.
- Traces To: FR-004, FR-005, FR-010, FR-011, FR-013, FR-015, FR-017, FR-018, UI-002, UI-006, UI-007, UI-008, UI-010, UI-012, UI-013, UI-014, UI-015.

### Component: HomeScreenComposer
- Responsibility: Compose the screenshot-matching Home screen with logo card, four vertically stacked CTAs, and unchanged navigation mappings.
- Inputs: Four CTA definitions and current navigation environment.
- Outputs: CTA taps routing to existing deterministic destinations.
- Dependencies: `RootAppShell`, `Reusable Component Library`, existing `IngestionView`, existing `DiagnosticLookupView`.
- Modify Or Extend: `PartGuardApp/Features/Home/HomeView.swift`.
- Traces To: FR-001, FR-004, FR-005, FR-006, UI-001, UI-002, INPUT-001, NFR-001, NFR-002, NFR-004.

### Component: GarageShellView
- Responsibility: Provide the screenshot-matching middle-tab presentation without introducing vehicle persistence, garage business rules, or new data schemas.
- Inputs: Selected tab state and any read-only local copy approved for the screenshot shell.
- Outputs: A presentational garage surface only; no new write paths or stored entities.
- Dependencies: `RootAppShell`, `ThemeTokenLayer`, `Reusable Component Library`.
- Modify Or Extend: New `PartGuardApp/Features/Garage/GarageView.swift`.
- Traces To: FR-001, FR-007, FR-008, FR-017, FR-020, UI-003, UI-012, NFR-001, DHP-003.

### Component: DiagnosticFlowShell
- Responsibility: Recompose direct lookup into screenshot-like diagnosis and symptom entry shells while continuing to use the current deterministic `DirectLookupCoordinator`.
- Inputs: Initial launch mode from Home CTA (`code` or `symptom`), existing coordinator state, current query input, and selected symptom identifier.
- Outputs: Question-style presentation, option selection, deterministic progression, and detail navigation.
- Dependencies: `DiagnosticLookupView`, `DirectLookupCoordinator`, `Reusable Component Library`, `ScreenChromeAndBackgroundLayer`.
- Modify Or Extend: `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`.
- Traces To: FR-001, FR-009, FR-010, FR-011, FR-012, FR-019, UI-005, UI-006, UI-007, UI-012, INPUT-003, INPUT-004, INPUT-005.

### Component: PossibleCodesListComposer
- Responsibility: Render the screenshot-style Possible Codes list rows using existing deterministic code candidates, existing ordering, and any already-available numeric score source without introducing a new ranking algorithm.
- Inputs: Ordered candidate codes, optional existing score value, description text, and row selection target.
- Outputs: Styled list rows with code title, optional blue badge, subtitle, chevron, and separators.
- Dependencies: `DiagnosticFlowShell`, `DirectLookupCoordinator`, existing deterministic lookup outputs, `Reusable Component Library`.
- Modify Or Extend: `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift` or new `PartGuardApp/Features/DiagnosticLookup/PossibleCodesListView.swift`.
- Traces To: FR-001, FR-013, FR-014, FR-017, UI-008, UI-009, UI-012, INPUT-006, DHP-003.

### Component: SettingsShellView
- Responsibility: Present the screenshot-like Settings screen with section headers, muted text, app metadata, and a licenses block, while remaining read-only in this phase.
- Inputs: Bundle version/build metadata, bundled license/legal resource, and static explanatory text.
- Outputs: Read-only settings sections and license navigation.
- Dependencies: `RootAppShell`, `ThemeTokenLayer`, `Reusable Component Library`, `Info.plist`, bundled legal resource.
- Modify Or Extend: New `PartGuardApp/Features/Settings/SettingsView.swift`; new bundled legal resource under `PartGuardApp/Resources/Legal/`.
- Traces To: FR-015, FR-016, FR-017, FR-019, UI-010, UI-011, UI-012, NFR-001, NFR-002, DHP-002.

### Component: StateAndAccessibilityAdapter
- Responsibility: Normalize interaction states, Dynamic Type, contrast, focus, VoiceOver labels, and restyled loading/empty/error surfaces across the refresh.
- Inputs: iOS content size category, contrast settings, reduce transparency, focus/pressed/disabled state, and current coordinator loading/error state.
- Outputs: Accessible layout adaptation and deterministic interaction styling.
- Dependencies: `ThemeTokenLayer`, `Reusable Component Library`, `SharedComponents.swift`, existing coordinators.
- Modify Or Extend: `PartGuardApp/Features/SharedUI/SharedComponents.swift`; all refreshed view files.
- Traces To: FR-017, FR-018, NFR-008, NFR-009, NFR-010, NFR-011, UI-012, UI-015, INPUT-008, AI-SC-009, DHP-003, DHP-004.

### File And View Extension Map

| Surface | Action | Implementation Guidance |
| --- | --- | --- |
| `PartGuardApp/App/PartGuardApp.swift` | Modify | Keep environment injection unchanged; swap the current root with `RootAppShell` only after bootstrap succeeds. |
| `PartGuardApp/Features/Home/HomeView.swift` | Modify | Move root-tab responsibility out of the plain `TabView` layout and recompose Home with a logo card and four CTA buttons. |
| `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift` | Modify | Split current segmented/list presentation into screenshot-like code-entry, symptom-entry, and possible-codes shells backed by the existing coordinator. |
| `PartGuardApp/Features/Verification/VerificationResultsView.swift` | Extend | Apply the shared theme, chrome, and row tokens where these screens remain reachable from refreshed entry points; do not alter result logic. |
| `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift` | Extend | Apply shared chrome and typography tokens only; leave data assembly and disclaimer behavior unchanged. |
| `PartGuardApp/Features/Review/ReviewViews.swift` | Extend | Reuse button, badge, and state-surface tokens for visual consistency without changing OCR review behavior. |
| `PartGuardApp/Features/SharedUI/SharedComponents.swift` | Modify | Convert generic loading and empty states into token-driven dark-theme variants; keep their behaviors unchanged. |
| `PartGuardApp/Features/SharedUI/PartGuardTheme.swift` | New | Hold token definitions, semantic colors, typography, spacing, radii, and interaction-state styling. |
| `PartGuardApp/Features/SharedUI/PartGuardScreenChrome.swift` | New | Wrap screens in the dark textured background and top safe-area header treatment. |
| `PartGuardApp/Features/SharedUI/PartGuardTabBar.swift` | New | Provide the custom bottom tab bar and active pill presentation. |
| `PartGuardApp/Features/Garage/GarageView.swift` | New | Add a presentation-only My Garage shell with no persistence or mutation logic. |
| `PartGuardApp/Features/Settings/SettingsView.swift` | New | Add a read-only settings-like screen with legal/licenses presentation sourced from bundled resources. |
| `PartGuardApp/Resources/Legal/` and texture assets | New | Store the background texture, logo treatment assets, and static licenses/legal content locally. |

### Screen Composition Notes

- Home: A full-screen dark-textured surface with shared top chrome, a centered logo card, and exactly four CTA buttons. The four CTA mappings should be `Receipt Verification`, `Estimate Support`, `Code Lookup`, and `Symptom Lookup`, because those are the four existing entry-capable flows already present in the app.
- Diagnosis flow and symptom flow: `DiagnosticLookupView` becomes the shared host, but the initial state is deep-linked from Home so the user lands directly on either a code-entry shell or a symptom-question shell instead of a generic segmented control. A back button, title, and question block stay within the shared screen chrome.
- Possible Codes list: The list sits after symptom-driven deterministic candidate resolution or any existing code-candidate output already present in the app. The row layout is purely presentational: code title on the left, optional score pill, subtitle, chevron, and separators. The list may not invent ordering or scores.
- My Garage tab: Because no garage data model or persistence surface exists in the current workspace, this tab is a presentational shell only in this phase. It must not add vehicle storage, editing, or new entities.
- Settings tab: This is a read-only settings-like screen with grouped sections, muted explanatory copy, app version/build, and a licenses block. It should use bundled legal text only.

### Asset And Background Strategy

- Use one bundled dark texture asset, tiled or stretched behind a tokenized gradient, with a subtle vignette overlay for depth.
- Keep all visual assets local to the bundle; no remote image or theme loading is allowed.
- Use semantic token names rather than hard-coded hex values in views because NFR-005, NFR-006, and NFR-007 explicitly mark final extracted values as pending screenshot-token extraction.
- Keep the logo card and any decorative separators as assets or vector shapes inside `SharedUI`; do not embed screenshot fragments directly.

### State Handling

| State | Owner | Lifetime | Notes |
| --- | --- | --- | --- |
| `selectedTab` | `RootAppShell` | Runtime session | Values: `home`, `garage`, `settings`; stored in memory only per DHP-003. |
| `homeNavigationTarget` | `HomeScreenComposer` | Runtime navigation event | Maps each CTA to an existing destination; no new workflow enum required if existing routes can be reused. |
| `diagnosticEntryMode` | `DiagnosticFlowShell` | Runtime session | Seeded by Home CTA as `code` or `symptom`; replaces the current visible segmented-control-first experience. |
| `selectedPossibleCode` | `PossibleCodesListComposer` | Runtime navigation event | Drives row highlight and detail navigation only. |
| `pressed/focused/disabled` | Reusable components | Interaction event | Never persisted; deterministic visual feedback only. |
| `loading/empty/error` | Existing coordinators + shared state views | Existing feature lifetime | Presentation refresh only; no logic or retry semantics change. |

### Compatibility Assumptions

- The refresh assumes the iOS 18-era baseline already noted in repo memory and `README.md`; the preferred runtime target remains an iPhone 16 class simulator on iOS 18.x.
- Use SwiftUI-native layout and navigation APIs, including `safeAreaInset`, `scrollContentBackground(.hidden)`, `NavigationStack`, and symbol rendering, rather than introducing UIKit tab-controller bridging.
- The bottom tab bar should be implemented as a custom SwiftUI surface layered within the root shell so the visual pill highlight can match the screenshots without changing navigation semantics.
- If the deployment target is later lowered below iOS 18, that becomes a separate compatibility task and is out of scope for this architecture.

## data_flow_spec

### Flow: app_bootstrap_and_theme_resolution
- Source: `PartGuardApp.swift` after `AppEnvironment` finishes bootstrap.
- Destination: `RootAppShell`, `ThemeTokenLayer`, and `ScreenChromeAndBackgroundLayer`.
- Data: Existing environment objects, screenshot-derived token table, bundled texture/logo asset names, and system accessibility settings.
- Trigger: App startup success state.
- Traces To: FR-001, FR-002, FR-003, FR-019, NFR-001, NFR-002, NFR-003, NFR-004, DHP-002, DHP-004.

### Flow: root_tab_selection
- Source: User tap on Home, My Garage, or Settings in the custom bottom tab bar.
- Destination: `RootAppShell` selected-tab state and the corresponding screen presenter.
- Data: `RootTab` enum value, pressed/focused state, and accessibility label metadata.
- Trigger: Tab tap or focus movement.
- Traces To: FR-007, FR-008, FR-017, UI-003, UI-012, INPUT-002, NFR-008, NFR-011, DHP-003.

### Flow: home_cta_navigation
- Source: User tap on one of the four Home CTA buttons.
- Destination: Existing `IngestionView` routes or `DiagnosticLookupView` deep-linked with a launch mode.
- Data: CTA identifier and mapped destination (`receiptVerification`, `estimateSupport`, `codeLookup`, `symptomLookup`).
- Trigger: CTA tap.
- Traces To: FR-001, FR-005, FR-006, UI-001, UI-002, INPUT-001, NFR-008.

### Flow: diagnostic_question_and_symptom_progression
- Source: User enters an OBD code, taps Look Up, or selects a symptom option from the screenshot-style question shell.
- Destination: Existing `DirectLookupCoordinator`, then `DiagnosticFlowShell`.
- Data: Normalized code string or existing symptom identifier; unchanged coordinator result state; fallback-option selection state.
- Trigger: User submission or option tap.
- Traces To: FR-009, FR-010, FR-011, FR-012, UI-005, UI-006, UI-007, INPUT-003, INPUT-004, INPUT-005, DHP-003.

### Flow: possible_codes_list_rendering
- Source: Existing deterministic candidate-code collection exposed by the current diagnostic flow, or an already-approved existing deterministic adapter over current lookup output.
- Destination: `PossibleCodesListComposer`, then joined-code detail presentation.
- Data: Code identifier, title, subtitle, optional existing score value, row selection state, and navigation target.
- Trigger: Symptom-path resolution or candidate-list presentation event.
- Traces To: FR-013, FR-014, UI-008, UI-009, INPUT-006, AI-SC-002, DHP-003.

### Flow: settings_and_licenses_presentation
- Source: Settings tab selection and optional tap on a licenses row.
- Destination: `SettingsShellView` and a local licenses detail surface.
- Data: Bundle version/build values, bundled legal text resource, section metadata, and read-only navigation state.
- Trigger: Tab tap or row tap.
- Traces To: FR-015, FR-016, UI-010, UI-011, INPUT-007, DHP-002, DHP-003.

### Flow: accessibility_adaptation_and_interaction_state_updates
- Source: iOS content size, contrast, transparency, focus, and pressed-state changes.
- Destination: `ThemeTokenLayer`, `Reusable Component Library`, and all in-scope refreshed views.
- Data: `DynamicTypeSize`, contrast preference, reduce-transparency flag, VoiceOver focus, selected state, pressed state, and disabled state.
- Trigger: System accessibility change or control interaction event.
- Traces To: FR-017, FR-018, UI-012, UI-015, INPUT-008, NFR-009, NFR-010, NFR-011, AI-SC-009, DHP-004.

## constraint_map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
| --- | --- | --- | --- |
| AI-SC-001 | PERMITTED — Deterministic UI rendering from existing local/state data sources. | `RootAppShell`, `ThemeTokenLayer`, existing coordinators | Every new screen and component binds only to existing `@Environment` coordinators, local `@State`, and bundled assets. No remote content or new inference sources are introduced. |
| AI-SC-002 | PERMITTED — Deterministic display of existing computed values (including code scores) produced by current non-UI pipelines. | `PossibleCodesListComposer`, `DiagnosticFlowShell`, existing result/detail views | The refresh may restyle and reposition existing deterministic values, but it may not compute new scores, rankings, or diagnoses in the view layer. Any score badge must bind to an already-existing numeric field. |
| AI-SC-003 | FORBIDDEN — Generating new diagnoses, probable causes, or repair recommendations beyond existing deterministic outputs. | `DiagnosticFlowShell`, `PossibleCodesListComposer`, existing coordinator boundaries | Diagnosis and symptom shells are presentation wrappers only. They cannot synthesize new candidate codes, advice text, or explanatory copy that is not already produced by the current deterministic pipeline. |
| AI-SC-004 | FORBIDDEN — Generating unsupported medical advice, safety advice, or repair actions not present in existing deterministic app content. | `SettingsShellView`, `DiagnosticFlowShell`, `EstimateSupportView`, `VerificationResultsView` | New UI copy is limited to descriptive labels, section titles, and legal/static explanatory text. No new actionable repair or safety guidance is authored in the refresh. |
| AI-SC-005 | FORBIDDEN — Using generative AI to alter, rank, or override existing diagnosis/question flow outcomes. | Existing coordinators, `DiagnosticFlowShell`, `PossibleCodesListComposer` | The refreshed shells must preserve current deterministic selection outcomes. Introducing a new ranking or scoring algorithm for the Possible Codes screen is explicitly out of scope. |
| AI-SC-006 | FORBIDDEN — Using generative AI to change displayed code descriptions, legal/license text, or settings explanatory content at runtime. | `SettingsShellView`, joined-code detail views, bundled resources | Code descriptions continue to come from current datasets. Legal/licenses content comes from local bundled resources. Nothing in the architecture permits runtime rewriting or summarization. |
| AI-SC-007 | BOUNDARY — Any future introduction of AI-generated text, ranking, or advice requires explicit human product/legal approval before implementation. | `RootAppShell`, `ThemeTokenLayer`, architecture boundary itself | New shared UI surfaces accept plain deterministic models only. If a future product direction requests generated score text, summaries, or ranking, that is a separate requirements change and not part of this architecture. |
| AI-SC-008 | BOUNDARY — Any future cloud AI dependency requires explicit security/privacy approval and is out of scope for this UI-only phase. | Asset pipeline, `ThemeTokenLayer`, `ScreenChromeAndBackgroundLayer` | All theme assets, textures, and legal resources are bundled locally. The UI refresh does not add remote asset fetches, cloud rendering, or AI-backed personalization. |
| AI-SC-009 | PERMITTED — Accessibility adaptation based on iOS system settings (Dynamic Type, contrast preferences) when performed deterministically. | `StateAndAccessibilityAdapter`, `ThemeTokenLayer`, reusable components | Dynamic Type, contrast, focus, and reduced-transparency adaptations are handled through standard SwiftUI environment values and deterministic token substitution. |

### Scope Guards

| Guard | Enforcement |
| --- | --- |
| No new business logic | Coordinators, domain engines, and dataset queries remain unchanged; only UI composition and styling layers are added or extended. |
| No new data schema changes | No existing models, persistence schemas, or dataset contracts are changed. New bundled texture or legal files are static resources only. |
| No navigation regressions | Existing destinations stay reachable; the refresh only changes the entry presentation and root tab shell. |

### design_decisions_log

DD-001: Introduce a centralized theme/token layer under `Features/SharedUI` instead of continuing with inline colors and fonts. Rationale: screenshot parity and consistency across Home, diagnosis, settings, and tab chrome cannot be maintained view-by-view. Traces To: FR-002, FR-003, FR-017, FR-019, NFR-001, NFR-002, NFR-003, NFR-004.

DD-002: Keep the existing coordinators and deterministic data flows unchanged, and move screenshot matching into a presentation shell. Rationale: the request explicitly calls for minimal functional change and no new business logic or data schema changes. Traces To: FR-001, FR-006, FR-012, FR-014, FR-020.

DD-003: Recompose the root into a custom bottom-tab shell with Home, My Garage, and Settings, but retain existing SwiftUI navigation destinations under the hood. Rationale: the screenshots require a pill-style tab bar, while the existing app already has valid route targets that should not be reimplemented. Traces To: FR-006, FR-007, FR-008, UI-003, UI-012.

DD-004: Use four Home CTAs mapped to `Receipt Verification`, `Estimate Support`, `Code Lookup`, and `Symptom Lookup`. Rationale: these are the four existing entry-capable actions already present in the workspace, so the Home refresh can satisfy the screenshot structure without inventing new workflows. Traces To: FR-001, FR-005, FR-006, UI-001.

DD-005: Treat the diagnosis and symptom screens as shells over the current `DirectLookupCoordinator` rather than as a new diagnostic engine. Rationale: the screenshot can be matched by changing screen composition, not coordinator behavior. Traces To: FR-009, FR-010, FR-011, FR-012, AI-SC-001, AI-SC-005.

DD-006: Model the Possible Codes row as a presentation adapter with an optional score badge, not a new scoring algorithm. Rationale: no numeric candidate-code score is visible in the currently inspected workspace surfaces, so inventing one would violate the no-business-logic constraint and AI scope boundaries. Traces To: FR-013, FR-014, AI-SC-002, AI-SC-005.

DD-007: Add `GarageShellView` as a presentation-only shell. Rationale: the screenshots require a My Garage tab, but the current repo has no garage model, persistence, or edit flow; the architecture must avoid creating one in this phase. Traces To: FR-007, FR-008, FR-020.

DD-008: Add `SettingsShellView` with bundled legal content and app metadata only. Rationale: the requirements demand a settings-like screen and licenses block, but no existing settings or legal screen is present in the visible SwiftUI tree; a read-only bundle-backed shell satisfies the UI requirement without changing business logic. Traces To: FR-015, FR-016, FR-020, DHP-002.

DD-009: Use a bundled texture plus gradient strategy for the dark background instead of screenshot slicing or remote theme assets. Rationale: this produces a maintainable, accessible visual system and keeps the entire refresh local to the app bundle. Traces To: FR-002, FR-003, NFR-001, DHP-002, AI-SC-008.

DD-010: Enforce accessibility at the reusable-component level instead of screen-by-screen overrides. Rationale: 44x44 hit targets, contrast, Dynamic Type growth, and deterministic pressed/selected states are easiest to preserve when encoded once in shared button, row, and tab components. Traces To: FR-017, FR-018, NFR-008, NFR-009, NFR-010, NFR-011, AI-SC-009.

DD-011: Keep final color, type, spacing, and radius values tokenized until screenshot extraction is complete. Rationale: the Phase 1 requirements explicitly mark exact token values as unspecified pending extraction from shipped screenshots, so the architecture must preserve named placeholders rather than guess literal values. Traces To: NFR-005, NFR-006, NFR-007, UI-016.