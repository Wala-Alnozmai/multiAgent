// Feature: Diagnostic Lookup — screenshot-parity multi-step Diagnosis flow and free-entry OBD screen
// Traces To: FR-008 through FR-019, UI-003 through UI-008, INPUT-003 through INPUT-008
// AI-SC Compliance:
//   AI-SC-001: All data rendered from existing deterministic datasets/coordinator outputs only.
//   AI-SC-002: Symptom/code lookup routes into existing DiagnosticReferenceEngine unchanged.
//   AI-SC-003: No new diagnosis text generated; only existing data fields are rendered.
//   AI-SC-004: Option/prompt labels are compile-time constants; no runtime label rewriting.
//   AI-SC-005: No auto-submit; all lookups are triggered by explicit user tap.

import SwiftUI
import Observation

// MARK: - Entry mode (seeded by Home CTA)

/// Determines which diagnosis shell DiagnosticLookupView renders.
/// Defined here so HomeView.swift can reference it without a circular import.
enum DiagnosticEntryMode: Hashable {
    case code     // "Import Repair PDF" CTA → free-entry OBD/symptom screen
    case symptom  // "Estimate Repair" CTA → multi-step Diagnosis A → B → Possible Codes
}

// MARK: - Fixed option catalogs (AI-SC-004: compile-time constants; no runtime rewriting allowed)

private enum DiagnosisCatalog {
    /// Diagnosis screen A options (FR-008, UI-003)
    static let symptoms: [String] = [
        "Loss of Power",
        "Rough Idle",
        "Engine Stalls",
        "Poor Fuel Economy",
        "Hard to Start",
        "Engine Misfire",
    ]
    /// Diagnosis screen B timing options (FR-011, UI-004)
    static let timings: [String] = [
        "At Idle",
        "During Acceleration",
        "Cold Start",
        "When Engine is Hot",
    ]
}

// MARK: - In-memory flow state (preserved across back navigation — FR-019, DHP-001, DHP-002)

@Observable final class DiagnosisFlowState {
    var selectedSymptom: String? = nil
    var selectedTiming:  String? = nil
    func reset() { selectedSymptom = nil; selectedTiming = nil }
}

// MARK: - Navigation destination values for sub-screens within the diagnosis flow

enum DiagnosisStep: Hashable {
    case stepB(symptom: String)      // Diagnosis screen B: timing selection
    case freeEntry                   // Free-entry OBD/symptom description
    case possibleCodes(query: String) // Possible Codes results list
    case codeDetail(code: String)    // Full detail for a specific code
}

// MARK: - Top-level view

struct DiagnosticLookupView: View {
    let entryMode: DiagnosticEntryMode
    @Environment(DirectLookupCoordinator.self) private var coordinator
    @State private var flowState = DiagnosisFlowState()

    var body: some View {
        ZStack {
            PGScreenBackground()
            switch entryMode {
            case .code:
                FreeEntryShell(coordinator: coordinator)
            case .symptom:
                StepAContent(flowState: flowState)
            }
        }
        .navigationTitle("Diagnosis")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationDestination(for: DiagnosisStep.self) { step in
            diagnoseDestination(step)
        }
        .onDisappear {
            coordinator.clearResults()
            flowState.reset()
        }
    }

    @ViewBuilder
    private func diagnoseDestination(_ step: DiagnosisStep) -> some View {
        switch step {
        case .stepB(let symptom):
            StepBView(symptom: symptom, flowState: flowState)
        case .freeEntry:
            FreeEntryDestView(coordinator: coordinator, flowState: flowState)
        case .possibleCodes(let query):
            PossibleCodesView(query: query, coordinator: coordinator)
        case .codeDetail(let code):
            CodeDetailScreen(code: code, coordinator: coordinator)
        }
    }
}

// MARK: - Step A: symptom selection (shown inline when DiagnosticLookupView has entryMode == .symptom)

/// Screenshot-matching Diagnosis screen A: fixed symptom options + "No matching symptom" fallback.
/// Uses NavigationLink(value:) to push DiagnosisStep destinations onto the parent NavigationStack.
private struct StepAContent: View {
    let flowState: DiagnosisFlowState

    var body: some View {
        ScrollView {
            VStack(spacing: PGTheme.Spacing.lg) {
                PGDiagnosisQuestionHeader(text: "What is the main symptom?")
                optionButtons
            }
            .padding(.horizontal, PGTheme.Spacing.md)
            .padding(.top, PGTheme.Spacing.lg)
            .padding(.bottom, PGTheme.Spacing.xxl)
        }
    }

