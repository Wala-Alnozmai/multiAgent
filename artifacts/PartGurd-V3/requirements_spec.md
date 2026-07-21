# Requirements Specification

System Name: PartGuard iOS App
Version: 1.0
Produced By: RequirementsAnalyst (HADES Phase 1)
Date: 2026-05-31

## functional_requirements
FR-001: Render a Home screen with a branded app/logo area at the top; Acceptance Criteria: opening Home shows a dedicated branding/logo region before action buttons.
FR-002: Render exactly four primary Home CTAs in this order: Scan Receipt, Import Photo, Import Repair PDF, Estimate Repair; Acceptance Criteria: all four labels are visible verbatim and tappable in one vertical stack.
FR-003: Tapping Scan Receipt must enter the existing receipt scan flow; Acceptance Criteria: one tap routes to receipt scanning without requiring additional navigation.
FR-004: Tapping Import Photo must enter the existing photo import flow; Acceptance Criteria: one tap routes to photo import without requiring additional navigation.
FR-005: Tapping Import Repair PDF must enter the existing repair PDF import flow; Acceptance Criteria: one tap routes to PDF import without requiring additional navigation.
FR-006: Tapping Estimate Repair must start the diagnosis flow at Diagnosis screen A; Acceptance Criteria: one tap opens a screen titled Diagnosis with the first symptom prompt.
FR-007: Provide a custom bottom tab bar with tabs Home, My Garage, Settings; Acceptance Criteria: all three tabs are visible on main shell screens and switching tabs updates active state.
FR-008: Diagnosis screen A must show prompt What is the main symptom? with selectable options Loss of Power, Rough Idle, Engine Stalls, Poor Fuel Economy, Hard to Start, Engine Misfire, plus No matching symptom; Acceptance Criteria: all option labels are visible verbatim and individually tappable.
FR-009: Selecting any non-fallback symptom on Diagnosis screen A must navigate to Diagnosis screen B and persist selected symptom in flow state; Acceptance Criteria: next screen is Diagnosis screen B and prior symptom remains available for downstream lookup context.
FR-010: Selecting No matching symptom on Diagnosis screen A must navigate to the diagnosis free-entry screen; Acceptance Criteria: free-entry screen appears with text input.
FR-011: Diagnosis screen B must show prompt When does it happen? with options At Idle, During Acceleration, Cold Start, When Engine is Hot, plus I don't know; Acceptance Criteria: all option labels are visible verbatim and individually tappable.
FR-012: Selecting any non-fallback timing option on Diagnosis screen B must navigate to Possible Codes results and persist selected timing in flow state; Acceptance Criteria: results screen opens and selected timing remains available for downstream lookup context.
FR-013: Selecting I don't know on Diagnosis screen B must navigate to the diagnosis free-entry screen; Acceptance Criteria: free-entry screen appears with text input.
FR-014: Diagnosis free-entry screen must show title Diagnosis, prompt Describe a symptom or enter an OBD code, a text field with placeholder example car shakes when accelerating or P0100, and a Find Codes button; Acceptance Criteria: all elements render with the specified text and the button is enabled when validation passes.
FR-015: Tapping Find Codes must run the existing lookup path using free-entry input and navigate to Possible Codes; Acceptance Criteria: one valid submission opens Possible Codes results.
FR-016: Possible Codes results screen must show title Possible Codes and list rows containing code, score, diagnosis title text, and chevron disclosure; Acceptance Criteria: each row renders all four visual elements.
FR-017: Possible Codes list must support rows equivalent to screenshot examples (e.g., P0001 Score 3, P0087 Score 3, P0002 Score 2, P0130 Score 1, P0190 Score 1); Acceptance Criteria: list can display these code/score combinations with descending-score ordering when returned by data source.
FR-018: Diagnosis screens and Possible Codes screen must provide a back button affordance; Acceptance Criteria: back returns to the immediate prior screen in navigation stack.
FR-019: Back navigation must preserve in-progress diagnosis state (selected symptom, selected timing, and typed free-entry text) until flow exit; Acceptance Criteria: returning to a prior diagnosis step shows prior user selections/input unchanged.
FR-020: Settings must include sections Data, About, Licenses with text parity: Data shows MSRP update unavailable, About shows PartGuard Version 1.0, Licenses acknowledges OBDIICodes MIT and NHTSA-derived datasets; Acceptance Criteria: all section headers and required text strings are present verbatim.
FR-021: Preserve dark visual style and rounded custom controls/chrome across Home, Diagnosis, Possible Codes, Settings, and tab bar; Acceptance Criteria: in-scope screens use dark-theme surfaces and rounded component shapes consistent with screenshot styling.
FR-022: Scope is UX/behavior parity only; no new flows, no new business logic, no new dataset semantics; Acceptance Criteria: implementation changes are limited to parity with listed screens, labels, navigation, and presentation requirements.

