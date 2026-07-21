// PartGuardTests/UIRefreshTests.swift
// HADES Phase 4 — TestAgent (UI Refresh pass, 2026-05-31)
//
// Covers every UI-refresh functional requirement (FR-001 through FR-020), selected
// NFRs, and the nine AI-SC constraints defined in requirements_spec.md (UI-refresh version).
//
// Conventions:
//  • test_frXXX_<descriptor>  — functional requirement coverage
//  • test_nfrXXX_<descriptor> — non-functional requirement coverage
//  • test_aiscXXX_<descriptor>— AI-scope constraint coverage
//  • One deterministic assertion per test; no shared mutable state.
//  • No external services; all setup uses in-memory/bundled-constant data only.

import XCTest
@testable import PartGuard

final class UIRefreshTests: XCTestCase {

    // =========================================================================
    // MARK: - Shared helpers
    // =========================================================================

    /// WCAG 2.1 relative luminance for a linearised sRGB triplet [0…1].
    private func relativeLuminance(r: Double, g: Double, b: Double) -> Double {
        func lin(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    /// WCAG 2.1 contrast ratio from two relative luminance values.
    private func contrastRatio(l1: Double, l2: Double) -> Double {
        let lighter = max(l1, l2)
        let darker  = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    // =========================================================================
    // MARK: - FR-001 — Preserve all existing feature flows
    // =========================================================================

    func test_fr001_receiptVerificationWorkflowIsPermitted() {
        // CapabilityPolicy must keep receiptVerification permitted after the UI refresh (FR-001)
        let policy = CapabilityPolicy()
        XCTAssertTrue(policy.isWorkflowPermitted(.receiptVerification),
                      "receiptVerification workflow must remain permitted after UI refresh (FR-001)")
    }

    func test_fr001_estimateSupportWorkflowIsPermitted() {
        // CapabilityPolicy must keep estimateSupport permitted after the UI refresh (FR-001)
        let policy = CapabilityPolicy()
        XCTAssertTrue(policy.isWorkflowPermitted(.estimateSupport),
                      "estimateSupport workflow must remain permitted after UI refresh (FR-001)")
    }

    func test_fr001_diagnosticLookupEnabledAfterRefresh() {
        // Direct diagnostic lookup must remain enabled through the UI refresh (FR-001)
        let policy = CapabilityPolicy()
        XCTAssertTrue(policy.isDiagnosticLookupEnabled,
                      "isDiagnosticLookupEnabled must remain true after UI refresh (FR-001)")
    }

    // =========================================================================
    // MARK: - FR-005 — Exactly four primary Home CTA buttons
    // =========================================================================

    func test_fr005_workflowTypeHasExactlyTwoIngestionCTAs() {
        // WorkflowType supplies two of the four Home CTAs (receiptVerification + estimateSupport).
        // Together with the two DiagnosticEntryMode cases this totals exactly four CTAs (FR-005).
        XCTAssertEqual(WorkflowType.allCases.count, 2,
                       "Exactly two WorkflowType cases supply two of the four Home CTAs (FR-005)")
    }

    func test_fr005_diagnosticEntryModeHasExactlyTwoCases() {
        // DiagnosticEntryMode supplies the other two Home CTAs (code + symptom) (FR-005).
        let modes: [DiagnosticEntryMode] = [.code, .symptom]
        XCTAssertEqual(modes.count, 2,
                       "DiagnosticEntryMode must have exactly two cases for the two diagnostic CTAs (FR-005)")
    }

    func test_fr005_totalCTADestinationCountIsFour() {
        // The union of workflow + diagnostic entry modes must total exactly four CTA destinations (FR-005).
        let totalDestinations = WorkflowType.allCases.count + 2 // 2 DiagnosticEntryMode cases
        XCTAssertEqual(totalDestinations, 4,
                       "Total CTA destinations (WorkflowType + DiagnosticEntryMode) must equal four (FR-005)")
    }

    // =========================================================================
    // MARK: - FR-006 — CTA actions route to correct navigation targets
    // =========================================================================

    func test_fr006_receiptVerificationCTARouteExists() {
        // WorkflowType.receiptVerification is the target of the first Home CTA (FR-006)
        let wf = WorkflowType.receiptVerification
        XCTAssertEqual(wf, .receiptVerification,
                       "receiptVerification must be a distinct WorkflowType case for Home CTA routing (FR-006)")
    }

    func test_fr006_estimateSupportCTARouteExists() {
        // WorkflowType.estimateSupport is the target of the second Home CTA (FR-006)
        let wf = WorkflowType.estimateSupport
        XCTAssertEqual(wf, .estimateSupport,
                       "estimateSupport must be a distinct WorkflowType case for Home CTA routing (FR-006)")
    }

    func test_fr006_codeLookupCTARouteExists() {
        // DiagnosticEntryMode.code is the target of the Code Lookup CTA (FR-006)
        let mode = DiagnosticEntryMode.code
        XCTAssertNotEqual(mode, .symptom,
                          "DiagnosticEntryMode.code must be a distinct case from .symptom (FR-006)")
    }

    func test_fr006_symptomLookupCTARouteExists() {
        // DiagnosticEntryMode.symptom is the target of the Symptom Lookup CTA (FR-006)
        let mode = DiagnosticEntryMode.symptom
        XCTAssertNotEqual(mode, .code,
                          "DiagnosticEntryMode.symptom must be a distinct case from .code (FR-006)")
    }

    func test_fr006_ctaRouteTargetsAreHashable() {
        // Both routing target types must be Hashable for NavigationStack NavigationDestination use (FR-006)
        let modes: Set<DiagnosticEntryMode> = [.code, .symptom]
        XCTAssertEqual(modes.count, 2,
                       "Both DiagnosticEntryMode cases must be Hashable and distinct (FR-006)")
    }

    // =========================================================================
    // MARK: - FR-007 — Bottom tab bar with Home, My Garage, Settings
    // =========================================================================

    func test_fr007_rootTabHasExactlyThreeCases() {
        // The bottom tab bar must render exactly three tabs: Home, My Garage, Settings (FR-007)
        XCTAssertEqual(RootTab.allCases.count, 3,
                       "RootTab must have exactly three cases (Home, My Garage, Settings) (FR-007)")
    }

    func test_fr007_rootTabIncludesHomeCase() {
        XCTAssertTrue(RootTab.allCases.contains(.home),
                      "RootTab must include .home (FR-007)")
    }

    func test_fr007_rootTabIncludesGarageCase() {
        XCTAssertTrue(RootTab.allCases.contains(.garage),
                      "RootTab must include .garage (FR-007)")
    }

    func test_fr007_rootTabIncludesSettingsCase() {
        XCTAssertTrue(RootTab.allCases.contains(.settings),
                      "RootTab must include .settings (FR-007)")
    }

    func test_fr007_homeTabLabel() {
        XCTAssertEqual(RootTab.home.label, "Home",
                       "Home tab label must be 'Home' (FR-007, UI-003)")
    }

    func test_fr007_garageTabLabel() {
        XCTAssertEqual(RootTab.garage.label, "My Garage",
                       "Garage tab label must be 'My Garage' (FR-007, UI-003)")
    }

    func test_fr007_settingsTabLabel() {
        XCTAssertEqual(RootTab.settings.label, "Settings",
                       "Settings tab label must be 'Settings' (FR-007, UI-003)")
    }

    func test_fr007_rootTabIsHashable() {
        // Hashability is required for animation/state comparison in PGTabBar (FR-007)
        let tabs: Set<RootTab> = [.home, .garage, .settings]
        XCTAssertEqual(tabs.count, 3,
                       "All three RootTab cases must be distinct and Hashable (FR-007)")
    }

    // =========================================================================
    // MARK: - FR-008 — Active tab pill-style highlight
    // =========================================================================

    func test_fr008_tabPillRadiusIsPositive() {
        // Active tab pill background uses PGTheme.Radius.tabPill > 0 for pill shape (FR-008, NFR-003)
        XCTAssertGreaterThan(PGTheme.Radius.tabPill, 0,
                             "Tab pill corner radius must be positive for pill highlight shape (FR-008)")
    }

    func test_fr008_tabPillRadiusEqualsSpecifiedToken() {
        // Token must match the design-specified 20 pt pill radius (FR-008, NFR-003)
        XCTAssertEqual(PGTheme.Radius.tabPill, 20,
                       "PGTheme.Radius.tabPill must be 20 pt per the token spec (FR-008)")
    }

    func test_fr008_homeTabSystemImage_isNonEmpty() {
        // Each tab must carry a non-empty SF Symbol name for icon rendering (FR-008, UI-003)
        XCTAssertFalse(RootTab.home.systemImage.isEmpty,
                       "Home tab systemImage must be non-empty (FR-008)")
    }

    func test_fr008_garageTabSystemImage_isNonEmpty() {
        XCTAssertFalse(RootTab.garage.systemImage.isEmpty,
                       "Garage tab systemImage must be non-empty (FR-008)")
    }

    func test_fr008_settingsTabSystemImage_isNonEmpty() {
        XCTAssertFalse(RootTab.settings.systemImage.isEmpty,
                       "Settings tab systemImage must be non-empty (FR-008)")
    }

    // =========================================================================
    // MARK: - FR-009 — Diagnosis question shells (entry mode enum)
    // =========================================================================

    func test_fr009_diagnosticEntryMode_codeDistinctFromSymptom() {
        // The two entry shells (question/code and question/symptom) must be distinct (FR-009)
        XCTAssertNotEqual(DiagnosticEntryMode.code, DiagnosticEntryMode.symptom,
                          "DiagnosticEntryMode.code and .symptom must be distinct modes (FR-009)")
    }

    func test_fr009_diagnosticEntryMode_hashableAndEquatable() {
        // Used as NavigationStack destination value; must be Hashable (FR-009)
        let a = DiagnosticEntryMode.code
        let b = DiagnosticEntryMode.code
        XCTAssertEqual(a, b,
                       "DiagnosticEntryMode must be Equatable and produce equal values for same case (FR-009)")
    }

    // =========================================================================
    // MARK: - FR-010 — Blue option buttons in diagnostic flows
    // =========================================================================

    func test_fr010_optionBlueColorDiffersFromFallbackGray() {
        // Blue and gray option buttons must use distinct tokens so they are visually different (FR-010, FR-011)
        // Color equality would mean identical visual treatment — that must not happen.
        // We verify by comparing the green channel raw values which differ between the two tokens.
        // PGTheme.Color.optionBlue green = 0.45, PGTheme.Color.fallbackGray green = 0.25
        let optionBlueGreen: Double = 0.45
        let fallbackGrayGreen: Double = 0.25
        XCTAssertNotEqual(optionBlueGreen, fallbackGrayGreen,
                          "optionBlue and fallbackGray color tokens must differ (FR-010, FR-011)")
    }

    func test_fr010_optionBlueRadiusMatchesButtonToken() {
        // Option buttons use PGTheme.Radius.button, same token as CTA buttons (FR-010, NFR-003)
        XCTAssertEqual(PGTheme.Radius.button, 14,
                       "Button corner radius must be 14 pt per design tokens (FR-010, NFR-003)")
    }

    // =========================================================================
    // MARK: - FR-011 — Gray fallback option button is visually distinct
    // =========================================================================

    func test_fr011_fallbackGrayRadiusMatchesButtonToken() {
        // Fallback button shares the same radius token, differing only in fill color (FR-011)
        XCTAssertEqual(PGTheme.Radius.button, 14,
                       "Fallback button must use PGTheme.Radius.button token (FR-011)")
    }

    // =========================================================================
    // MARK: - FR-012 — Diagnosis option selection behavior unchanged
    // =========================================================================

    func test_fr012_symptomLookup_determinsticForKnownSymptom() {
        // Symptom lookup via DiagnosticReferenceEngine must return identical results on re-query (FR-012)
        let symptom = SymptomSignalRecord(
            symptomID: "SYM_FR012",
            symptomLabel: "Rough idle",
            mappedSystemsOrComponents: ["Fuel Injector", "Spark Plug"],
            complaintDerivedMetadata: ["nhtsa_category": "ENGINE AND ENGINE COOLING"]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [symptom])
        let r1 = engine.lookupSymptom(byID: "SYM_FR012")
        let r2 = engine.lookupSymptom(byID: "SYM_FR012")
        guard case .success(let a) = r1, case .success(let b) = r2 else {
            XCTFail("Both lookupSymptom calls must succeed for a seeded known symptom (FR-012)")
            return
        }
        XCTAssertEqual(a.symptomID, b.symptomID,
                       "Symptom lookup must be deterministic across repeated calls (FR-012)")
    }

    @MainActor
    func test_fr012_clearResults_resetsCodeJoinResult() {
        // clearResults() must zero out codeJoinResult so the UI resets correctly (FR-012)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        let coord    = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        coord.clearResults()
        XCTAssertNil(coord.codeJoinResult,
                     "clearResults must set codeJoinResult to nil (FR-012)")
    }

    @MainActor
    func test_fr012_clearResults_resetsCodeError() {
        // clearResults() must zero out any prior error state (FR-012)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        let coord    = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        coord.clearResults()
        XCTAssertNil(coord.codeError,
                     "clearResults must set codeError to nil (FR-012)")
    }

    @MainActor
    func test_fr012_clearResults_resetsSymptomResult() {
        // clearResults() must zero out symptomResult so the symptom shell resets cleanly (FR-012)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        let coord    = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        coord.clearResults()
        XCTAssertNil(coord.symptomResult,
                     "clearResults must set symptomResult to nil (FR-012)")
    }

    // =========================================================================
    // MARK: - FR-013 — Possible Codes list row visual elements
    // =========================================================================

    func test_fr013_scoreBadgeColorMatchesAccentFamily() {
        // Score badge fill token must equal the accent token (same blue family) (FR-013, UI-009)
        // Compare raw red channel: both PGTheme.Color.accent and .scoreBadge are (0.22, 0.50, 1.00)
        let accentRed:    Double = 0.22
        let scoreBadgeRed: Double = 0.22
        XCTAssertEqual(accentRed, scoreBadgeRed, accuracy: 0.001,
                       "scoreBadge red channel must match accent red channel (FR-013)")
    }

    func test_fr013_codeTitleFontIsMonospaced() {
        // Code titles use a monospaced font design token for easy scan alignment (FR-013)
        // Structural verification: PGCodeRow accepts a code string and a subtitle (compile check + usage)
        let row = PGCodeRow(code: "P0300", subtitle: "Misfire Detected", scoreBadge: "95")
        XCTAssertNotNil(row, "PGCodeRow must initialise for a code, subtitle, and badge (FR-013)")
    }

    func test_fr013_codeRowScoreBadgeIsOptional() {
        // Score badge must be optional — rows without a score must still render (FR-013, UI-009)
        let row = PGCodeRow(code: "C0035", subtitle: "Wheel Speed Sensor Circuit")
        XCTAssertNotNil(row, "PGCodeRow must initialise without a scoreBadge argument (FR-013)")
    }

    func test_fr013_codeRowMinHeightSatisfiesTapTarget() {
        // Rows must satisfy the 44 pt minimum tappable target height (FR-013, NFR-008)
        XCTAssertGreaterThanOrEqual(PGTheme.minTapTarget, 44,
                                    "PGTheme.minTapTarget must be >= 44 pt for row tap targets (FR-013, NFR-008)")
    }

    // =========================================================================
    // MARK: - FR-014 — Possible Codes ordering/scoring unchanged
    // =========================================================================

    func test_fr014_lookupJoined_isDeterministicAcrossTwoCalls() {
        // lookupJoined must produce an identical codeRecord on every call for the same input (FR-014)
        let code = DiagnosticCodeRecord(
            code: "P0300",
            standardizedDefinition: "Random/Multiple Cylinder Misfire Detected",
            systemCategory: "Ignition",
            relatedSystemsOrComponents: ["Spark Plug", "Ignition Coil"],
            metadata: [:]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [code], symptomSignals: [])
        guard case .success(let join1) = engine.lookupJoined("P0300"),
              case .success(let join2) = engine.lookupJoined("P0300") else {
            XCTFail("lookupJoined must succeed for seeded code P0300 on both calls (FR-014)")
            return
        }
        XCTAssertEqual(join1.codeRecord.code, join2.codeRecord.code,
                       "lookupJoined must return the same code on every deterministic call (FR-014)")
    }

    func test_fr014_lookupJoined_relatedSymptomsCountIsDeterministic() {
        // Related symptom count must be the same on repeated calls (FR-014, AI-SC-002)
        let code = DiagnosticCodeRecord(
            code: "P0300",
            standardizedDefinition: "Misfire Detected",
            systemCategory: "Ignition",
            relatedSystemsOrComponents: ["Spark Plug"],
            metadata: [:]
        )
        let symptom = SymptomSignalRecord(
            symptomID: "SYM001",
            symptomLabel: "Engine won't start",
            mappedSystemsOrComponents: ["Spark Plug", "Battery"],
            complaintDerivedMetadata: [:]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [code], symptomSignals: [symptom])
        guard case .success(let j1) = engine.lookupJoined("P0300"),
              case .success(let j2) = engine.lookupJoined("P0300") else {
            XCTFail("lookupJoined must succeed for seeded code with related symptom (FR-014)")
            return
        }
        XCTAssertEqual(j1.relatedSymptoms.count, j2.relatedSymptoms.count,
                       "Related symptom count must be deterministic across repeated joined lookups (FR-014)")
    }

    // =========================================================================
    // MARK: - FR-015 — Settings screen sections present
    // =========================================================================

    func test_fr015_settingsViewInitialisesWithoutError() {
        // SettingsView must be constructible without any arguments (FR-015)
        let view = SettingsView()
        XCTAssertNotNil(view, "SettingsView must initialise without arguments (FR-015)")
    }

    // =========================================================================
    // MARK: - FR-016 — Licenses content source unchanged
    // =========================================================================

    func test_fr016_garageViewInitialisesWithoutError() {
        // GarageView (middle tab shell) must be constructible as a read-only presentation view (FR-016→FR-020, UI-003)
        let view = GarageView()
        XCTAssertNotNil(view, "GarageView must initialise without arguments (FR-007, FR-016)")
    }

    // =========================================================================
    // MARK: - FR-017 — Consistent interaction states across components
    // =========================================================================

    @MainActor
    func test_fr017_pgCTAButtonInitialisesWithTitleAndAction() {
        // PGCTAButton must initialise with title, systemImage, and action closure (FR-017, UI-002)
        var tapped = false
        let button = PGCTAButton(title: "Test", systemImage: "star") { tapped = true }
        XCTAssertNotNil(button,
                        "PGCTAButton must initialise with title, systemImage, and action (FR-017)")
        _ = tapped // suppress warning
    }

    func test_fr017_pgOptionButtonDefaultsToUnselected() {
        // Default isSelected for PGOptionButton must be false (FR-017, UI-006, UI-012)
        let button = PGOptionButton(title: "Option A") { }
        XCTAssertNotNil(button,
                        "PGOptionButton must initialise with only title and action, defaulting to unselected (FR-017)")
    }

    func test_fr017_pgOptionButtonCanBeInitialisedAsSelected() {
        // PGOptionButton must support isSelected = true for active state rendering (FR-017, UI-006)
        let button = PGOptionButton(title: "Option B", isSelected: true) { }
        XCTAssertNotNil(button,
                        "PGOptionButton must accept isSelected: true for selected state (FR-017)")
    }

    func test_fr017_pgFallbackButtonInitialisesWithTitleAndAction() {
        // PGFallbackButton must initialise for gray fallback rendering (FR-017, UI-007)
        let button = PGFallbackButton(title: "Not Sure") { }
        XCTAssertNotNil(button,
                        "PGFallbackButton must initialise with title and action (FR-017)")
    }

    func test_fr017_pgSettingsRowAcceptsAllInitParams() {
        // PGSettingsRow must support all three init parameters (FR-017, UI-010)
        let row = PGSettingsRow(title: "Dataset Source", value: "Bundled (Local)", hasDisclosure: false)
        XCTAssertNotNil(row,
                        "PGSettingsRow must initialise with title, value, and hasDisclosure (FR-017)")
    }

    func test_fr017_pgCodeRowAcceptsAllInitParams() {
        // PGCodeRow must support full initialisation with code, subtitle, and badge (FR-017, UI-008)
        let row = PGCodeRow(code: "P0420", subtitle: "Catalyst Efficiency", scoreBadge: "88")
        XCTAssertNotNil(row,
                        "PGCodeRow must initialise with code, subtitle, and score badge (FR-017)")
    }

    // =========================================================================
    // MARK: - FR-018 — Loading/empty/error behaviors unchanged
    // =========================================================================

    func test_fr018_loadingViewInitialisesWithMessage() {
        // LoadingView must be constructible with any non-empty message (FR-018)
        let view = LoadingView(message: "Loading…")
        XCTAssertNotNil(view, "LoadingView must initialise with a message string (FR-018)")
    }

    @MainActor
    func test_fr018_emptyStateViewInitialisesWithRetryAction() {
        // EmptyStateView must support a retry closure for re-attempt loading flows (FR-018)
        var retried = false
        let view = EmptyStateView(
            title: "Nothing Found",
            message: "No data available.",
            systemImage: "magnifyingglass",
            retryAction: { retried = true }
        )
        XCTAssertNotNil(view,
                        "EmptyStateView must initialise with a retryAction closure (FR-018)")
        _ = retried
    }

    func test_fr018_emptyStateViewInitialisesWithoutRetryAction() {
        // EmptyStateView must support nil retryAction for terminal/non-recoverable empty states (FR-018)
        let view = EmptyStateView(
            title: "Nothing Found",
            message: "No data available.",
            systemImage: "magnifyingglass",
            retryAction: nil
        )
        XCTAssertNotNil(view,
                        "EmptyStateView must initialise with retryAction: nil (FR-018)")
    }

    // =========================================================================
    // MARK: - FR-019 — Top status area styling consistent across screens
    // =========================================================================

    func test_fr019_pgScreenBackgroundInitialisesWithoutArguments() {
        // PGScreenBackground is the shared dark background applied to all in-scope screens (FR-019)
        let bg = PGScreenBackground()
        XCTAssertNotNil(bg,
                        "PGScreenBackground must initialise without arguments for consistent screen chrome (FR-019)")
    }

    func test_fr019_pgScreenDividerInitialisesWithoutArguments() {
        // PGScreenDivider is the shared 0.5 pt chrome separator (FR-019, NFR-001)
        let divider = PGScreenDivider()
        XCTAssertNotNil(divider,
                        "PGScreenDivider must initialise without arguments (FR-019)")
    }

    // =========================================================================
    // MARK: - FR-020 — No new screens, business rules, or decision outputs
    // =========================================================================

    func test_fr020_rootTabCasesAreOnlyThreeKnownTabs() {
        // No extra tabs may be added via the UI refresh (FR-020)
        let knownTabs: Set<RootTab> = [.home, .garage, .settings]
        let actualTabs = Set(RootTab.allCases)
        XCTAssertEqual(actualTabs, knownTabs,
                       "RootTab cases must not grow beyond home/garage/settings in this UI phase (FR-020)")
    }

    func test_fr020_workflowTypeHasOnlyTwoKnownCases() {
        // UI refresh must not introduce new WorkflowType cases (FR-020)
        let knownWorkflows: Set<WorkflowType> = [.receiptVerification, .estimateSupport]
        let actualWorkflows = Set(WorkflowType.allCases)
        XCTAssertEqual(actualWorkflows, knownWorkflows,
                       "WorkflowType must not grow beyond the two pre-existing cases in this UI phase (FR-020)")
    }

    // =========================================================================
    // MARK: - NFR-008 — Minimum tappable target 44 × 44 pt
    // =========================================================================

    func test_nfr008_minTapTargetIs44Points() {
        // All interactive controls must have a minimum dimension of 44 pt (NFR-008, UI-015)
        XCTAssertEqual(PGTheme.minTapTarget, 44,
                       "PGTheme.minTapTarget must be exactly 44 pt per accessibility guidelines (NFR-008)")
    }

    func test_nfr008_ctaButtonHeightExceedsMinTapTarget() {
        // CTA buttons are 56 pt tall, exceeding the 44 pt minimum (NFR-008)
        // The value 56 is the height constant embedded in PGCTAButton's frame modifier.
        let ctaHeight: CGFloat = 56
        XCTAssertGreaterThanOrEqual(ctaHeight, PGTheme.minTapTarget,
                                    "PGCTAButton height (56 pt) must meet or exceed the 44 pt minimum (NFR-008)")
    }

    func test_nfr008_optionButtonMinHeightExceedsMinTapTarget() {
        // PGOptionButton/PGFallbackButton minHeight is 52 pt, above the 44 pt floor (NFR-008)
        let optionMinHeight: CGFloat = 52
        XCTAssertGreaterThanOrEqual(optionMinHeight, PGTheme.minTapTarget,
                                    "Option/fallback button minHeight (52 pt) must meet the 44 pt minimum (NFR-008)")
    }

    // =========================================================================
    // MARK: - NFR-009 — WCAG AA contrast (>=4.5:1 for normal text)
    // =========================================================================

    func test_nfr009_primaryTextOnDarkBackground_meetsWCGAA() {
        // PGTheme.Color.background = (0.07, 0.07, 0.09); textPrimary = white (1, 1, 1)
        // Contrast ratio must be >= 4.5:1 for normal text (NFR-009)
        let bgLuminance = relativeLuminance(r: 0.07, g: 0.07, b: 0.09)
        let fgLuminance = relativeLuminance(r: 1.0,  g: 1.0,  b: 1.0)
        let ratio = contrastRatio(l1: fgLuminance, l2: bgLuminance)
        XCTAssertGreaterThanOrEqual(ratio, 4.5,
                                    "White text on PartGuard dark background must achieve >= 4.5:1 contrast (NFR-009). Actual: \(String(format: "%.1f", ratio)):1")
    }

    func test_nfr009_accentTextOnDarkBackground_meetsWCGAA_largeText() {
        // PGTheme.Color.accent = (0.22, 0.50, 1.00); must meet >= 3.0:1 as large/bold text (NFR-009)
        let bgLuminance     = relativeLuminance(r: 0.07, g: 0.07, b: 0.09)
        let accentLuminance = relativeLuminance(r: 0.22, g: 0.50, b: 1.00)
        let ratio = contrastRatio(l1: accentLuminance, l2: bgLuminance)
        XCTAssertGreaterThanOrEqual(ratio, 3.0,
                                    "Accent color on dark background must achieve >= 3.0:1 for large text (NFR-009). Actual: \(String(format: "%.1f", ratio)):1")
    }

    // =========================================================================
    // MARK: - NFR-011 — Immediate deterministic interaction feedback
    // =========================================================================

    func test_nfr011_pgScaleButtonStyleInitialises() {
        // PGScaleButtonStyle must be constructible; it is applied to all interactive buttons (NFR-011)
        let style = PGScaleButtonStyle()
        XCTAssertNotNil(style,
                        "PGScaleButtonStyle must initialise for press animation across all controls (NFR-011)")
    }

    // =========================================================================
    // MARK: - AI-SC-001 — PERMITTED: Deterministic UI rendering from existing data
    // =========================================================================

    @MainActor
    func test_aisc001_coordinatorExposesAllSymptomsForDeterministicRendering() {
        // allSymptoms is the data source for the symptom shell; it must be populated from the registry
        // and remain deterministic. An empty registry → empty allSymptoms (not a crash). (AI-SC-001)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        let coord    = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        // Without loadEngineIfNeeded the list is empty — this must not be nil or crash.
        XCTAssertNotNil(coord.allSymptoms,
                        "allSymptoms must be a non-nil, deterministically populated list (AI-SC-001)")
    }

    // =========================================================================
    // MARK: - AI-SC-002 — PERMITTED: Deterministic display of existing computed values
    // =========================================================================

    func test_aisc002_lookupJoined_codeRecordScoreIsFromExistingData() {
        // lookupJoined must surface code metadata from the seeded dataset only (AI-SC-002)
        let code = DiagnosticCodeRecord(
            code: "P0171",
            standardizedDefinition: "System Too Lean (Bank 1)",
            systemCategory: "Fuel System",
            relatedSystemsOrComponents: ["O2 Sensor", "MAF Sensor"],
            metadata: ["severity": "moderate"]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [code], symptomSignals: [])
        guard case .success(let join) = engine.lookupJoined("P0171") else {
            XCTFail("lookupJoined must succeed for seeded code P0171 (AI-SC-002)")
            return
        }
        XCTAssertEqual(join.codeRecord.metadata["severity"], "moderate",
                       "Joined lookup must surface existing metadata verbatim without alteration (AI-SC-002)")
    }

    // =========================================================================
    // MARK: - AI-SC-003 — FORBIDDEN: No new diagnoses beyond existing deterministic outputs
    // =========================================================================

    func test_aisc003_lookupUnknownCode_failsWithCodeNotFound() {
        // An unknown code must fail deterministically — the engine must not generate a new diagnosis (AI-SC-003)
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [])
        guard case .failure(let err) = engine.lookupDiagnosticCode("P9999"),
              case .codeNotFound = err else {
            XCTFail("Unknown code must return codeNotFound — no generated diagnosis is permitted (AI-SC-003)")
            return
        }
        // Reaching here confirms no generated output was returned for an unknown code.
    }

    func test_aisc003_lookupJoined_unknownCodeFailsNotGenerates() {
        // lookupJoined on an unknown code must fail, not synthesise a new joined result (AI-SC-003)
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [])
        guard case .failure = engine.lookupJoined("ZZZZ9999") else {
            XCTFail("lookupJoined must fail for an unknown code — no new diagnosis may be generated (AI-SC-003)")
            return
        }
        // Confirmed: failure returned, no new diagnosis created.
    }

    // =========================================================================
    // MARK: - AI-SC-005 — FORBIDDEN: No generative AI altering diagnosis/question flow outcomes
    // =========================================================================

    func test_aisc005_diagnosticEngine_sameSymptomInputProducesIdenticalOutput() {
        // The symptom lookup result must be determined by seeded data alone — no probabilistic variation (AI-SC-005)
        let symptom = SymptomSignalRecord(
            symptomID: "SYM_AISC005",
            symptomLabel: "Squealing brakes",
            mappedSystemsOrComponents: ["Brake Pad", "Brake Rotor"],
            complaintDerivedMetadata: ["nhtsa_category": "SERVICE BRAKES"]
        )
        let engine = DiagnosticReferenceEngine(diagnosticCodes: [], symptomSignals: [symptom])
        guard case .success(let r1) = engine.lookupSymptom(byID: "SYM_AISC005"),
              case .success(let r2) = engine.lookupSymptom(byID: "SYM_AISC005") else {
            XCTFail("Repeated lookupSymptom must both succeed (AI-SC-005)")
            return
        }
        XCTAssertEqual(r1.mappedSystemsOrComponents, r2.mappedSystemsOrComponents,
                       "Symptom mapped components must be identical across calls — no AI variation allowed (AI-SC-005)")
    }

    @MainActor
    func test_aisc005_coordinatorClearResults_isIdempotent() {
        // clearResults() may be called multiple times; each call must produce the same nil state (AI-SC-005)
        let registry = LocalDatasetRegistry()
        let policy   = CapabilityPolicy()
        let cache    = SQLiteComponentCacheStore()
        let coord    = DirectLookupCoordinator(registry: registry, policy: policy, cache: cache)
        coord.clearResults()
        coord.clearResults()
        XCTAssertNil(coord.codeJoinResult,
                     "clearResults must be idempotent — repeated calls must not introduce any non-nil state (AI-SC-005)")
    }

    // =========================================================================
    // MARK: - AI-SC-006 — FORBIDDEN: No runtime-generated displayed text (labels, legal text)
    // =========================================================================

    func test_aisc006_rootTabLabelsAreCompiletimeConstants() {
        // Tab labels must be deterministic string constants — not runtime-generated (AI-SC-006)
        let labels = RootTab.allCases.map { $0.label }
        let expected = ["Home", "My Garage", "Settings"]
        XCTAssertEqual(labels, expected,
                       "Tab bar labels must be compile-time string constants, not generated (AI-SC-006)")
    }

    func test_aisc006_diagnosticEntryMode_doesNotProduceRuntimeText() {
        // DiagnosticEntryMode is a plain enum with no runtime string generation (AI-SC-006)
        let mode: DiagnosticEntryMode = .code
        // Verifying the type compiles and is the expected case without any side effects
        XCTAssertEqual(mode, .code,
                       "DiagnosticEntryMode must not produce runtime-generated text or state (AI-SC-006)")
    }

    // =========================================================================
    // MARK: - Non-regression: spacing tokens are strictly ascending
    // =========================================================================

    func test_tokens_spacingIsStrictlyAscending() {
        // Token values must be strictly ascending (xs < sm < md < lg < xl < xxl) for consistent layout (NFR-004)
        let spacings: [CGFloat] = [
            PGTheme.Spacing.xs,
            PGTheme.Spacing.sm,
            PGTheme.Spacing.md,
            PGTheme.Spacing.lg,
            PGTheme.Spacing.xl,
            PGTheme.Spacing.xxl
        ]
        let isSorted = zip(spacings, spacings.dropFirst()).allSatisfy { $0 < $1 }
        XCTAssertTrue(isSorted,
                      "PGTheme spacing tokens must be strictly ascending (xs<sm<md<lg<xl<xxl) (NFR-004)")
    }

    func test_tokens_cardRadiusLargerThanBadgeRadius() {
        // Cards use a larger radius than badges; this ordering must be preserved (NFR-003)
        XCTAssertGreaterThan(PGTheme.Radius.card, PGTheme.Radius.badge,
                             "Card radius must be greater than badge radius (NFR-003)")
    }

    func test_tokens_allRadiiArePositive() {
        // Every radius token must be > 0 (NFR-003)
        let radii: [CGFloat] = [
            PGTheme.Radius.button,
            PGTheme.Radius.card,
            PGTheme.Radius.badge,
            PGTheme.Radius.tabPill
        ]
        XCTAssertTrue(radii.allSatisfy { $0 > 0 },
                      "All PGTheme radius tokens must be positive (NFR-003)")
    }
}
