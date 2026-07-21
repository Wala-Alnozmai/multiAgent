# component_diagram

## Metadata
- System Name: NutriCompass UI Refresh
- Version: 1.0
- Produced By: DesignModeler (HADES Phase 2)
- Based On: requirements_spec.md
- Date: 2026-04-25
- Architecture Style: SwiftUI presentation-layer refresh over existing local-first services and repositories
- Assumptions:
	- Existing primary tabs remain Home, Library, and Analysis, with Home continuing to host discovery and scan entry points.
	- Evidence detail and ingredient detail are implemented as routed detail surfaces launched from Home or Analysis rather than as new top-level tabs.
	- Screenshot-inspired controls without backing behavior ship as presentation-only placeholders with explicit labels and disabled or read-only affordances.

## Component: RefreshThemeTokenCatalog
- Responsibility: Defines the reusable visual design system for the refresh, including colors, materials, typography, spacing, corner radii, shadow and glow layers, icon treatment, and motion timing.
- Inputs: Product-approved theme values, iOS accessibility environment values, bundled visual assets.
- Outputs: Shared theme tokens consumed by all refreshed screens and controls.
- Dependencies: iOS system colors and accessibility APIs, bundled asset catalog.
- Traces To: FR-002, FR-012, FR-013, FR-014, FR-015, FR-031, FR-033, FR-034, FR-037, FR-038, FR-039, DHP-005, DHP-006

## Component: RefreshSurfaceStyleLibrary
- Responsibility: Converts theme tokens into reusable container and control styles for cards, buttons, chips, search fields, stat tiles, disclaimers, and bottom navigation chrome.
- Inputs: RefreshThemeTokenCatalog tokens, control state, accessibility contrast and motion settings.
- Outputs: Reusable style recipes with active, pressed, disabled, loading, focused, and selected variants.
- Dependencies: RefreshThemeTokenCatalog.
- Traces To: FR-005, FR-006, FR-007, FR-012, FR-013, FR-014, FR-015, FR-016, FR-032, FR-034, FR-035, FR-037, FR-038, FR-039, UI-008, UI-009, UI-010, UI-011, UI-012, UI-013, UI-014

## Component: AccessibilityAdaptationLayer
- Responsibility: Applies Dynamic Type, VoiceOver labeling, reduced motion, contrast adaptation, touch-target sizing, and non-color state indicators consistently across the refreshed UI.
- Inputs: SwiftUI environment accessibility values, control metadata, semantic labels supplied by screen components.
- Outputs: Adapted layouts, readable content ordering, simplified motion, and accessible labels and hints.
- Dependencies: RefreshThemeTokenCatalog, RefreshSurfaceStyleLibrary, iOS accessibility environment values.
- Traces To: FR-031, FR-032, FR-033, FR-034, FR-035, FR-036, FR-037, FR-038, FR-039, FR-040, DHP-005, API-007, INPUT-008

## Component: RefreshNavigationCoordinator
- Responsibility: Preserves the existing app information architecture and tab model while adding explicit routing hooks for Home hero actions, evidence detail, ingredient detail, scan flow, and analysis result drill-down.
- Inputs: Tab selections, button taps, deep-link style route intents emitted from refreshed screens, existing AppEnvironment bindings.
- Outputs: NavigationStack pushes, sheet presentations, tab changes, and safe-area-aware bottom navigation state.
- Dependencies: Existing AppEnvironment, existing RootTabView, HomeRefreshScreen, LibraryRefreshScreen, AnalysisRefreshScreen, EvidenceScreen, IngredientDetailScreen, ScanFlowView.
- Traces To: FR-004, FR-005, FR-006, FR-008, FR-029, FR-049, API-001, INPUT-001, INPUT-003, INPUT-004, INPUT-006

## Component: HomeRefreshScreen
- Responsibility: Re-composes the existing Home tab into a branded landing surface with title, disclaimer, circular scan action, search input, instructional card, analyze action, and routes into existing scan, search, and analysis flows.
- Inputs: Search query state, scan availability state, analysis selection count, featured discovery data, navigation state.
- Outputs: User route intents to scan flow, discovery search results, selected record detail, library, evidence, and analysis destinations.
- Dependencies: RefreshNavigationCoordinator, HomeSearchBar, CircularScanAction, InstructionCard, CTAButtonSet, BottomNavigationBar, DiscoveryViewModel or equivalent existing discovery state.
- Traces To: FR-001, FR-003, FR-004, FR-008, FR-009, FR-010, FR-011, FR-030, FR-031, FR-032, FR-040, FR-047, UI-001, UI-007, UI-008, UI-012, INPUT-001, INPUT-002

