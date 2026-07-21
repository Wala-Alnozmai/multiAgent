import SwiftUI

struct DiscoveryView: View {
    @ObservedObject private var analysisSessionManager: AnalysisSessionManager
    @StateObject private var viewModel: DiscoveryViewModel
    @ObservedObject private var scanProcessingOrchestrator: ScanProcessingOrchestrator

    @State private var isShowingScanFlow = false

    init(environment: AppEnvironment) {
        self.analysisSessionManager = environment.analysisSessionManager
        self.scanProcessingOrchestrator = environment.scanProcessingOrchestrator
        _viewModel = StateObject(wrappedValue: DiscoveryViewModel(
            searchService: environment.unifiedSearchService,
            referenceDatabaseRepository: environment.referenceDatabaseRepository,
            analysisSessionManager: environment.analysisSessionManager,
            logger: environment.logger
        ))
    }

    var body: some View {
        NavigationStack {
            RefreshScreen(
                title: "NutriCompass",
                subtitle: "Evidence-linked scan, search, and analysis for supplement records. Results remain informational and trace back to local provenance."
            ) {
                RefreshDisclaimerCard(
                    title: "Boundary",
                    message: "NutriCompass helps you inspect local evidence, provenance, and uncertainty. It does not provide prescribing, dosing, or treatment advice."
                )

                RefreshCard {
                    HStack(alignment: .center, spacing: 20) {
                        Button {
                            isShowingScanFlow = true
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [RefreshTheme.accent.opacity(0.95), RefreshTheme.accentSecondary.opacity(0.55)],
                                            center: .center,
                                            startRadius: 8,
                                            endRadius: 90
                                        )
                                    )
                                    .frame(width: 108, height: 108)
                                    .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                                Image(systemName: "camera.viewfinder")
                                    .font(.system(size: 32, weight: .semibold))
                                    .foregroundStyle(Color.black.opacity(0.82))
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open scan flow")

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Scan Label")
                                .font(.system(.title3, design: .rounded, weight: .bold))
                                .foregroundStyle(RefreshTheme.textPrimary)
                            Text("Capture a supplement label, review OCR output, and optionally save it locally or add it to the explicit analysis set.")
                                .font(.footnote)
                                .foregroundStyle(RefreshTheme.textSecondary)
                            if !analysisSessionManager.selectedRecords.isEmpty {
                                RefreshChip(title: "\(analysisSessionManager.selectedRecords.count) in analysis", isSelected: true, isInteractive: false)
                            }
                        }
                    }
                }

                RefreshCard {
                    RefreshSectionHeader(title: "Search", caption: "Personal library and bundled reference records")
                    RefreshSearchField(title: "Search brand, product, or ingredient", text: $viewModel.query) {
                        viewModel.runSearch()
                    }

                    Button("Search Records") {
                        viewModel.runSearch()
                    }
                    .buttonStyle(RefreshPrimaryButtonStyle())
                }

                RefreshCard {
                    RefreshSectionHeader(title: "How It Works")
                    Text("Scan a label, search known records, or assemble an explicit analysis set. Evidence views emphasize local provenance, uncertainty, and source context before any summary text.")
                        .font(.subheadline)
                        .foregroundStyle(RefreshTheme.textSecondary)

                    Button("Open Analysis") {
                    }
                    .buttonStyle(RefreshSecondaryButtonStyle())
                    .disabled(true)

                    Text("Analysis remains available from the Analysis tab so the current information architecture stays intact.")
                        .font(.footnote)
                        .foregroundStyle(RefreshTheme.textMuted)
                }

                if let searchResponse = viewModel.searchResponse {
                    SearchResultsContent(searchResponse: searchResponse, addToAnalysis: viewModel.addToAnalysis)
                } else {
                    FeaturedSupplementsContent(records: viewModel.featuredRecords, addToAnalysis: viewModel.addToAnalysis)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isShowingScanFlow) {
                ScanFlowView(
                    orchestrator: scanProcessingOrchestrator,
                    analysisSessionManager: analysisSessionManager,
                    logger: BoundaryLogger()
                )
            }
        }
    }
}