    private var optionButtons: some View {
        VStack(spacing: PGTheme.Spacing.sm) {
            ForEach(DiagnosisCatalog.symptoms, id: \.self) { symptom in
                NavigationLink(value: DiagnosisStep.stepB(symptom: symptom)) {
                    PGDiagnosisOptionRow(
                        title: symptom,
                        isSelected: flowState.selectedSymptom == symptom
                    )
                }
                .buttonStyle(PGScaleButtonStyle())
                .simultaneousGesture(TapGesture().onEnded {
                    flowState.selectedSymptom = symptom
                })
            }
            NavigationLink(value: DiagnosisStep.freeEntry) {
                PGDiagnosisFallbackRow(title: "No matching symptom")
            }
            .buttonStyle(PGScaleButtonStyle())
        }
    }
}

// MARK: - Step B: timing selection (pushed destination)

/// Screenshot-matching Diagnosis screen B: "When does it happen?" with timing options + fallback.
private struct StepBView: View {
    let symptom: String
    let flowState: DiagnosisFlowState

    var body: some View {
        ZStack {
            PGScreenBackground()
            ScrollView {
                VStack(spacing: PGTheme.Spacing.lg) {
                    PGDiagnosisQuestionHeader(text: "When does it happen?")
                    optionButtons
                }
                .padding(.horizontal, PGTheme.Spacing.md)
                .padding(.top, PGTheme.Spacing.lg)
                .padding(.bottom, PGTheme.Spacing.xxl)
            }
        }
        .navigationTitle("Diagnosis")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var optionButtons: some View {
        VStack(spacing: PGTheme.Spacing.sm) {
            ForEach(DiagnosisCatalog.timings, id: \.self) { timing in
                NavigationLink(value: DiagnosisStep.possibleCodes(query: "\(symptom) \(timing)")) {
                    PGDiagnosisOptionRow(
                        title: timing,
                        isSelected: flowState.selectedTiming == timing
                    )
                }
                .buttonStyle(PGScaleButtonStyle())
                .simultaneousGesture(TapGesture().onEnded {
                    flowState.selectedTiming = timing
                })
            }
            NavigationLink(value: DiagnosisStep.freeEntry) {
                PGDiagnosisFallbackRow(title: "I don't know")
            }
            .buttonStyle(PGScaleButtonStyle())
        }
    }
}

// MARK: - Free-entry shell (inline for entryMode == .code)

/// Screenshot-matching free-entry screen for "Import Repair PDF" CTA.
/// Prompt: "Describe a symptom or enter an OBD code"; CTA: "Find Codes".
private struct FreeEntryShell: View {
    let coordinator: DirectLookupCoordinator
    @State private var queryText = ""
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: PGTheme.Spacing.lg) {
                PGDiagnosisQuestionHeader(text: "Describe a symptom or enter an OBD code")
                queryField
                findCodesLink
            }
            .padding(.horizontal, PGTheme.Spacing.md)
            .padding(.top, PGTheme.Spacing.lg)
            .padding(.bottom, PGTheme.Spacing.xxl)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var queryField: some View {
        TextField("e.g. car shakes when accelerating or P0100", text: $queryText)
            .textInputAutocapitalization(.never)
            .disableAutocorrection(false)
            .font(PGTheme.Font.ctaLabel)
            .foregroundStyle(PGTheme.Color.textPrimary)
            .padding(.horizontal, PGTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                    .fill(PGTheme.Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                            .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                    )
            )
            .focused($focused)
    }

    private var findCodesLink: some View {
        let trimmed = queryText.trimmingCharacters(in: .whitespaces)
        return NavigationLink(value: DiagnosisStep.possibleCodes(query: trimmed)) {
            PGCTAButton(title: "Find Codes", systemImage: "magnifyingglass") { }
        }
        .buttonStyle(.plain)
        .opacity(trimmed.isEmpty ? 0.45 : 1)
        .disabled(trimmed.isEmpty)
    }
}

// MARK: - Free-entry destination view (pushed from fallbacks in Step A and Step B)

/// Same UI as FreeEntryShell but rendered as a NavigationStack destination with its own title bar.
private struct FreeEntryDestView: View {
    let coordinator: DirectLookupCoordinator
    let flowState: DiagnosisFlowState
    @State private var queryText = ""
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            PGScreenBackground()
            ScrollView {
                VStack(spacing: PGTheme.Spacing.lg) {
                    PGDiagnosisQuestionHeader(text: "Describe a symptom or enter an OBD code")
                    queryField
                    findCodesLink
                }
                .padding(.horizontal, PGTheme.Spacing.md)
                .padding(.top, PGTheme.Spacing.lg)
                .padding(.bottom, PGTheme.Spacing.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Diagnosis")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear {
            // Pre-fill from flow state if a symptom was already selected (DHP-002)
            if let existing = flowState.selectedSymptom, queryText.isEmpty {
                queryText = existing
            }
        }
    }

