# Requirements Specification

- System Name: NutriCompass UI Refresh
- Version: 1.0
- Produced By: RequirementsAnalyst (HADES Phase 1)
- Date: 2026-04-25
- Scope: Mobile app user interface refresh for the existing NutriCompass iOS application
- Source Basis: User request, attached screenshot description, and current repository structure

## functional_requirements
FR-001: Preserve the existing application feature set for scan capture, discovery search, personal library, evidence browsing, and analysis presentation while substantially updating the visual presentation layer.
FR-002: Apply a consistent dark sci-fi visual theme across all primary screens using deep dark backgrounds, blue-neon emphasis, translucent surfaces, layered glow treatments, and high-contrast text treatment.
FR-003: Present the app landing experience as a home screen headed by the NutriCompass brand title, a concise disclaimer block, a prominent circular scan action, an ingredient search field, an instructional content card, a primary analyze action, and a translucent bottom navigation bar.
FR-004: Support direct navigation from the home screen to scan capture, discovery search, personal library, evidence views, and analysis results without removing any existing navigation destinations already supported by the app shell.
FR-005: Preserve the current bottom-tab navigation model while restyling it to match the target visual direction with translucent materials, icon-first presentation, clear active state emphasis, and safe-area-aware placement.
FR-006: Render all major screens with a shared structural pattern consisting of a branded header zone, one or more translucent content cards, clearly separated content groups, and persistent affordances for backward navigation or tab return.
FR-007: Present loading, empty, success, and error states using the same visual language as the refreshed interface rather than falling back to default system styling.
FR-008: Keep all current user workflows operable with no additional mandatory steps introduced solely by the UI refresh unless a new step is required for clarity or accessibility.
FR-009: Allow the home screen search field to initiate or route into the existing discovery search functionality while preserving current query behavior and local search results.
FR-010: Allow the circular scan action on the home screen to initiate the existing scan capture flow with refreshed visuals and motion cues but without changing the underlying scan-processing capability.
FR-011: Present the instructional card on the home screen as a concise explanation of how to scan, search, or analyze, with copy that reinforces evidence-navigation positioning rather than medical guidance.
FR-012: Present primary call-to-action controls using a reusable emphasized button style that supports active, pressed, disabled, and loading states.
FR-013: Present secondary actions using reusable subdued button styles that remain visually distinct from primary actions while fitting the dark neon theme.
FR-014: Provide reusable card components for evidence summaries, saved items, statistics, filters, and interpretation sections so the refreshed UI remains consistent across screens.
FR-015: Provide reusable screen section headers that support title text, optional metadata, and optional trailing actions while maintaining consistent spacing and alignment.
FR-016: Provide reusable chip, pill, or segmented controls for filter state, scope toggles, and domain toggles shown in evidence and ingredient detail experiences.
FR-017: Present an evidence list or detail screen titled Evidence that can display an interaction pair heading such as Zinc × Potassium, stacked evidence cards, publication identifiers such as PMIDs, and concise evidence summaries.
FR-018: Allow the evidence screen to present multiple evidence cards in a scrollable layout that clearly separates title, source metadata, summary text, and any quantitative or categorical markers.
FR-019: Allow each evidence card to expose provenance-oriented metadata including publication identifier, source label, and evidence context when available from existing app data.
FR-020: Present an ingredient detail screen that can display a focal ingredient title, co-occurrence evidence, a terminology or hierarchy filter card, domain and depth toggles, and a ranked or scaled list of co-studied ingredients.
FR-021: Support a MeSH hierarchy filter presentation on the ingredient detail screen that allows the user to inspect or narrow the visible evidence context without implying that the UI refresh changes the underlying data model. [UNSPECIFIED - NEEDS CLARIFICATION: exact filterable hierarchy depth and current repository support for editable hierarchy selection are not explicit]
FR-022: Support domain and depth toggles on the ingredient detail screen with visually clear selection state, preserved current behavior where supported, and graceful fallback to read-only or noninteractive presentation where behavior is not yet implemented. [UNSPECIFIED - NEEDS CLARIFICATION: repository behavior for all screenshot toggle variants is not fully defined]
FR-023: Present co-studied ingredient bars or equivalent comparative visual summaries on the ingredient detail screen using reusable bar-chart or progress-row components sized for mobile readability.
FR-024: Present a library screen that includes a title, a terminology mapping call-to-action area, an ingredient or record search field, and a vertically scrollable list of saved research or evidence cards.
FR-025: Allow the library screen to preserve current saved-item actions such as browse, inspect, and select for analysis while updating only the presentation and interaction affordances.
FR-026: Present a reaction or interaction detail screen that can display compact stat cards, sectioned interpretation content, and clearly separated explanatory subsections.
FR-027: Present the analysis results screen with top-level actions, an interaction pair heading, advisory or boundary text, an interaction analysis card, and bars, metrics, or other compact summaries that communicate relative evidence or concern levels.
FR-028: Ensure that analysis result visuals remain informational and evidence-linked rather than prescriptive, even when shown through stronger visual hierarchy, color emphasis, or metric displays.
FR-029: Allow the analysis results screen to provide quick access to the underlying evidence list or relevant detail surfaces when such navigation is already supported by the current app architecture.
FR-030: Preserve all current disclaimer, provenance, and non-medical-boundary messaging requirements while integrating them into the refreshed layout rather than relegating them to hidden or secondary locations.
FR-031: Use responsive mobile layout rules so all refreshed screens render correctly on supported iPhone sizes, including smaller devices, notched devices, and dynamic safe-area configurations.
FR-032: Maintain readable touch targets for all interactive controls in accordance with mobile accessibility expectations, including scan triggers, navigation items, toggles, chips, search fields, and evidence-card actions.
FR-033: Maintain text readability under Dynamic Type scaling for all essential content, including disclaimers, card summaries, metrics, labels, and navigation affordances.
FR-034: Ensure color contrast remains sufficient for body text, labels, icons, and control states against dark and translucent backgrounds.
FR-035: Provide non-color state indicators for selection, priority, status, or active metrics so meaning is not conveyed by color alone.
FR-036: Support VoiceOver-accessible labeling and reading order for headers, cards, toggles, search fields, bottom navigation items, stat summaries, and chart-like rows.
FR-037: Ensure that decorative glow, blur, and translucency effects do not obscure content legibility or degrade interaction clarity.
FR-038: Provide motion behavior that reinforces navigation and hierarchy through subtle transitions, staged entrance, or focus shifts while avoiding excessive animation that could hinder usability.
FR-039: Respect reduced-motion accessibility settings by replacing nonessential motion with simplified transitions.
FR-040: Preserve keyboard and text-entry usability for search inputs, including clear focus state, placeholder text, submit behavior, and dismiss behavior appropriate to mobile interaction.
FR-041: Preserve current data-driven states from the existing SwiftUI view models and repositories so the UI refresh changes presentation and interaction polish rather than business logic outcomes.
FR-042: Reuse existing app flows and data sources for discovery, evidence, personal library, and analysis wherever possible, with any unsupported screenshot elements explicitly treated as presentation-only placeholders until backed by current functionality.
FR-043: Keep the refreshed UI compatible with offline-first operation already implied by the existing local storage and evidence architecture.
FR-044: Ensure the refreshed interface can accommodate long evidence titles, ingredient names, and disclaimer text without truncating critical meaning on standard mobile widths.
FR-045: Provide a visually consistent empty-state treatment for screens such as Evidence, Library, and Analysis when no relevant records are available.
FR-046: Provide a visually consistent error-state treatment for screens dependent on OCR, local search, or evidence composition, including retry and dismissal affordances where the current flow already supports recovery.
FR-047: Present search and filter affordances in a way that distinguishes input controls from static cards, even when both use translucent visual treatment.
FR-048: Support reusable metric or stat-card components for reaction detail and analysis results so quantitative summaries share consistent typography, spacing, and emphasis.
FR-049: Preserve the current app information architecture at the screen-flow level unless a screen grouping change is necessary to mirror the screenshot set more closely. [UNSPECIFIED - NEEDS CLARIFICATION: final mapping between screenshot concepts and existing tabs/screens requires implementation-phase confirmation]
FR-050: Make assumptions explicit in product copy and placeholder states wherever screenshot-driven UI patterns suggest features that are not fully evidenced in the current repository.

