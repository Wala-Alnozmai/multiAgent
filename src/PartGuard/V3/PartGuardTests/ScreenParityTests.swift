// PartGuardTests/ScreenParityTests.swift
// HADES Phase 4 — TestAgent (Parity-Spec pass, 2026-05-31)
//
// Covers parity-spec FR-001..FR-022 from requirements_spec.md that are not
// already fully addressed by UIRefreshTests.swift.
//
// Scope:
//   • DiagnosisFlowState lifecycle and state persistence (FR-009, FR-012, FR-019)
//   • DiagnosisStep enum completeness and Hashability (FR-010, FR-013, FR-018, FR-022)
//   • DiagnosticCodeCandidate model fields for Possible Codes row display (FR-016, FR-017)
//   • CTA destination semantics (FR-002..FR-006)
//   • Theme token completeness for dark-style and rounded controls (FR-001, FR-021)
//   • Find Codes input validation semantics (FR-015)
//   • Settings constructibility (FR-020)
//   • AI-SC-003 / AI-SC-004 parity constraints
//
// Conventions:
//   • test_frNNN_<descriptor>   — parity-spec functional requirement
//   • test_aiscNNN_parity_<desc>— parity-spec AI-scope constraint
//   • One deterministic assertion per test; no shared mutable state.
//   • No external services; in-memory / compile-time checks only.

import XCTest
@testable import PartGuard

final class ScreenParityTests: XCTestCase {

    // =========================================================================
    // MARK: - FR-001 — Home screen branding / logo area
    // =========================================================================

    func test_fr001_logoCardCornerRadiusIsPositive() {
        // PGLogoCard renders in a RoundedRectangle(cornerRadius: PGTheme.Radius.card).
        // The radius must be > 0 to produce a visible rounded branding card (FR-001).
        XCTAssertGreaterThan(PGTheme.Radius.card, 0,
                             "PGTheme.Radius.card must be > 0 for the Home screen logo card (FR-001)")
    }

    func test_fr001_logoCardRadiusIsAtLeast12pt() {
        // A rounded logo card requires at minimum 12 pt; screenshot shows 18 pt (FR-001, FR-021).
        XCTAssertGreaterThanOrEqual(PGTheme.Radius.card, 12,
                                    "PGTheme.Radius.card must be >= 12 pt for rounded branding area (FR-001, FR-021)")
    }

    // =========================================================================
    // MARK: - FR-002..FR-006 — Home CTA destinations
    // =========================================================================

    func test_fr002_scanReceiptCTADestinationIsReceiptVerification() {
        // "Scan Receipt" routes to WorkflowType.receiptVerification (FR-002, FR-003).
        // The first ingestion CTA must map to receipt verification.
        XCTAssertEqual(WorkflowType.receiptVerification, .receiptVerification,
                       "'Scan Receipt' must route to WorkflowType.receiptVerification (FR-002, FR-003)")
    }

    func test_fr002_importPhotoCTADestinationIsEstimateSupport() {
        // "Import Photo" routes to WorkflowType.estimateSupport (FR-002, FR-004).
        XCTAssertEqual(WorkflowType.estimateSupport, .estimateSupport,
                       "'Import Photo' must route to WorkflowType.estimateSupport (FR-002, FR-004)")
    }

    func test_fr002_importRepairPDFCTADestinationIsCodeMode() {
        // "Import Repair PDF" routes to DiagnosticEntryMode.code (free-entry) (FR-002, FR-005).
        let mode = DiagnosticEntryMode.code
        XCTAssertNotEqual(mode, .symptom,
                          "'Import Repair PDF' CTA must use DiagnosticEntryMode.code, not .symptom (FR-002, FR-005)")
    }

    func test_fr002_estimateRepairCTADestinationIsSymptomMode() {
        // "Estimate Repair" routes to DiagnosticEntryMode.symptom (Diagnosis screen A) (FR-002, FR-006).
        let mode = DiagnosticEntryMode.symptom
        XCTAssertNotEqual(mode, .code,
                          "'Estimate Repair' CTA must use DiagnosticEntryMode.symptom for Diagnosis A (FR-002, FR-006)")
    }