## Component: HomeSearchBar
- Responsibility: Provides the reusable neon-themed but readable text-entry surface used on Home and Library while preserving existing local query submission behavior.
- Inputs: User text input, focus state, submit action, clear action, keyboard visibility.
- Outputs: Sanitized query events routed to the existing UnifiedSearchService-backed flows, focus and empty-state presentation changes.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer, existing discovery and library search view models.
- Traces To: FR-009, FR-024, FR-031, FR-032, FR-033, FR-040, FR-047, DHP-003, UI-008, INPUT-002

## Component: CircularScanAction
- Responsibility: Provides the prominent circular scan launcher on the Home screen with refreshed emphasis, subtle motion, availability handling, and accessible labeling.
- Inputs: Tap gesture, scan availability state, reduced-motion state.
- Outputs: Route intent to existing scan capture flow or disabled fallback presentation if scan is unavailable.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer, RefreshNavigationCoordinator.
- Traces To: FR-003, FR-010, FR-032, FR-035, FR-038, FR-039, UI-001, INPUT-001

## Component: CTAButtonSet
- Responsibility: Standardizes primary and secondary actions across Home, Library, Evidence, Analysis, and scan review surfaces.
- Inputs: Action role, enabled state, loading state, pressed state, semantic label.
- Outputs: Reusable button rendering and interaction feedback.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer.
- Traces To: FR-012, FR-013, FR-032, FR-035, FR-038, FR-039

## Component: SharedCardComponentLibrary
- Responsibility: Provides reusable translucent card primitives and specialized variants for evidence summaries, saved items, stats, disclaimers, instruction panels, section group containers, empty states, and error states.
- Inputs: Structured display models from existing view models and services, placeholder descriptors for unsupported features.
- Outputs: Consistent card-based UI surfaces with card-specific layout rules.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer.
- Traces To: FR-006, FR-007, FR-014, FR-015, FR-017, FR-018, FR-019, FR-023, FR-024, FR-026, FR-027, FR-028, FR-030, FR-044, FR-045, FR-046, FR-048, UI-009, UI-010, UI-012, UI-013, UI-014

## Component: SectionHeaderComponent
- Responsibility: Supplies consistent section headings with title, optional metadata, and optional trailing action across refreshed screens.
- Inputs: Section title, supporting metadata, optional action descriptor.
- Outputs: Header rows with consistent spacing, alignment, and accessible reading order.
- Dependencies: RefreshThemeTokenCatalog, AccessibilityAdaptationLayer.
- Traces To: FR-015, FR-031, FR-033, FR-036

## Component: FilterChipAndSegmentedControlLibrary
- Responsibility: Renders reusable chips, pills, and segmented toggles for domain, depth, scope, and hierarchy filters while clearly distinguishing supported controls from placeholders.
- Inputs: Option sets, selected state, support capability flag, optional explanatory copy.
- Outputs: Interactive or read-only filter controls with selected and unselected states, accessible announcements, and placeholder badges where needed.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer.
- Traces To: FR-016, FR-020, FR-021, FR-022, FR-032, FR-035, FR-036, FR-042, FR-047, FR-050, DHP-004, UI-011, INPUT-005

## Component: BottomNavigationBar
- Responsibility: Restyles the existing tab model into a translucent, icon-forward, safe-area-aware navigation bar with clear active-state emphasis and optional labels.
- Inputs: Current tab selection, tab metadata, safe-area insets, accessibility settings.
- Outputs: Persistently rendered navigation control that routes among existing tabs only.
- Dependencies: RefreshNavigationCoordinator, RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer, existing RootTabView state.
- Traces To: FR-005, FR-006, FR-031, FR-032, FR-033, FR-034, FR-035, FR-036, UI-007, INPUT-003

## Component: DiscoveryResultsComposition
- Responsibility: Re-presents existing discovery results, featured records, and detail entry points within the refreshed card-and-section visual language.
- Inputs: Existing UnifiedSearchResponse, featured record lists, add-to-analysis action state.
- Outputs: Search result cards, empty-state content, and route intents to ingredient, supplement, or evidence detail surfaces.
- Dependencies: SharedCardComponentLibrary, SectionHeaderComponent, existing DiscoveryViewModel, RefreshNavigationCoordinator.
- Traces To: FR-001, FR-008, FR-009, FR-014, FR-017, FR-018, FR-019, FR-041, FR-042, FR-043, FR-045, FR-046, UI-002, UI-009