    private var queryField: some View {
        TextField("e.g. car shakes when accelerating or P0100", text: $queryText)
            .textInputAutocapitalization(.never)
            .disableAutocorrection(false)
            .font(PGTheme.Font.ctaLabel)
            .foregroundStyle(PGTheme.Color.textPrimary)
            .padding(.horizontal, PGTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                    .fill(PGTheme.Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                            .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                    )
            )
            .focused($focused)
    }

    private var findCodesLink: some View {
        let trimmed = queryText.trimmingCharacters(in: .whitespaces)
        return NavigationLink(value: DiagnosisStep.possibleCodes(query: trimmed)) {
            PGCTAButton(title: "Find Codes", systemImage: "magnifyingglass") { }
        }
        .buttonStyle(.plain)
        .opacity(trimmed.isEmpty ? 0.45 : 1)
        .disabled(trimmed.isEmpty)
    }
}

// MARK: - Possible Codes results list (pushed destination)

/// Screenshot-matching Possible Codes screen: rows with code, "(Score N)", diagnosis title, chevron.
/// Displays deterministic lookup results from ExistingLookupBridge (coordinator.lookupCandidateCodes).
private struct PossibleCodesView: View {
    let query: String
    let coordinator: DirectLookupCoordinator

    var body: some View {
        ZStack {
            PGScreenBackground()
            Group {
                if coordinator.isBusy {
                    LoadingView(message: "Finding codes…")
                } else if coordinator.candidateCodes.isEmpty {
                    EmptyStateView(
                        title: "No Codes Found",
                        message: "No diagnostic codes match your description.",
                        systemImage: "magnifyingglass",
                        retryAction: nil
                    )
                } else {
                    codeList
                }
            }
        }
        .navigationTitle("Possible Codes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { coordinator.lookupCandidateCodes(forQuery: query) }
    }

    private var codeList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(coordinator.candidateCodes.enumerated()), id: \.element.id) { idx, candidate in
                    NavigationLink(value: DiagnosisStep.codeDetail(code: candidate.code)) {
                        PGCodeRow(
                            code: candidate.code,
                            subtitle: candidate.diagnosisTitle,
                            scoreBadge: "Score \(candidate.score)"
                        )
                    }
                    .buttonStyle(.plain)
                    if idx < coordinator.candidateCodes.count - 1 {
                        PGDivider()
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                    .fill(PGTheme.Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                            .strokeBorder(PGTheme.Color.separator, lineWidth: 0.5)
                    )
            )
            .padding(.horizontal, PGTheme.Spacing.md)
            .padding(.top, PGTheme.Spacing.md)
            .padding(.bottom, PGTheme.Spacing.xxl)
        }
    }
}

// MARK: - Code detail screen (drills into full code info from Possible Codes)

/// Renders the deterministic DiagnosticJoinResult for a code tapped in PossibleCodesView.
/// Reuses existing CodeResultCard without alteration (AI-SC-002, AI-SC-003).
private struct CodeDetailScreen: View {
    let code: String
    let coordinator: DirectLookupCoordinator

    var body: some View {
        ZStack {
            PGScreenBackground()
            Group {
                if coordinator.isBusy {
                    LoadingView(message: "Loading…")
                } else if let join = coordinator.codeJoinResult {
                    ScrollView {
                        CodeResultCard(join: join)
                            .padding(.horizontal, PGTheme.Spacing.md)
                            .padding(.vertical, PGTheme.Spacing.md)
                            .padding(.bottom, PGTheme.Spacing.xxl)
                    }
                } else if let error = coordinator.codeError {
                    EmptyStateView(
                        title: "Code Not Found",
                        message: error,
                        systemImage: "magnifyingglass",
                        retryAction: nil
                    )
                } else {
                    EmptyStateView(
                        title: "Loading…",
                        message: "",
                        systemImage: "doc.text",
                        retryAction: nil
                    )
                }
            }
        }
        .navigationTitle(code)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { coordinator.lookupCodeJoined(code) }
    }
}

// MARK: - Shared local UI helpers (diagnosis-specific)