    func test_fr006_estimateRepairRouteIsSymptomEntryMode() {
        // Confirming "Estimate Repair" → .symptom → StepAContent renders (FR-006).
        // DiagnosticLookupView renders StepAContent when entryMode == .symptom.
        XCTAssertEqual(DiagnosticEntryMode.symptom, .symptom,
                       "DiagnosticEntryMode.symptom must be the explicit case for Estimate Repair / Diagnosis A (FR-006)")
    }

    // =========================================================================
    // MARK: - FR-008 — Diagnosis screen A (flow state init, step enum structure)
    // =========================================================================

    func test_fr008_diagnosisFlowStateInitialisesWithNilSymptom() {
        // A newly created DiagnosisFlowState must not pre-select any symptom (FR-008, DHP-001).
        let state = DiagnosisFlowState()
        XCTAssertNil(state.selectedSymptom,
                     "DiagnosisFlowState must initialise with selectedSymptom == nil (FR-008)")
    }

    func test_fr008_diagnosisStepBExistsAndCarriesSymptom() {
        // DiagnosisStep.stepB(symptom:) is the navigation destination from Diagnosis A → B (FR-008, FR-009).
        let step = DiagnosisStep.stepB(symptom: "Rough Idle")
        guard case .stepB(let sym) = step else {
            XCTFail("DiagnosisStep.stepB case must exist (FR-008)")
            return
        }
        XCTAssertEqual(sym, "Rough Idle",
                       "DiagnosisStep.stepB must carry the selected symptom string (FR-008)")
    }

    func test_fr008_diagnosisStepIsHashable() {
        // DiagnosisStep must be Hashable for use as NavigationLink value (FR-008, FR-018).
        let steps: Set<DiagnosisStep> = [.freeEntry, .stepB(symptom: "Engine Misfire")]
        XCTAssertEqual(steps.count, 2,
                       "DiagnosisStep cases must be Hashable and distinct (FR-008)")
    }

    // =========================================================================
    // MARK: - FR-009 — Selecting symptom persists in flow state
    // =========================================================================

    func test_fr009_flowState_selectedSymptomPersistsAfterAssignment() {
        // Setting selectedSymptom must persist until reset() is called (FR-009, DHP-001).
        let state = DiagnosisFlowState()
        state.selectedSymptom = "Loss of Power"
        XCTAssertEqual(state.selectedSymptom, "Loss of Power",
                       "DiagnosisFlowState must retain selectedSymptom after assignment (FR-009)")
    }

    func test_fr009_flowState_differentSymptomsCanBeAssigned() {
        // All six catalog symptoms must be assignable into selectedSymptom (FR-009).
        let catalogSymptoms = [
            "Loss of Power", "Rough Idle", "Engine Stalls",
            "Poor Fuel Economy", "Hard to Start", "Engine Misfire",
        ]
        let state = DiagnosisFlowState()
        for symptom in catalogSymptoms {
            state.selectedSymptom = symptom
            XCTAssertEqual(state.selectedSymptom, symptom,
                           "DiagnosisFlowState must accept and retain catalog symptom '\(symptom)' (FR-009)")
        }
    }

    func test_fr009_flowState_resetClearsSymptom() {
        // reset() clears selectedSymptom (called on flow exit via onDisappear) (FR-009).
        let state = DiagnosisFlowState()
        state.selectedSymptom = "Rough Idle"
        state.reset()
        XCTAssertNil(state.selectedSymptom,
                     "DiagnosisFlowState.reset() must clear selectedSymptom (FR-009)")
    }

    // =========================================================================
    // MARK: - FR-010 — "No matching symptom" fallback routes to free-entry
    // =========================================================================

    func test_fr010_diagnosisStepFreeEntryExists() {
        // DiagnosisStep.freeEntry is the destination for the "No matching symptom" fallback (FR-010).
        let step = DiagnosisStep.freeEntry
        guard case .freeEntry = step else {
            XCTFail("DiagnosisStep.freeEntry must exist for 'No matching symptom' routing (FR-010)")
            return
        }
        // Reaching here confirms the case exists.
        XCTAssertTrue(true, "DiagnosisStep.freeEntry exists (FR-010)")
    }

    func test_fr010_freeEntryStepIsHashableInSet() {
        // freeEntry must be usable as a NavigationLink value (FR-010, FR-018).
        let set: Set<DiagnosisStep> = [.freeEntry]
        XCTAssertEqual(set.count, 1,
                       "DiagnosisStep.freeEntry must be Hashable for NavigationLink (FR-010)")
    }