## ai_scope_constraints
AI-SC-001: PERMITTED — Use AI only to assist existing evidence analysis, OCR extraction, terminology mapping, or summary composition behaviors already present in the product scope.
AI-SC-002: PERMITTED — Use AI-generated content only as presentation-layer input when it remains bounded by existing evidence, provenance, and non-prescriptive policy constraints.
AI-SC-003: PERMITTED — Use AI to help rank, summarize, or structure information for display if the resulting UI remains traceable to underlying local evidence records.
AI-SC-004: FORBIDDEN — Do not introduce new autonomous decision-making behavior, medical advice, dosing guidance, diagnosis, or treatment recommendation as part of the UI refresh.
AI-SC-005: FORBIDDEN — Do not use visual emphasis, warning color, metric labels, or generated interpretation text to imply a clinical recommendation that the current app is not allowed to make.
AI-SC-006: FORBIDDEN — Do not represent speculative screenshot-inspired features as fully functional AI capabilities unless they are supported by the existing repository behavior.
AI-SC-007: FORBIDDEN — Do not hide provenance, uncertainty, or disclaimer information behind AI-generated summaries or condensed cards.
AI-SC-008: BOUNDARY — Any AI-produced summary shown in the refreshed interface must remain subordinate to evidence citations, provenance labels, and visible boundary messaging.
AI-SC-009: BOUNDARY — Any new interaction pattern that appears to offer recommendation or interpretation beyond current functionality requires explicit human approval before implementation.
AI-SC-010: BOUNDARY — If screenshot aesthetics suggest advanced personalization, predictive prioritization, or adaptive coaching, those behaviors must be treated as out of scope unless separately specified and approved.
AI-SC-011: BOUNDARY — AI-related interface copy must clearly frame outputs as informational, evidence-linked, and non-prescriptive.