## Component: EvidenceScreen
- Responsibility: Presents evidence-linked detail under the title Evidence, with pair heading, stacked evidence cards, visible provenance, PMIDs when available, and scrollable drill-down patterns.
- Inputs: Interaction or ingredient-pair display model sourced from existing evidence and analysis outputs, navigation context, local evidence availability.
- Outputs: Evidence cards, provenance labels, boundary copy, and route intents to deeper supported detail surfaces.
- Dependencies: SharedCardComponentLibrary, SectionHeaderComponent, RefreshNavigationCoordinator, SourceProvenanceService-backed presentation data, ScientificEvidenceIntegrationService outputs when already available.
- Traces To: FR-017, FR-018, FR-019, FR-028, FR-029, FR-030, FR-031, FR-033, FR-044, FR-045, FR-046, UI-002, UI-009, UI-012, INPUT-004

## Component: IngredientDetailScreen
- Responsibility: Presents the focal ingredient experience with heading, co-occurrence evidence, terminology or hierarchy card, domain and depth toggles, and ranked co-studied ingredient bars.
- Inputs: Selected ingredient detail model, supported filter capabilities, co-occurrence metrics, terminology metadata.
- Outputs: Ingredient detail presentation, supported filter interactions, placeholder or read-only states for unsupported screenshot-driven controls.
- Dependencies: SharedCardComponentLibrary, FilterChipAndSegmentedControlLibrary, ComparativeBarRowComponent, RefreshNavigationCoordinator, evidence and terminology display models derived from existing repositories.
- Traces To: FR-020, FR-021, FR-022, FR-023, FR-031, FR-032, FR-035, FR-036, FR-042, FR-044, FR-047, FR-050, UI-003, UI-011, INPUT-005

## Component: ComparativeBarRowComponent
- Responsibility: Displays mobile-readable ranked bars or progress rows for co-studied ingredients and compact comparative summaries.
- Inputs: Label, rank, normalized quantitative value or categorical band, provenance note.
- Outputs: Accessible comparative row with text labels and non-color state cues.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer.
- Traces To: FR-023, FR-027, FR-035, FR-036, FR-044, FR-048, UI-010

## Component: LibraryRefreshScreen
- Responsibility: Restyles the existing Library tab with title, terminology-mapping call-to-action area, search field, saved-record cards, and preserved browse, inspect, select, and delete behaviors.
- Inputs: PersonalLibraryRepository-backed record list, local search query, analysis selection state.
- Outputs: Filtered saved-item cards, analysis-selection actions, detail routes, empty-state or error-state surfaces.
- Dependencies: HomeSearchBar, SharedCardComponentLibrary, SectionHeaderComponent, CTAButtonSet, existing PersonalLibraryRepository, existing AnalysisSessionManager, RefreshNavigationCoordinator.
- Traces To: FR-001, FR-008, FR-014, FR-024, FR-025, FR-030, FR-031, FR-032, FR-040, FR-041, FR-043, FR-045, FR-046, FR-047, UI-004, UI-013, UI-014, INPUT-002

## Component: TerminologyMappingCTA
- Responsibility: Exposes the terminology mapping area on Library and detail surfaces as a presentation hook into existing terminology-linked evidence behavior without implying unsupported editing or AI autonomy.
- Inputs: Existing terminology metadata availability, feature support flags, user tap gesture.
- Outputs: Navigation or informational presentation; disabled explanatory state if no current destination exists.
- Dependencies: CTAButtonSet, FilterChipAndSegmentedControlLibrary, RefreshNavigationCoordinator.
- Traces To: FR-021, FR-024, FR-042, FR-050, AI-SC-006, AI-SC-009, AI-SC-010

## Component: AnalysisRefreshScreen
- Responsibility: Restyles the existing Analysis tab into a results-oriented presentation with top actions, pair heading, advisory text, analysis summary card, stat tiles, evidence pathways, and visible provenance and boundary messaging.
- Inputs: AnalysisPresentation from existing InteractionAnalysisOrchestrator and EvidenceSummaryComposer, run state, selected-record state.
- Outputs: Analysis result surface, loading states, evidence drill-down actions, and preserved run-analysis interactions.
- Dependencies: SharedCardComponentLibrary, CTAButtonSet, ComparativeBarRowComponent, SectionHeaderComponent, RefreshNavigationCoordinator, existing AnalysisViewModel and AnalysisSessionManager.
- Traces To: FR-001, FR-008, FR-027, FR-028, FR-029, FR-030, FR-031, FR-032, FR-033, FR-035, FR-041, FR-042, FR-043, FR-044, FR-045, FR-046, FR-048, UI-005, UI-006, UI-010, UI-012, INPUT-006