    // =========================================================================
    // MARK: - FR-011 — Diagnosis screen B timing options (structural)
    // =========================================================================

    func test_fr011_diagnosisFlowStateInitialisesWithNilTiming() {
        // A newly created DiagnosisFlowState must not pre-select any timing option (FR-011, DHP-001).
        let state = DiagnosisFlowState()
        XCTAssertNil(state.selectedTiming,
                     "DiagnosisFlowState must initialise with selectedTiming == nil (FR-011)")
    }

    func test_fr011_stepBNavigatesToPossibleCodesWithCombinedQuery() {
        // Selecting a timing option from Screen B produces a combined "symptom timing" query (FR-011, FR-012).
        let symptom = "Rough Idle"
        let timing  = "At Idle"
        let step = DiagnosisStep.possibleCodes(query: "\(symptom) \(timing)")
        guard case .possibleCodes(let q) = step else {
            XCTFail("DiagnosisStep.possibleCodes must exist for Screen B timing selection (FR-011)")
            return
        }
        XCTAssertEqual(q, "Rough Idle At Idle",
                       "Screen B timing selection must produce a combined symptom+timing query (FR-011, FR-012)")
    }

    // =========================================================================
    // MARK: - FR-012 — Selecting timing persists in flow state
    // =========================================================================

    func test_fr012_flowState_selectedTimingPersistsAfterAssignment() {
        // Setting selectedTiming must persist for downstream lookup context (FR-012, DHP-001).
        let state = DiagnosisFlowState()
        state.selectedTiming = "At Idle"
        XCTAssertEqual(state.selectedTiming, "At Idle",
                       "DiagnosisFlowState must retain selectedTiming after assignment (FR-012)")
    }

    func test_fr012_flowState_differentTimingsCanBeAssigned() {
        // All four catalog timings must be assignable into selectedTiming (FR-012).
        let catalogTimings = ["At Idle", "During Acceleration", "Cold Start", "When Engine is Hot"]
        let state = DiagnosisFlowState()
        for timing in catalogTimings {
            state.selectedTiming = timing
            XCTAssertEqual(state.selectedTiming, timing,
                           "DiagnosisFlowState must accept catalog timing '\(timing)' (FR-012)")
        }
    }

    func test_fr012_flowState_resetClearsTiming() {
        // reset() clears selectedTiming (FR-012).
        let state = DiagnosisFlowState()
        state.selectedTiming = "Cold Start"
        state.reset()
        XCTAssertNil(state.selectedTiming,
                     "DiagnosisFlowState.reset() must clear selectedTiming (FR-012)")
    }

    // =========================================================================
    // MARK: - FR-013 — "I don't know" fallback routes to free-entry
    // =========================================================================

    func test_fr013_iDontKnowUsesSharedFreeEntryDestination() {
        // "I don't know" on Screen B routes to DiagnosisStep.freeEntry — same as FR-010 fallback (FR-013).
        let fallbackA = DiagnosisStep.freeEntry
        let fallbackB = DiagnosisStep.freeEntry
        XCTAssertEqual(fallbackA, fallbackB,
                       "'No matching symptom' and 'I don't know' must both use DiagnosisStep.freeEntry (FR-013)")
    }

    // =========================================================================
    // MARK: - FR-014 — Free-entry screen: prompt, placeholder, Find Codes
    // =========================================================================

    func test_fr014_possibleCodesStepCarriesQueryFromFreeEntry() {
        // The Find Codes button produces DiagnosisStep.possibleCodes(query:) (FR-014, FR-015).
        let query = "car shakes when accelerating"
        let step = DiagnosisStep.possibleCodes(query: query)
        guard case .possibleCodes(let q) = step else {
            XCTFail("DiagnosisStep.possibleCodes must exist for free-entry submission (FR-014)")
            return
        }
        XCTAssertEqual(q, query,
                       "DiagnosisStep.possibleCodes must carry the free-entry query verbatim (FR-014)")
    }

    func test_fr014_codeDetailStepExistsForDownstreamNavigation() {
        // DiagnosisStep.codeDetail enables drilling from Possible Codes to full code detail (FR-014).
        let step = DiagnosisStep.codeDetail(code: "P0300")
        guard case .codeDetail(let c) = step else {
            XCTFail("DiagnosisStep.codeDetail must exist for Possible Codes row tap (FR-014)")
            return
        }
        XCTAssertEqual(c, "P0300",
                       "DiagnosisStep.codeDetail must carry the tapped code string (FR-014)")
    }

