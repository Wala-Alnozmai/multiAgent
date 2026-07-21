import SwiftUI

struct ScanReviewExtractedSection: Identifiable, Equatable {
    enum Content: Equatable {
        case facts([IngredientFact])
        case details([String])
    }

    let title: String
    let content: Content

    var id: String {
        title
    }

    static func sections(from extraction: StructuredExtractionResult) -> [ScanReviewExtractedSection] {
        var sections: [ScanReviewExtractedSection] = []

        if !extraction.activeCompounds.isEmpty {
            sections.append(
                ScanReviewExtractedSection(
                    title: "Active Compounds",
                    content: .facts(extraction.activeCompounds)
                )
            )
        }

        if !extraction.dosageFacts.isEmpty {
            sections.append(
                ScanReviewExtractedSection(
                    title: "Dosage Facts",
                    content: .facts(extraction.dosageFacts)
                )
            )
        }

        if !extraction.formulationDetails.isEmpty {
            sections.append(
                ScanReviewExtractedSection(
                    title: "Formulation Details",
                    content: .details(extraction.formulationDetails)
                )
            )
        }

        return sections
    }
}

struct ScanFlowView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var orchestrator: ScanProcessingOrchestrator
    @StateObject private var reviewViewModel: ScanReviewViewModel

    init(orchestrator: ScanProcessingOrchestrator, analysisSessionManager: AnalysisSessionManager, logger: BoundaryLogger) {
        self.orchestrator = orchestrator
        _reviewViewModel = StateObject(wrappedValue: ScanReviewViewModel(scanProcessingOrchestrator: orchestrator, analysisSessionManager: analysisSessionManager, logger: logger))
    }

    var body: some View {
        NavigationStack {
            Group {
                if orchestrator.isProcessing {
                    RefreshScreen(title: "Scan", subtitle: "Running local OCR and extraction") {
                        RefreshCard {
                            ProgressView()
                                .tint(RefreshTheme.accent)
                            Text("Running local OCR and extraction")
                                .foregroundStyle(RefreshTheme.textSecondary)
                        }
                    }
                } else if let draft = orchestrator.activeDraft {
                    ScanReviewView(draft: draft, viewModel: reviewViewModel) {
                        orchestrator.reset()
                    } onFinished: {
                        orchestrator.reset()
                        dismiss()
                    }
                } else {
                    CameraCaptureView { payload in
                        Task {
                            await orchestrator.process(payload: payload)
                        }
                    }
                }
            }
            .navigationTitle("Scan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        orchestrator.reset()
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct ScanReviewView: View {
    let draft: ScanReviewDraft
    @ObservedObject var viewModel: ScanReviewViewModel
    let onBack: () -> Void
    let onFinished: () -> Void

    @State private var statusMessage: String?

    var body: some View {
        RefreshScreen(title: draft.extraction.proposedName, subtitle: "Review OCR output, extraction uncertainty, and local candidate matches before saving.") {
            if !draft.extraction.uncertaintyMarkers.isEmpty {
                SectionCard(title: "Extraction Uncertainty") {
                    ForEach(draft.extraction.uncertaintyMarkers, id: \.self) { marker in
                        Text(marker)
                            .font(.subheadline)
                            .foregroundStyle(RefreshTheme.textSecondary)
                    }
                }
            }

            SectionCard(title: "OCR Text") {
                Text(draft.extraction.ocrText)
                    .font(.footnote.monospaced())
                    .foregroundStyle(RefreshTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            SectionCard(title: "Extracted Ingredients") {
                if draft.extraction.ingredients.isEmpty {
                    Text("No structured ingredients extracted in the baseline pass.")
                        .foregroundStyle(RefreshTheme.textSecondary)
                } else {
                    ForEach(draft.extraction.ingredients) { fact in
                        FactRow(fact: fact)
                    }
                }
            }

            ForEach(ScanReviewExtractedSection.sections(from: draft.extraction)) { section in
                SectionCard(title: section.title) {
                    switch section.content {
                    case .facts(let facts):
                        ForEach(facts) { fact in
                            FactRow(fact: fact)
                        }
                    case .details(let details):
                        ForEach(details, id: \.self) { detail in
                            Text(detail)
                                .font(.subheadline)
                                .foregroundStyle(RefreshTheme.textSecondary)
                        }
                    }
                }
            }

            SectionCard(title: "Candidate Matches") {
                if draft.candidateMatches.totalCount == 0 {
                    Text("No candidate matches were found in the personal library or reference database.")
                        .foregroundStyle(RefreshTheme.textSecondary)
                } else {
                    SearchSectionView(title: RecordSource.personalLibrary.label, records: draft.candidateMatches.personalLibrary)
                    SearchSectionView(title: RecordSource.referenceDatabase.label, records: draft.candidateMatches.referenceDatabase)
                }
            }

            RefreshDisclaimerCard(title: "Boundary", message: "Review and save remain user-controlled. This screen does not auto-save, auto-analyze, or infer unsupported recommendations.")

            if let statusMessage {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundStyle(RefreshTheme.textSecondary)
            }

            Button("Save To Personal Library") {
                do {
                    _ = try viewModel.saveDraft()
                    statusMessage = "Saved locally to the personal library."
                    onFinished()
                } catch {
                    statusMessage = error.localizedDescription
                }
            }
            .buttonStyle(RefreshPrimaryButtonStyle())

            Button("Save And Add To Analysis") {
                do {
                    _ = try viewModel.saveDraftAndAddToAnalysis()
                    statusMessage = "Saved locally and added to the explicit analysis set."
                    onFinished()
                } catch {
                    statusMessage = error.localizedDescription
                }
            }
            .buttonStyle(RefreshSecondaryButtonStyle())

            Button("Capture Another Label", action: onBack)
                .buttonStyle(RefreshSecondaryButtonStyle())
        }
    }
}

private struct FactRow: View {
    let fact: IngredientFact

    var body: some View {
        HStack(alignment: .top) {
            Text(fact.name)
                .foregroundStyle(RefreshTheme.textPrimary)
            Spacer()
            if let amount = fact.amount {
                Text(amount)
                    .foregroundStyle(RefreshTheme.textSecondary)
            }
        }
    }
}

private struct SearchSectionView: View {
    let title: String
    let records: [SupplementRecord]

    var body: some View {
        if !records.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(RefreshTheme.textPrimary)
                ForEach(records) { record in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(record.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RefreshTheme.textPrimary)
                        Text(record.summary)
                            .font(.footnote)
                            .foregroundStyle(RefreshTheme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

private struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        RefreshCard {
            Text(title)
                .font(.headline)
                .foregroundStyle(RefreshTheme.textPrimary)
            content
        }
    }
}