## Component: StatCardComponent
- Responsibility: Provides the reusable compact metric and summary tile used in analysis and reaction-detail contexts.
- Inputs: Label, numeric or categorical value, optional caption, status band, optional tap affordance.
- Outputs: Consistent stat-card rendering with explicit text labels and non-color state markers.
- Dependencies: RefreshSurfaceStyleLibrary, AccessibilityAdaptationLayer.
- Traces To: FR-026, FR-027, FR-028, FR-035, FR-036, FR-048, UI-010

## Component: DisclaimerAndProvenanceSurface
- Responsibility: Ensures disclaimer, provenance, uncertainty, and non-medical-boundary content is always visible in refreshed layouts and visually integrated rather than hidden.
- Inputs: Existing disclaimer copy, provenance footer text, uncertainty notes, policy notes.
- Outputs: Prominent but nonblocking advisory surfaces on Home, Evidence, Library detail, and Analysis screens.
- Dependencies: SharedCardComponentLibrary, AccessibilityAdaptationLayer, current analysis and evidence presentation models.
- Traces To: FR-011, FR-028, FR-030, FR-036, FR-044, DHP-008, AI-SC-002, AI-SC-007, AI-SC-008, AI-SC-011, UI-012

## Component: ScanFlowRefreshWrapper
- Responsibility: Applies the new theme and shared state treatments to the existing scan capture and scan review flow without changing OCR or save-to-library behavior.
- Inputs: Existing ScanProcessingOrchestrator state, ScanReviewDraft, save actions, retry actions.
- Outputs: Refreshed scan capture, processing, review, success, empty, and error presentation states.
- Dependencies: ScanFlowView, SharedCardComponentLibrary, CTAButtonSet, RefreshSurfaceStyleLibrary, existing ScanReviewViewModel.
- Traces To: FR-001, FR-007, FR-010, FR-031, FR-032, FR-038, FR-039, FR-041, FR-042, UI-013, UI-014

## Component: UIStatePresentationMapper
- Responsibility: Maps existing repository and view-model outputs into presentation-specific view data without mutating source-of-truth business logic.
- Inputs: UnifiedSearchResponse, SupplementRecord, ScanReviewDraft, AnalysisPresentation, evidence summaries, local error states.
- Outputs: Screen-specific card models, section models, placeholder descriptors, and state metadata for loading, empty, success, and error cases.
- Dependencies: Existing discovery, library, scan, and analysis view models; SharedCardComponentLibrary.
- Traces To: FR-007, FR-041, FR-042, FR-045, FR-046, DHP-004, DHP-007

## Component: PlaceholderCapabilityPolicy
- Responsibility: Governs how unsupported screenshot elements are labeled, disabled, or rendered read-only so the refresh never misrepresents unavailable behavior as functional.
- Inputs: Capability flags from implementation phase, route availability checks, product copy assumptions.
- Outputs: Placeholder badges, explanatory microcopy, disabled control states, or read-only sections.
- Dependencies: UIStatePresentationMapper, FilterChipAndSegmentedControlLibrary, TerminologyMappingCTA, RefreshNavigationCoordinator.
- Traces To: FR-021, FR-022, FR-042, FR-049, FR-050, AI-SC-006, AI-SC-009, AI-SC-010, DHP-004, API-008, INPUT-005

## Component: ExistingAppServicesBoundary
- Responsibility: Represents the unchanged repositories, orchestrators, and local-first services already present in AppEnvironment and consumed by the refreshed UI.
- Inputs: User actions from refreshed screens.
- Outputs: Existing search results, saved records, scan drafts, evidence summaries, analysis presentations, provenance text, and policy-reviewed outputs.
- Dependencies: AppEnvironment services including UnifiedSearchService, PersonalLibraryRepository, ScanProcessingOrchestrator, InteractionAnalysisOrchestrator, EvidenceSummaryComposer, LocalReferenceDataStore, LocalUserDataStore, evidence services.
- Traces To: FR-001, FR-004, FR-008, FR-009, FR-010, FR-025, FR-029, FR-041, FR-042, FR-043, API-001, API-002, API-003, API-004, API-005, API-006