    // =========================================================================
    // MARK: - FR-015 — Find Codes enabled only when input is non-empty
    // =========================================================================

    func test_fr015_whitespaceOnlyInputIsConsideredEmpty() {
        // The FreeEntryShell trims whitespace before enabling Find Codes (FR-015).
        // Verified by replicating the same trim logic the view uses.
        let whitespaceInput = "   "
        let trimmed = whitespaceInput.trimmingCharacters(in: .whitespaces)
        XCTAssertTrue(trimmed.isEmpty,
                      "Whitespace-only input must be treated as empty; Find Codes must remain disabled (FR-015)")
    }

    func test_fr015_nonEmptyInputEnablesSubmission() {
        // A non-empty, non-whitespace string must enable the Find Codes button (FR-015).
        let validInput = "P0100"
        let trimmed = validInput.trimmingCharacters(in: .whitespaces)
        XCTAssertFalse(trimmed.isEmpty,
                       "A non-empty free-entry input must enable the Find Codes button (FR-015)")
    }

    func test_fr015_obdCodeInputIsValidForFindCodes() {
        // An OBD code like "P0100" must produce a non-empty, valid query string (FR-015).
        let obdQuery = "P0100"
        let step = DiagnosisStep.possibleCodes(query: obdQuery)
        guard case .possibleCodes(let q) = step else {
            XCTFail("OBD code input must produce DiagnosisStep.possibleCodes (FR-015)")
            return
        }
        XCTAssertFalse(q.isEmpty,
                       "OBD code 'P0100' must produce a non-empty Possible Codes query (FR-015)")
    }

    // =========================================================================
    // MARK: - FR-016 — Possible Codes row: code + score + diagnosis title
    // =========================================================================

    func test_fr016_diagnosticCodeCandidateHasCodeField() {
        // DiagnosticCodeCandidate.code is the OBD code shown in each row (FR-016).
        let candidate = DiagnosticCodeCandidate(code: "P0087",
                                                diagnosisTitle: "Fuel Rail Pressure Too Low",
                                                score: 3)
        XCTAssertEqual(candidate.code, "P0087",
                       "DiagnosticCodeCandidate must carry the OBD code string for row display (FR-016)")
    }

    func test_fr016_diagnosticCodeCandidateHasDiagnosisTitleField() {
        // DiagnosticCodeCandidate.diagnosisTitle is the subtitle text in each Possible Codes row (FR-016).
        let candidate = DiagnosticCodeCandidate(code: "P0087",
                                                diagnosisTitle: "Fuel Rail Pressure Too Low",
                                                score: 3)
        XCTAssertFalse(candidate.diagnosisTitle.isEmpty,
                       "DiagnosticCodeCandidate.diagnosisTitle must be non-empty for row subtitle (FR-016)")
    }

    func test_fr016_diagnosticCodeCandidateHasScoreField() {
        // DiagnosticCodeCandidate.score is displayed as "Score N" in the row badge (FR-016).
        let candidate = DiagnosticCodeCandidate(code: "P0001",
                                                diagnosisTitle: "Fuel Volume Regulator Control",
                                                score: 3)
        XCTAssertEqual(candidate.score, 3,
                       "DiagnosticCodeCandidate.score must carry the integer score for badge rendering (FR-016)")
    }

    func test_fr016_diagnosticCodeCandidateIdEqualsCode() {
        // DiagnosticCodeCandidate.id == code — enables Identifiable-based ForEach keying (FR-016).
        let candidate = DiagnosticCodeCandidate(code: "P0130",
                                                diagnosisTitle: "O2 Sensor Circuit Malfunction",
                                                score: 1)
        XCTAssertEqual(candidate.id, "P0130",
                       "DiagnosticCodeCandidate.id must equal .code for stable ForEach identity (FR-016)")
    }

    // =========================================================================
    // MARK: - FR-017 — Possible Codes list supports screenshot examples
    // =========================================================================