private struct FeaturedSupplementsContent: View {
    let records: [SupplementRecord]
    let addToAnalysis: (SupplementRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RefreshSectionHeader(title: "Bundled Reference Dataset", caption: "Featured records")
            ForEach(records) { record in
                NavigationLink {
                    SupplementDetailView(record: record, onAddToAnalysis: addToAnalysis)
                } label: {
                    RecordSummaryCard(record: record)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct SearchResultsContent: View {
    let searchResponse: UnifiedSearchResponse
    let addToAnalysis: (SupplementRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RefreshSectionHeader(title: "Search Results", caption: "Grouped by local source")

            SearchResultSection(title: RecordSource.personalLibrary.label, records: searchResponse.personalLibrary, addToAnalysis: addToAnalysis)
            SearchResultSection(title: RecordSource.referenceDatabase.label, records: searchResponse.referenceDatabase, addToAnalysis: addToAnalysis)
        }
    }
}

private struct SearchResultSection: View {
    let title: String
    let records: [SupplementRecord]
    let addToAnalysis: (SupplementRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RefreshSectionHeader(title: title)

            if records.isEmpty {
                RefreshEmptyStateCard(title: "No Matches", message: "No records matched this query in \(title).", systemImage: "magnifyingglass.circle")
            } else {
                ForEach(records) { record in
                    NavigationLink {
                        SupplementDetailView(record: record, onAddToAnalysis: addToAnalysis)
                    } label: {
                        RecordSummaryCard(record: record)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct RecordSummaryCard: View {
    let record: SupplementRecord

    var body: some View {
        RefreshCard {
            HStack {
                Text(record.displayName)
                    .font(.headline)
                    .foregroundStyle(RefreshTheme.textPrimary)
                Spacer()
                Text(record.provenance.source.label)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(record.provenance.source == .personalLibrary ? RefreshTheme.success.opacity(0.15) : RefreshTheme.accent.opacity(0.15), in: Capsule())
                    .foregroundStyle(RefreshTheme.textPrimary)
            }
            Text(record.summary)
                .font(.subheadline)
                .foregroundStyle(RefreshTheme.textSecondary)
        }
    }
}

struct SupplementDetailView: View {
    let record: SupplementRecord
    let onAddToAnalysis: (SupplementRecord) -> Void

    var body: some View {
        RefreshScreen(title: record.productName, subtitle: record.summary) {
            RefreshCard {
                RefreshSectionHeader(title: "Overview", caption: record.provenance.source.label)
                if let brandName = record.brandName {
                    Text("Brand: \(brandName)")
                        .foregroundStyle(RefreshTheme.textSecondary)
                }
                Text(record.summary)
                    .foregroundStyle(RefreshTheme.textSecondary)
            }

            RefreshCard {
                RefreshSectionHeader(title: "Evidence Filters", caption: "Presentation-only placeholders where repository support is unavailable")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        RefreshChip(title: "All domains", isSelected: true, isInteractive: false)
                        RefreshChip(title: "Human studies", isSelected: false, isInteractive: false)
                        RefreshChip(title: "MeSH hierarchy", isSelected: false, isInteractive: false)
                    }
                }
                Text("These controls mirror the target visual structure but remain read-only until backed by current detail-screen behavior.")
                    .font(.footnote)
                    .foregroundStyle(RefreshTheme.textMuted)
            }

            SupplementFactCard(title: "Ingredients", facts: record.ingredients, emptyText: "No ingredient list available.")
            SupplementFactCard(title: "Active Compounds", facts: record.activeCompounds, emptyText: "No active compound list available.")
            SupplementFactCard(title: "Dosage Facts", facts: record.dosageFacts, emptyText: "No dosage facts captured.")

            if let ocrText = record.ocrText {
                RefreshCard {
                    RefreshSectionHeader(title: "Saved OCR Text")
                    Text(ocrText)
                        .font(.footnote.monospaced())
                        .foregroundStyle(RefreshTheme.textSecondary)
                }
            }

            RefreshDisclaimerCard(
                title: "Provenance",
                message: "Adding a record only updates the explicit user-controlled analysis set. Analysis does not run until the user starts it from the Analysis tab."
            )

            Button("Add To Analysis") {
                onAddToAnalysis(record)
            }
            .buttonStyle(RefreshPrimaryButtonStyle())
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SupplementFactCard: View {
    let title: String
    let facts: [IngredientFact]
    let emptyText: String

    var body: some View {
        RefreshCard {
            RefreshSectionHeader(title: title)
            if facts.isEmpty {
                Text(emptyText)
                    .foregroundStyle(RefreshTheme.textSecondary)
            } else {
                ForEach(facts) { fact in
                    HStack(alignment: .top) {
                        Text(fact.name)
                            .foregroundStyle(RefreshTheme.textPrimary)
                        Spacer()
                        Text(fact.amount ?? "")
                            .foregroundStyle(RefreshTheme.textSecondary)
                    }
                    .font(.subheadline)
                }
            }
        }
    }
}