## data_handling_policies
DHP-001: Existing user supplement records, saved library entries, and analysis session selections — preserve current local storage policy — restrict access to existing app data stores and view models — retain under current repository-defined local lifecycle.
DHP-002: Existing evidence records, provenance metadata, and publication identifiers — preserve current local retrieval and caching policy — expose only to screens and components that already consume evidence data — retain under current local cache and persistence lifecycle.
DHP-003: Search input text entered on Home or Library surfaces — process using the existing local discovery behavior — restrict access to search-related UI and current search services — retain only as required by existing app state. [UNSPECIFIED - NEEDS CLARIFICATION: persistent search-history policy is not defined]
DHP-004: Screenshot-inspired UI state such as selected filter chips, toggle state, and screen presentation preferences — store transiently in view state unless current app behavior already persists them — restrict access to the active UI flow — retain only for the active session unless explicitly persisted by existing functionality.
DHP-005: Accessibility preferences such as Dynamic Type, reduced motion, and platform contrast settings — consume through system-provided APIs only — restrict use to presentation adaptation — retain according to operating system behavior rather than app-defined persistence.
DHP-006: Visual theme assets, icons, gradients, and card styling tokens — store as bundled app resources or code-defined presentation tokens — restrict access to presentation components only — retain for the lifetime of the installed app version.
DHP-007: Analysis summaries and stat-card values shown in refreshed layouts — preserve current source-of-truth and derivation path from existing analysis services — restrict mutation by the UI layer — retain according to existing analysis-state persistence rules. [UNSPECIFIED - NEEDS CLARIFICATION: cross-launch persistence of completed analysis presentations is not fully specified]
DHP-008: Provenance, disclaimer, and interpretation text required for policy compliance — store and render in a way that prevents accidental omission from refreshed screens — restrict editorial changes to product-approved content sources — retain for the lifetime of the current app content version.
DHP-009: UI telemetry, behavioral analytics, or screenshot-matching instrumentation — treat as out of scope for the refresh unless separately specified — restrict any future collection to explicit product policy approval — retain according to a separately defined analytics policy. [UNSPECIFIED - NEEDS CLARIFICATION: no analytics requirement is stated in the request or current repository context]