## ai_scope_constraints
AI-SC-001: PERMITTED — Deterministic UI rendering and deterministic ranking display using existing app logic/data pipelines.
AI-SC-002: PERMITTED — Rule-based code lookup and symptom-to-code flow transitions already present in the app.
AI-SC-003: FORBIDDEN — Any autonomous diagnosis generation, repair recommendation generation, or treatment/advice synthesis beyond existing deterministic outputs.
AI-SC-004: FORBIDDEN — Any runtime rewriting of legal/license text, app version text, or mandated UI labels captured in this specification.
AI-SC-005: FORBIDDEN — Any hidden or automatic user-action execution (imports, scans, submissions) without explicit user interaction.
AI-SC-006: BOUNDARY — Any future AI-generated recommendations, cloud-model calls, or model-based ranking changes require explicit human product/legal approval before release.

## data_handling_policies
DHP-001: Diagnosis flow state (selected symptom, selected timing, free-entry text) — Store in in-memory session state for current navigation flow — Access limited to diagnosis/lookup UI and existing lookup coordinator — Retain until user exits flow or app session ends.
DHP-002: Free-entry symptom/OBD input text — Store transiently for lookup request context only — Access limited to existing lookup path used by Find Codes — Retain only for active flow unless existing persistence already configured [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-003: Possible code results (code, score, diagnosis title) — Source from existing deterministic data layer and display model — Access limited to results UI and existing downstream detail route — Retention follows existing app policy [UNSPECIFIED - NEEDS CLARIFICATION].
DHP-004: Settings content (MSRP notice, version string, licenses text) — Store in bundled/local app resources or existing constants — Access limited to Settings UI — Retain for app version lifetime.
DHP-005: Screenshot-parity visual tokens (dark palette, corner radius, chrome style) — Store in local UI theme assets/constants — Access limited to presentation layer — Retain for app version lifetime.
DHP-006: New telemetry for this parity task — No additional data collection required by this specification — Access not applicable unless separately approved — Retention policy for any new telemetry is out of scope [UNSPECIFIED - NEEDS CLARIFICATION].

## interface_specifications
### 4.1 user_interface_requirements
UI-001: Home screen — Branding/logo area plus four primary CTAs — Single-tap CTA entry interactions as defined in FR-003 to FR-006.
UI-002: Bottom tab bar — Custom rounded bar with Home/My Garage/Settings items and active-state indication — Single-tap tab switching.
UI-003: Diagnosis screen A — Title Diagnosis, symptom prompt, six primary symptom options, one fallback option — Single-tap option selection with forward navigation.
UI-004: Diagnosis screen B — Title Diagnosis, timing prompt, four primary timing options, one fallback option — Single-tap option selection with forward navigation.
UI-005: Diagnosis free-entry screen — Title Diagnosis, prompt text, text field, Find Codes CTA — Text entry plus CTA submission interaction.
UI-006: Possible Codes screen — Title Possible Codes with list rows containing code, score badge/text, diagnosis title, and chevron — Row tap triggers existing downstream navigation.
UI-007: Settings screen — Sections Data/About/Licenses with required copy — Scroll/read interaction with standard tap targets for actionable rows.
UI-008: Back affordance — Visible on diagnosis and results screens — Tap returns to immediate prior stateful step.
UI-009: Visual style system — Dark surfaces, rounded controls, rounded chrome, screenshot-parity spacing hierarchy — Non-functional presentation requirement applied consistently across in-scope screens.

### 4.2 external_api_integration_requirements
API-001: Existing import/scan/lookup integrations — Bidirectional as currently implemented — Data contract unchanged by this parity scope.
API-002: Diagnosis-to-code lookup integration — App-internal request/response using existing coordinator and datasets — Contract remains code list with score and diagnosis title fields.
API-003: New external integrations for parity work — None — No additional API contracts introduced.

### 4.3 data_input_methods
INPUT-001: Home CTA tap — Action selection input — Validate single-tap activation and correct destination mapping per FR-003 to FR-006.
INPUT-002: Tab selection tap — Navigation input — Validate active-tab state changes and corresponding screen switch.
INPUT-003: Diagnosis option tap (A/B) — Categorical symptom/timing input — Validate one selection event produces one deterministic navigation transition.
INPUT-004: Diagnosis fallback tap (No matching symptom, I don't know) — Fallback categorical input — Validate transition to free-entry screen.
INPUT-005: Free-entry text input — Symptom phrase or OBD code text input — Validate non-empty input before Find Codes submission [UNSPECIFIED - NEEDS CLARIFICATION for exact validation regex/length].
INPUT-006: Find Codes button tap — Lookup submit input — Validate navigation to Possible Codes upon successful existing lookup execution.
INPUT-007: Possible code row tap — Result selection input — Validate existing downstream disclosure/navigation behavior.
INPUT-008: Back button tap — Navigation reversal input — Validate return to previous screen with preserved diagnosis state as defined in FR-019.