/// Centred question prompt for diagnosis screens.
private struct PGDiagnosisQuestionHeader: View {
    let text: String
    var body: some View {
        Text(text)
            .font(PGTheme.Font.questionText)
            .foregroundStyle(PGTheme.Color.textPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}

/// Blue option row used inside diagnosis option lists (mirrors PGOptionButton but NavigationLink-safe).
private struct PGDiagnosisOptionRow: View {
    let title: String
    let isSelected: Bool
    var body: some View {
        Text(title)
            .font(PGTheme.Font.optionLabel)
            .foregroundStyle(PGTheme.Color.textPrimary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, PGTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                    .fill(isSelected ? PGTheme.Color.accent : PGTheme.Color.optionBlue)
            )
    }
}

/// Gray fallback row used inside diagnosis option lists (mirrors PGFallbackButton but NavigationLink-safe).
private struct PGDiagnosisFallbackRow: View {
    let title: String
    var body: some View {
        Text(title)
            .font(PGTheme.Font.optionLabel)
            .foregroundStyle(PGTheme.Color.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, PGTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                    .fill(PGTheme.Color.fallbackGray)
                    .overlay(
                        RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                            .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                    )
            )
    }
}



// MARK: - Code result card

/// Renders the deterministic JoinedCodeDetailResult in the dark-theme card style.
/// Does not add, alter, or synthesize any values from the existing coordinator output.
private struct CodeResultCard: View {
    let join: DiagnosticJoinResult

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Code header row
            HStack {
                Text(join.codeRecord.code)
                    .font(PGTheme.Font.codeTitle)
                    .foregroundStyle(PGTheme.Color.textPrimary)
                Spacer()
                Text("OBD Code")
                    .font(PGTheme.Font.badgeLabel)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: PGTheme.Radius.badge)
                            .fill(PGTheme.Color.scoreBadge)
                    )
            }
            .padding(PGTheme.Spacing.md)

            PGDivider()

            // Standardized definition
            Text(join.codeRecord.standardizedDefinition)
                .font(PGTheme.Font.codeSubtitle)
                .foregroundStyle(PGTheme.Color.textSecondary)
                .padding(PGTheme.Spacing.md)

            // System category
            if let system = join.codeRecord.systemCategory {
                PGDivider()
                DetailRow(label: "System", value: system)
            }

            // Related components
            if !join.codeRecord.relatedSystemsOrComponents.isEmpty {
                PGDivider()
                DetailRow(
                    label: "Related Components",
                    value: join.codeRecord.relatedSystemsOrComponents.joined(separator: ", ")
                )
            }

            // Diagnostic reference (supplemental)
            if let ref = join.referenceRecord, let desc = ref.extendedDescription {
                PGDivider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Diagnostic Reference")
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                    Text(desc)
                        .font(PGTheme.Font.codeSubtitle)
                        .foregroundStyle(PGTheme.Color.textPrimary)
                }
                .padding(PGTheme.Spacing.md)
            }

            // Related symptoms (intersection-derived from existing datasets)
            if !join.relatedSymptoms.isEmpty {
                PGDivider()
                VStack(alignment: .leading, spacing: 0) {
                    Text("Related Symptoms (\(join.relatedSymptoms.count))")
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                        .padding(.horizontal, PGTheme.Spacing.md)
                        .padding(.top, PGTheme.Spacing.sm)
                        .padding(.bottom, PGTheme.Spacing.xs)
                    ForEach(Array(join.relatedSymptoms.enumerated()), id: \.element.id) { idx, symptom in
                        if idx > 0 { PGDivider() }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(symptom.symptomLabel)
                                .font(PGTheme.Font.codeSubtitle)
                                .foregroundStyle(PGTheme.Color.textPrimary)
                            if !symptom.mappedSystemsOrComponents.isEmpty {
                                Text(symptom.mappedSystemsOrComponents.joined(separator: ", "))
                                    .font(PGTheme.Font.muted)
                                    .foregroundStyle(PGTheme.Color.textSecondary)
                            }
                        }
                        .padding(.horizontal, PGTheme.Spacing.md)
                        .padding(.vertical, PGTheme.Spacing.xs)
                    }
                }
                .padding(.bottom, PGTheme.Spacing.sm)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                .fill(PGTheme.Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                        .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                )
        )
    }
}

// MARK: - Shared detail row

private struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(PGTheme.Font.muted)
                .foregroundStyle(PGTheme.Color.textSecondary)
            Text(value)
                .font(PGTheme.Font.codeSubtitle)
                .foregroundStyle(PGTheme.Color.textPrimary)
        }
        .padding(PGTheme.Spacing.md)
    }
}