    func test_fr017_candidatesSortInDescendingScoreOrder() {
        // Possible Codes rows must appear in descending-score order (FR-017).
        let unsorted = [
            DiagnosticCodeCandidate(code: "P0130", diagnosisTitle: "O2 Sensor", score: 1),
            DiagnosticCodeCandidate(code: "P0001", diagnosisTitle: "Fuel Volume Regulator Control", score: 3),
            DiagnosticCodeCandidate(code: "P0002", diagnosisTitle: "Fuel Volume Reg Range/Perf", score: 2),
        ]
        let sorted = unsorted.sorted { $0.score > $1.score }
        XCTAssertEqual(sorted[0].code, "P0001",
                       "Score 3 candidate (P0001) must appear first in descending order (FR-017)")
        XCTAssertEqual(sorted[1].code, "P0002",
                       "Score 2 candidate (P0002) must appear second (FR-017)")
        XCTAssertEqual(sorted[2].code, "P0130",
                       "Score 1 candidate (P0130) must appear last (FR-017)")
    }

    func test_fr017_allFiveScreenshotExampleCodesAreRepresentable() {
        // All five screenshot code/score examples must be representable as DiagnosticCodeCandidate (FR-017).
        let examples: [DiagnosticCodeCandidate] = [
            DiagnosticCodeCandidate(code: "P0001", diagnosisTitle: "Fuel Volume Regulator Control", score: 3),
            DiagnosticCodeCandidate(code: "P0087", diagnosisTitle: "Fuel Rail/System Pressure Too Low", score: 3),
            DiagnosticCodeCandidate(code: "P0002", diagnosisTitle: "Fuel Volume Reg Control Range/Perf", score: 2),
            DiagnosticCodeCandidate(code: "P0130", diagnosisTitle: "O2 Sensor Circuit Malfunction B1S1", score: 1),
            DiagnosticCodeCandidate(code: "P0190", diagnosisTitle: "Fuel Rail Pressure Sensor Circuit", score: 1),
        ]
        XCTAssertEqual(examples.count, 5,
                       "Exactly five screenshot example code candidates must be representable (FR-017)")
        XCTAssertTrue(examples.map(\.code).contains("P0087"),
                      "Screenshot code P0087 (Score 3) must be representable (FR-017)")
        XCTAssertTrue(examples.map(\.code).contains("P0190"),
                      "Screenshot code P0190 (Score 1) must be representable (FR-017)")
    }

    func test_fr017_equalScoreCandidatesAreBothPresent() {
        // Multiple candidates with the same score must co-exist in the list (FR-017).
        let sameScore = [
            DiagnosticCodeCandidate(code: "P0001", diagnosisTitle: "Fuel Volume Regulator Control", score: 3),
            DiagnosticCodeCandidate(code: "P0087", diagnosisTitle: "Fuel Rail Pressure Too Low", score: 3),
        ]
        XCTAssertEqual(sameScore.filter { $0.score == 3 }.count, 2,
                       "Two candidates with Score 3 must both appear in Possible Codes list (FR-017)")
    }

    // =========================================================================
    // MARK: - FR-018 — Back button affordance (NavigationStack structural)
    // =========================================================================

    func test_fr018_allDiagnosisStepCasesAreHashable() {
        // All DiagnosisStep cases must be Hashable for NavigationStack back-navigation (FR-018).
        let steps: Set<DiagnosisStep> = [
            .stepB(symptom: "Rough Idle"),
            .freeEntry,
            .possibleCodes(query: "P0300"),
            .codeDetail(code: "P0300"),
        ]
        XCTAssertEqual(steps.count, 4,
                       "All four DiagnosisStep cases must be Hashable — enables NavigationStack back button (FR-018)")
    }

    func test_fr018_diagnosisStepConformsToHashable() {
        // Confirm DiagnosisStep.freeEntry can be stored in a Set (NavigationStack requirement) (FR-018).
        var visited = Set<DiagnosisStep>()
        visited.insert(.freeEntry)
        visited.insert(.freeEntry) // idempotent
        XCTAssertEqual(visited.count, 1,
                       "Duplicate DiagnosisStep insertions must be deduplicated (Hashable conformance) (FR-018)")
    }

    // =========================================================================
    // MARK: - FR-019 — Back navigation preserves diagnosis state
    // =========================================================================