## Design Decisions Log
- DD-001: Keep the existing three-tab information architecture and treat screenshot-inspired evidence and ingredient views as routed detail surfaces, not new root tabs. Rationale: this satisfies the required refresh while preserving the current app shell and minimizing navigation churn. Traces To: FR-004, FR-005, FR-049, API-001.
- DD-002: Introduce a dedicated token catalog and style library so the dark sci-fi theme is implemented once and reused everywhere instead of screen-local styling. Rationale: the requirements demand consistent visual language, reusable control states, and safe accessibility adaptation. Traces To: FR-002, FR-012, FR-013, FR-014, FR-015, FR-034, FR-037.
- DD-003: Preserve all existing business-logic services behind a UI state mapper rather than altering repository or orchestration contracts. Rationale: the refresh must change presentation, not outcomes or offline behavior. Traces To: FR-001, FR-041, FR-042, FR-043, DHP-001, DHP-002, DHP-007.
- DD-004: Explicitly model unsupported screenshot controls as placeholder-capability governed surfaces. Rationale: hierarchy and toggle behavior is partly unspecified, and the UI must not imply unsupported functionality. Traces To: FR-021, FR-022, FR-042, FR-050, AI-SC-006, AI-SC-009.
- DD-005: Centralize disclaimer and provenance rendering into a reusable advisory surface placed on all relevant screens. Rationale: safety boundary messaging must remain visible, integrated, and subordinate to evidence rather than hidden behind summaries. Traces To: FR-028, FR-030, AI-SC-007, AI-SC-008, AI-SC-011, DHP-008.
- DD-006: Apply motion only through theme-level transitions that are easy to disable via reduced-motion settings. Rationale: the refresh should feel modern without undermining usability or accessibility. Traces To: FR-038, FR-039, DHP-005, API-007.

# data_flow_spec

## Flow: Theme Token Initialization
- Source: App launch and scene activation within the existing SwiftUI app shell.
- Destination: RefreshThemeTokenCatalog and RefreshSurfaceStyleLibrary.
- Data: Design tokens for dark backgrounds, neon accents, translucency, typography scale, spacing, corner radii, shadows, glow intensity, and motion constants.
- Trigger: App startup, appearance environment change, or accessibility environment change.
- Traces To: FR-002, FR-005, FR-006, FR-034, FR-037, FR-038, FR-039, DHP-005, DHP-006.

## Flow: Accessibility Environment Adaptation
- Source: iOS accessibility environment values.
- Destination: AccessibilityAdaptationLayer.
- Data: Dynamic Type category, VoiceOver state, reduced-motion preference, contrast preference, safe-area metrics, and keyboard state.
- Trigger: System accessibility change or screen composition.
- Traces To: FR-031, FR-032, FR-033, FR-034, FR-035, FR-036, FR-039, FR-040, DHP-005, API-007, INPUT-008.

## Flow: Home Screen Composition
- Source: Existing discovery state, analysis selection state, and static policy copy.
- Destination: HomeRefreshScreen via UIStatePresentationMapper.
- Data: Featured records, analysis selection count, disclaimer text, scan availability, search field state, and instruction-card copy.
- Trigger: Home tab selection or Home view appearance.
- Traces To: FR-003, FR-006, FR-011, FR-030, FR-041, UI-001, UI-012.

## Flow: Home Search Submission
- Source: HomeSearchBar.
- Destination: ExistingAppServicesBoundary through current discovery view model and UnifiedSearchService.
- Data: Free-text query string and focus or submit state only.
- Trigger: User presses search, submits from keyboard, or clears and resubmits.
- Traces To: FR-009, FR-040, FR-041, FR-043, DHP-003, API-003, INPUT-002.

## Flow: Home Search Results Presentation
- Source: ExistingAppServicesBoundary.
- Destination: DiscoveryResultsComposition.
- Data: Existing UnifiedSearchResponse grouped into personal-library and reference-database results.
- Trigger: Search completion or featured-content fallback when no query is active.
- Traces To: FR-009, FR-017, FR-018, FR-019, FR-041, FR-042, DHP-003, UI-002, UI-009.

## Flow: Home Scan Launch
- Source: CircularScanAction.
- Destination: RefreshNavigationCoordinator then existing ScanFlowView.
- Data: Route intent and availability state; no new scan payload data is introduced by the refresh.
- Trigger: User taps the circular scan action.
- Traces To: FR-004, FR-010, FR-032, FR-041, API-002, INPUT-001.

## Flow: Scan Review Refresh
- Source: Existing ScanProcessingOrchestrator and ScanReviewDraft.
- Destination: ScanFlowRefreshWrapper.
- Data: OCR extraction state, candidate matches, save actions, processing state, and existing recovery affordances.
- Trigger: Scan flow enters processing, review, success, or error state.
- Traces To: FR-007, FR-010, FR-041, FR-042, DHP-001, UI-013, UI-014.