## interface_specifications
### 4.1 User Interface Requirements
UI-001: Home screen — present branded hero layout with NutriCompass title, disclaimer text, circular scan button, ingredient search input, instruction card, primary analyze button, and translucent bottom navigation — interaction model: tap, type, scroll, and route to existing scan, search, and analysis flows.
UI-002: Evidence screen — present screen title, ingredient-pair heading, stacked evidence cards, publication metadata, and scrollable detail access — interaction model: vertical scroll with optional tap into deeper evidence context when supported.
UI-003: Ingredient detail screen — present ingredient heading, co-occurrence summary, MeSH hierarchy card, domain and depth toggles, and co-studied ingredient bars — interaction model: tap to toggle filters, inspect comparative rows, and navigate back.
UI-004: Library screen — present title, terminology mapping call-to-action, search field, and saved evidence or research cards — interaction model: type to search, tap to inspect or select saved records, and scroll through saved content.
UI-005: Reaction or interaction detail screen — present compact stat cards and sectioned interpretation content — interaction model: vertical reading flow with optional internal anchors or expandable sections if the current app supports them.
UI-006: Analysis results screen — present top actions, pair heading, advisory text, analysis summary card, metrics, and navigable evidence pathways — interaction model: review summary, inspect sections, and route to supporting evidence.
UI-007: Bottom navigation bar — present translucent persistent navigation with clear active-state emphasis and icon-plus-label semantics where space allows — interaction model: single-tap screen switching with current tab retained visually.
UI-008: Search input component — present neon-themed but readable text field styling with iconography, placeholder guidance, and focused-state distinction — interaction model: text entry, submit, clear, and keyboard-aware layout shifts.
UI-009: Reusable evidence card component — present title, source metadata, PMID or equivalent identifier, summary excerpt, and optional metric accents — interaction model: tap for detail or remain informational depending on current screen context.
UI-010: Reusable stat-card component — present compact numeric or categorical summary with label and optional explanatory caption — interaction model: primarily informational with optional tap for deeper context when supported.
UI-011: Reusable filter-chip or segmented-control component — present domain, depth, or taxonomy choices with selected and unselected states — interaction model: tap to update view state while maintaining accessible focus and announcement behavior.
UI-012: Reusable disclaimer and advisory surface — present policy-boundary text in a prominent but nonblocking card or inset — interaction model: immediately visible on relevant screens without requiring expansion to see core safety boundary language.
UI-013: Empty-state surface — present consistent message, iconography or illustration treatment, and recovery action where appropriate — interaction model: guide the user to scan, search, or return.
UI-014: Error-state surface — present concise issue description and recovery affordance aligned to the current flow — interaction model: retry, dismiss, or navigate back according to existing capabilities.

### 4.2 External API / Integration Requirements
API-001: Existing SwiftUI app shell and navigation state — internal bidirectional integration — data contract: refreshed UI components must consume current navigation and view-state bindings without altering the underlying functional destinations.
API-002: Existing scan capture and processing flow — internal inbound integration from Home and scan surfaces — data contract: refreshed UI triggers the same scan actions and consumes the same scan state outputs.
API-003: Existing discovery search service and view model — internal bidirectional integration — data contract: refreshed search fields submit the same query type and receive the same result group structures.
API-004: Existing personal library repository and view model — internal bidirectional integration — data contract: refreshed Library screens consume saved records, selection state, and detail routing already supported by the repository layer.
API-005: Existing evidence and provenance services — internal inbound integration — data contract: refreshed evidence cards and detail views consume current evidence summaries, identifiers, and provenance metadata without redefining source semantics.
API-006: Existing interaction analysis orchestration and presentation models — internal inbound integration — data contract: refreshed Analysis results screens consume current policy-reviewed analysis outputs and preserve disclaimer visibility.
API-007: iOS accessibility environment values — system inbound integration — data contract: font scaling, contrast, VoiceOver labels, and motion preferences must be honored by the presentation layer.
API-008: Screenshot reference set — design-reference-only integration — data contract: visual direction, composition cues, and component patterns inform the refresh but do not constitute executable product behavior.

### 4.3 Data Input Methods
INPUT-001: Home scan button input — user tap gesture — validation rules: route only to existing scan functionality and provide disabled or fallback state if scan is unavailable.
INPUT-002: Home and Library search text input — free-text ingredient or record query — validation rules: accept manual text entry, preserve existing search sanitization, and visually indicate empty, focused, and active states.
INPUT-003: Bottom navigation input — single-tap tab selection — validation rules: switch only among existing supported destinations and preserve current selection state.
INPUT-004: Evidence card selection input — tap gesture on card or trailing affordance — validation rules: open deeper context only when the repository currently provides a valid destination or detail state.
INPUT-005: Filter and toggle input — chip, segmented-control, or button selection — validation rules: update only supported local view state and visibly distinguish unsupported placeholder controls if final implementation cannot bind them to existing behavior.
INPUT-006: Analysis action input — tap on analyze or summary action control — validation rules: invoke only existing analysis workflows, provide loading feedback, and prevent duplicate submissions while work is in progress.
INPUT-007: Scroll input across card-based screens — vertical swipe gesture — validation rules: preserve content readability, maintain sticky or visible navigation affordances where specified, and avoid gesture conflicts with horizontal chip groups.
INPUT-008: Accessibility input methods — VoiceOver focus, Dynamic Type scaling, reduced motion preference, and standard iOS assistive interactions — validation rules: all core actions and essential information must remain reachable and understandable without reliance on visual effects alone.