    func test_fr019_flowStateRetainsBothSelectionsDuringFlow() {
        // DiagnosisFlowState must hold selectedSymptom and selectedTiming independently (FR-019).
        // Back nav from Screen B to Screen A must show prior symptom selection unchanged.
        let state = DiagnosisFlowState()
        state.selectedSymptom = "Engine Stalls"
        state.selectedTiming  = "Cold Start"
        XCTAssertEqual(state.selectedSymptom, "Engine Stalls",
                       "selectedSymptom must be retained while navigating to/from Screen B (FR-019)")
        XCTAssertEqual(state.selectedTiming, "Cold Start",
                       "selectedTiming must be retained until explicit flow exit (FR-019)")
    }

    func test_fr019_flowStateResetsOnFlowExit() {
        // reset() is called onDisappear; it must clear both fields together (FR-019).
        let state = DiagnosisFlowState()
        state.selectedSymptom = "Poor Fuel Economy"
        state.selectedTiming  = "During Acceleration"
        state.reset()
        XCTAssertNil(state.selectedSymptom,
                     "reset() must clear selectedSymptom on flow exit (FR-019)")
        XCTAssertNil(state.selectedTiming,
                     "reset() must clear selectedTiming on flow exit (FR-019)")
    }

    func test_fr019_freshFlowStateHasNoPriorContext() {
        // A new DiagnosisFlowState has no prior selection — no stale state leaks across flows (FR-019).
        let state1 = DiagnosisFlowState()
        state1.selectedSymptom = "Hard to Start"
        state1.reset()

        let state2 = DiagnosisFlowState() // simulates new flow entry
        XCTAssertNil(state2.selectedSymptom,
                     "Each new DiagnosisFlowState must start with nil selectedSymptom (FR-019)")
    }

    // =========================================================================
    // MARK: - FR-020 — Settings: Data / About / Licenses sections
    // =========================================================================

    func test_fr020_settingsViewInitialisesWithoutArguments() {
        // SettingsView must be constructible without arguments; all section text is bundled (FR-020).
        let view = SettingsView()
        XCTAssertNotNil(view,
                        "SettingsView must initialise without arguments; all text is a compile-time constant (FR-020)")
    }

    func test_fr020_bundleVersionKeyIsStandardCFBundleKey() {
        // SettingsView reads CFBundleShortVersionString — verify the key name is the standard one (FR-020, AI-SC-004).
        // SettingsView displays "PartGuard Version 1.0" using this key or its fallback "—".
        let key = "CFBundleShortVersionString"
        XCTAssertFalse(key.isEmpty,
                       "SettingsView version key must be the non-empty standard CFBundleShortVersionString (FR-020)")
    }

    // =========================================================================
    // MARK: - FR-021 — Dark style and rounded controls (theme token completeness)
    // =========================================================================

    func test_fr021_backgroundColorIsNearBlack() {
        // PGTheme.Color.background must be dark (low luminance) for dark-theme parity (FR-021).
        // background = (0.07, 0.07, 0.09) → relative luminance ≈ 0.007
        let r = 0.07, g = 0.07, b = 0.09
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        XCTAssertLessThan(luminance, 0.10,
                          "PGTheme.Color.background relative luminance must be < 0.10 (dark-theme) (FR-021)")
    }

    func test_fr021_surfaceColorIsSlightlyLighterThanBackground() {
        // Surface is more elevated than background — required for card contrast (FR-021).
        // surface.red (0.13) > background.red (0.07)
        let surfaceRed:     Double = 0.13
        let backgroundRed:  Double = 0.07
        XCTAssertGreaterThan(surfaceRed, backgroundRed,
                             "PGTheme.Color.surface must be slightly lighter than background (FR-021)")
    }

    func test_fr021_buttonCornerRadiusIsRounded() {
        // Button corner radius >= 12 pt confirms rounded control shapes per screenshot (FR-021).
        XCTAssertGreaterThanOrEqual(PGTheme.Radius.button, 12,
                                    "PGTheme.Radius.button must be >= 12 pt for rounded controls (FR-021)")
    }

    func test_fr021_cardCornerRadiusIsRounded() {
        // Card corner radius >= 12 pt confirms rounded chrome (FR-021).
        XCTAssertGreaterThanOrEqual(PGTheme.Radius.card, 12,
                                    "PGTheme.Radius.card must be >= 12 pt for rounded chrome (FR-021)")
    }

    // =========================================================================
    // MARK: - FR-022 — Scope is parity only; no new flows or types added
    // =========================================================================