## Flow: Library Search and Saved Records Presentation
- Source: PersonalLibraryRepository-backed current Library state.
- Destination: LibraryRefreshScreen through UIStatePresentationMapper.
- Data: Saved SupplementRecord list, local query string, delete capability, select-for-analysis capability, and terminology CTA capability flag.
- Trigger: Library tab selection, query update, record deletion, or repository change.
- Traces To: FR-024, FR-025, FR-041, FR-043, DHP-001, DHP-003, UI-004, INPUT-002.

## Flow: Analysis Run Interaction
- Source: CTAButtonSet on AnalysisRefreshScreen.
- Destination: ExistingAppServicesBoundary through existing AnalysisViewModel and InteractionAnalysisOrchestrator.
- Data: Existing AnalysisRequest built from selected records; UI adds only loading and duplicate-submission guards.
- Trigger: User taps the primary analyze action.
- Traces To: FR-008, FR-027, FR-029, FR-041, DHP-001, DHP-007, API-006, INPUT-006.

## Flow: Analysis Result Presentation
- Source: ExistingAppServicesBoundary.
- Destination: AnalysisRefreshScreen via UIStatePresentationMapper.
- Data: Existing AnalysisPresentation including title, disclaimer, findings, uncertainty notes, provenance footer, dataset manifest summary, and policy notes.
- Trigger: Analysis completion or view re-entry with current result state.
- Traces To: FR-027, FR-028, FR-029, FR-030, FR-041, FR-042, DHP-007, DHP-008, UI-006, UI-010, UI-012.

## Flow: Evidence Drill-Down
- Source: AnalysisRefreshScreen or DiscoveryResultsComposition.
- Destination: EvidenceScreen through RefreshNavigationCoordinator.
- Data: Existing evidence-linked finding summary, interaction pair labels, provenance metadata, PMIDs when available, and route metadata for deeper detail if supported.
- Trigger: User taps an evidence card or supporting-evidence action.
- Traces To: FR-017, FR-018, FR-019, FR-029, FR-041, FR-042, DHP-002, API-005, INPUT-004.

## Flow: Ingredient Detail Composition
- Source: DiscoveryResultsComposition or EvidenceScreen.
- Destination: IngredientDetailScreen.
- Data: Focal ingredient label, co-occurrence metrics, terminology metadata, domain and depth option descriptors, and support flags for interactive filters.
- Trigger: User opens a supported ingredient detail route.
- Traces To: FR-020, FR-021, FR-022, FR-023, FR-042, FR-050, DHP-002, DHP-004, UI-003, INPUT-005.

## Flow: Placeholder Capability Resolution
- Source: Implementation-phase capability checks and route availability inspection.
- Destination: PlaceholderCapabilityPolicy.
- Data: Boolean support flags, missing-destination reasons, approved placeholder copy, and control-type metadata.
- Trigger: Screen composition for hierarchy filters, depth toggles, terminology mapping CTA, or screenshot-inspired controls with incomplete backing behavior.
- Traces To: FR-021, FR-022, FR-042, FR-049, FR-050, AI-SC-006, AI-SC-009, AI-SC-010, DHP-004, API-008, INPUT-005.

## Flow: Empty-State Presentation
- Source: UIStatePresentationMapper.
- Destination: SharedCardComponentLibrary empty-state surfaces.
- Data: State-specific title, explanatory text, optional recovery action, and destination-specific iconography.
- Trigger: No records in Library, no evidence on Evidence screen, no results in analysis or search results where current data is empty.
- Traces To: FR-007, FR-045, FR-047, UI-013.

## Flow: Error-State Presentation
- Source: Existing view-model error state and supported retry or dismiss affordances.
- Destination: SharedCardComponentLibrary error-state surfaces.
- Data: Local error description, retry availability flag, dismiss or back action, and boundary-safe explanatory copy.
- Trigger: OCR failure, search failure, evidence composition failure, or other existing recoverable UI error state.
- Traces To: FR-007, FR-046, FR-047, UI-014.

## Flow: Disclaimer and Provenance Rendering
- Source: Existing disclaimer copy, provenance labels, uncertainty notes, and policy-reviewed analysis text.
- Destination: DisclaimerAndProvenanceSurface.
- Data: Non-medical boundary text, provenance footer text, publication identifiers, uncertainty language, and product-approved advisory copy.
- Trigger: Composition of Home, Evidence, ingredient detail, and Analysis screens.
- Traces To: FR-011, FR-028, FR-030, DHP-008, AI-SC-002, AI-SC-007, AI-SC-008, AI-SC-011, UI-012.

# constraint_map