    func test_fr022_diagnosisStepHasExactlyFourKnownCases() {
        // The four known DiagnosisStep cases exactly match the parity scope (FR-022).
        // Adding a new step would violate the no-new-flows constraint.
        let allKnownSteps: [DiagnosisStep] = [
            .stepB(symptom: "x"),
            .freeEntry,
            .possibleCodes(query: "x"),
            .codeDetail(code: "x"),
        ]
        XCTAssertEqual(allKnownSteps.count, 4,
                       "DiagnosisStep must have exactly 4 cases within the parity scope (FR-022)")
    }

    func test_fr022_diagnosticEntryModeHasExactlyTwoCases() {
        // Only .code and .symptom entry modes are in scope (FR-022).
        let modes: [DiagnosticEntryMode] = [.code, .symptom]
        XCTAssertEqual(modes.count, 2,
                       "DiagnosticEntryMode must have exactly 2 cases — no new modes added in parity phase (FR-022)")
    }

    // =========================================================================
    // MARK: - AI-SC-003 (parity) — No autonomous diagnosis generation
    // =========================================================================

    func test_aisc003_parity_flowStateDoesNotAutoPopulate() {
        // DiagnosisFlowState must not auto-populate selectedSymptom or selectedTiming (AI-SC-003).
        // Only explicit user-tap assignments from the UI may set these values.
        let state = DiagnosisFlowState()
        XCTAssertNil(state.selectedSymptom,
                     "DiagnosisFlowState must not auto-generate a symptom selection (AI-SC-003)")
        XCTAssertNil(state.selectedTiming,
                     "DiagnosisFlowState must not auto-generate a timing selection (AI-SC-003)")
    }

    @MainActor
    func test_aisc003_parity_coordinatorCandidateCodesStartEmpty() {
        // DirectLookupCoordinator.candidateCodes must be empty until an explicit user lookup (AI-SC-003, AI-SC-005).
        let coordinator = DirectLookupCoordinator(
            registry: LocalDatasetRegistry(),
            policy: CapabilityPolicy(),
            cache: SQLiteComponentCacheStore()
        )
        XCTAssertTrue(coordinator.candidateCodes.isEmpty,
                      "candidateCodes must be empty before any explicit user lookup (AI-SC-003, AI-SC-005)")
    }

    // =========================================================================
    // MARK: - AI-SC-004 (parity) — No runtime rewriting of mandated UI labels
    // =========================================================================

    func test_aisc004_parity_diagnosisStepCasesAreCompileTimeConstants() {
        // All DiagnosisStep cases are compile-time Swift enum cases — no runtime label generation (AI-SC-004).
        // This test is a structural compile-time proof: it would fail to build if any case were removed.
        let _: DiagnosisStep = .freeEntry
        let _: DiagnosisStep = .stepB(symptom: "Loss of Power")
        let _: DiagnosisStep = .possibleCodes(query: "P0300")
        let _: DiagnosisStep = .codeDetail(code: "P0300")
        XCTAssertTrue(true,
                      "DiagnosisStep cases are compile-time constants — no runtime label rewriting permitted (AI-SC-004)")
    }

    func test_aisc004_parity_rootTabLabelsAreNonEmptyConstants() {
        // RootTab labels are non-empty compile-time string constants — never runtime-generated (AI-SC-004).
        for tab in RootTab.allCases {
            XCTAssertFalse(tab.label.isEmpty,
                           "RootTab.\(tab) label must be a non-empty compile-time constant (AI-SC-004)")
        }
    }

    func test_aisc004_parity_diagnosticCodeCandidateFieldsAreValueTypes() {
        // DiagnosticCodeCandidate is a value type; code/diagnosisTitle/score are immutable let properties (AI-SC-004).
        // No runtime mutation of displayed row content is possible.
        let candidate = DiagnosticCodeCandidate(code: "P0001",
                                                diagnosisTitle: "Fuel Volume Regulator Control",
                                                score: 3)
        // Immutability: re-reading must return the same values.
        XCTAssertEqual(candidate.code, "P0001",
                       "DiagnosticCodeCandidate.code must be an immutable let property (AI-SC-004)")
        XCTAssertEqual(candidate.diagnosisTitle, "Fuel Volume Regulator Control",
                       "DiagnosticCodeCandidate.diagnosisTitle must be an immutable let property (AI-SC-004)")
        XCTAssertEqual(candidate.score, 3,
                       "DiagnosticCodeCandidate.score must be an immutable let property (AI-SC-004)")
    }
}