## AI Scope Constraint Map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
| --- | --- | --- | --- |
| AI-SC-001 | Use AI only to assist existing evidence analysis, OCR extraction, terminology mapping, or summary composition behaviors already present in the product scope. | ExistingAppServicesBoundary, UIStatePresentationMapper | The refresh consumes only outputs already produced by current services in AppEnvironment; no new AI workflow is introduced in the UI layer. |
| AI-SC-002 | Use AI-generated content only as presentation-layer input when it remains bounded by existing evidence, provenance, and non-prescriptive policy constraints. | DisclaimerAndProvenanceSurface, AnalysisRefreshScreen, EvidenceScreen | Any generated summary text is rendered only alongside visible evidence citations, provenance labels, and boundary copy supplied by existing services. |
| AI-SC-003 | Use AI to help rank, summarize, or structure information for display if the resulting UI remains traceable to underlying local evidence records. | UIStatePresentationMapper, SharedCardComponentLibrary | Card models must carry identifiers or provenance metadata from source evidence so displayed summaries stay traceable to local records. |
| AI-SC-004 | Do not introduce new autonomous decision-making behavior, medical advice, dosing guidance, diagnosis, or treatment recommendation as part of the UI refresh. | PlaceholderCapabilityPolicy, AnalysisRefreshScreen, DisclaimerAndProvenanceSurface | The refreshed UI exposes informational findings and current disclaimers only; no new recommendation affordance, dosage workflow, or advisory CTA is added. |
| AI-SC-005 | Do not use visual emphasis, warning color, metric labels, or generated interpretation text to imply a clinical recommendation that the current app is not allowed to make. | RefreshThemeTokenCatalog, StatCardComponent, ComparativeBarRowComponent | Emphasis uses neutral informational semantics, text labels, and non-prescriptive captions rather than danger semantics that would imply treatment guidance. |
| AI-SC-006 | Do not represent speculative screenshot-inspired features as fully functional AI capabilities unless they are supported by the existing repository behavior. | PlaceholderCapabilityPolicy, FilterChipAndSegmentedControlLibrary, TerminologyMappingCTA | Unsupported screenshot controls render as disabled, read-only, or explicitly labeled placeholders; they never appear as active AI features without backing routes or data. |
| AI-SC-007 | Do not hide provenance, uncertainty, or disclaimer information behind AI-generated summaries or condensed cards. | DisclaimerAndProvenanceSurface, SharedCardComponentLibrary | Disclaimer and provenance surfaces remain visible in the default layout and are not collapsed behind expandable summaries by default. |
| AI-SC-008 | Any AI-produced summary shown in the refreshed interface must remain subordinate to evidence citations, provenance labels, and visible boundary messaging. | EvidenceScreen, AnalysisRefreshScreen, DisclaimerAndProvenanceSurface | Evidence metadata and advisory copy are placed adjacent to or above summaries; summary cards cannot omit citation or boundary areas. |
| AI-SC-009 | Any new interaction pattern that appears to offer recommendation or interpretation beyond current functionality requires explicit human approval before implementation. | PlaceholderCapabilityPolicy, RefreshNavigationCoordinator | Any screenshot-inspired interaction lacking current backing behavior is held to placeholder mode pending implementation-phase approval and route validation. |
| AI-SC-010 | If screenshot aesthetics suggest advanced personalization, predictive prioritization, or adaptive coaching, those behaviors must be treated as out of scope unless separately specified and approved. | PlaceholderCapabilityPolicy, RefreshThemeTokenCatalog | The architecture allows only visual theming and static presentation polish; no personalization engine, predictive ordering, or adaptive coaching behavior is modeled. |
| AI-SC-011 | AI-related interface copy must clearly frame outputs as informational, evidence-linked, and non-prescriptive. | DisclaimerAndProvenanceSurface, HomeRefreshScreen, AnalysisRefreshScreen | Instructional and advisory copy explicitly describes the app as evidence-navigation and information support, not clinical guidance. |

## Data Handling and UI Boundary Map

| Constraint ID | Constraint Text | Enforced By | Implementation Note |
| --- | --- | --- | --- |
| DHP-001 | Preserve current local storage policy for user supplement records, saved library entries, and analysis session selections. | ExistingAppServicesBoundary, LibraryRefreshScreen, AnalysisRefreshScreen | The refresh reads and routes existing local records through current repositories and session manager without new storage or export paths. |
| DHP-002 | Preserve current local retrieval and caching policy for evidence records, provenance metadata, and publication identifiers. | EvidenceScreen, DiscoveryResultsComposition, ExistingAppServicesBoundary | Evidence cards consume current local evidence outputs only and render publication metadata when provided by existing services. |
| DHP-003 | Process Home and Library search input text using the existing local discovery behavior and retain only as required by current app state. | HomeSearchBar, LibraryRefreshScreen, ExistingAppServicesBoundary | Search text remains transient view-model input and is forwarded only to current local search flows; no search history feature is introduced. |
| DHP-004 | Store screenshot-inspired filter chips, toggles, and presentation preferences transiently unless current behavior already persists them. | FilterChipAndSegmentedControlLibrary, UIStatePresentationMapper, PlaceholderCapabilityPolicy | Filter and toggle choices live in view state by default; persistence is disallowed unless the existing app already persists that state. |
| DHP-005 | Consume accessibility preferences through system APIs only and use them solely for presentation adaptation. | AccessibilityAdaptationLayer | Dynamic Type, reduced motion, and contrast are read from SwiftUI environment values only and are not copied into custom persistence. |
| DHP-006 | Store visual theme assets, icons, gradients, and card styling tokens as bundled presentation resources or code-defined tokens only. | RefreshThemeTokenCatalog | Theme assets are presentation-only resources and are isolated from evidence, search, and analysis data models. |
| DHP-007 | Preserve the current source-of-truth and derivation path for analysis summaries and stat-card values shown in refreshed layouts. | AnalysisRefreshScreen, StatCardComponent, UIStatePresentationMapper | Stat cards and summary cards render existing analysis outputs only; the UI layer never recalculates evidence metrics. |
| DHP-008 | Store and render provenance, disclaimer, and interpretation text in a way that prevents accidental omission from refreshed screens. | DisclaimerAndProvenanceSurface, SharedCardComponentLibrary | Advisory and provenance content is modeled as required screen content, not optional accessory text, on all relevant refreshed surfaces. |
| DHP-009 | Treat telemetry, behavioral analytics, or screenshot-matching instrumentation as out of scope unless separately specified. | RefreshNavigationCoordinator, ExistingAppServicesBoundary | The architecture adds no analytics pipeline, instrumentation sink, or screenshot-matching telemetry collection. |

## Implementation Assumptions and Degradation Rules
- Assumption A-001: Home continues to map to the existing DiscoveryView domain because the current repo already labels that tab as Home. Enforcement: HomeRefreshScreen wraps existing discovery and scan-entry behavior rather than inventing a separate dashboard data source. Traces To: FR-003, FR-004, FR-009, API-001, API-003.
- Assumption A-002: Evidence and ingredient detail screens are composed from existing evidence and record models plus presentation mapping; any missing metric or taxonomy detail should render as omitted sections rather than fabricated values. Enforcement: UIStatePresentationMapper only emits sections backed by current data. Traces To: FR-017, FR-020, FR-042, FR-050.
- Assumption A-003: MeSH hierarchy selection depth and domain or depth toggle behavior are partially unspecified in the current repo. Enforcement: FilterChipAndSegmentedControlLibrary must support three modes per control: interactive, read-only selected, and disabled placeholder with explanatory text. Traces To: FR-021, FR-022, FR-050.
- Assumption A-004: Terminology mapping CTA may route to a future or implementation-phase detail surface. Enforcement: if no existing destination is validated, TerminologyMappingCTA renders as informational or disabled with explicit copy stating that the view is coming from current evidence context only. Traces To: FR-024, FR-042, AI-SC-006, AI-SC-009.
- Assumption A-005: Reaction-detail and analysis-detail presentations can share stat-card and explanatory section components even if they originate from different existing view models. Enforcement: SharedCardComponentLibrary and StatCardComponent accept generic display models, not feature-specific business objects. Traces To: FR-026, FR-027, FR-048.

## Design Decisions Log
- DD-007: Use a presentation mapper layer rather than binding complex styling directly inside current views. Rationale: this keeps the refresh implementation-oriented and testable while leaving existing repositories and orchestration untouched. Traces To: FR-041, FR-042, DHP-007.
- DD-008: Make empty and error states first-class card surfaces that reuse the same visual system as success states. Rationale: the requirements explicitly reject fallback system styling for alternate states. Traces To: FR-007, FR-045, FR-046, UI-013, UI-014.
- DD-009: Place bottom navigation styling behind a dedicated component but keep tab switching bound to existing destinations only. Rationale: the visual redesign is large, but the underlying information architecture must remain stable. Traces To: FR-005, FR-049, INPUT-003.
- DD-010: Use a dedicated capability-policy component for screenshot-inspired features. Rationale: several requirements explicitly acknowledge unknown implementation support, so graceful degradation must be architectural, not ad hoc. Traces To: FR-021, FR-022, FR-049, FR-050, AI-SC-006.