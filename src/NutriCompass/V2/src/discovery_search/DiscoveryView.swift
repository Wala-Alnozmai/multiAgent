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
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("NutriCompass")
                            .font(.largeTitle.bold())
                        Text("Search your personal library and the bundled reference database, scan supplement labels, and assemble an explicit analysis set.")
                            .foregroundStyle(.secondary)

                        HStack {
                            TextField("Search brand, product, or ingredient", text: $viewModel.query)
                                .textFieldStyle(.roundedBorder)
                            Button("Search") {
                                viewModel.runSearch()
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        Button("Open Scan Flow") {
                            isShowingScanFlow = true
                        }
                        .buttonStyle(.bordered)

                        if !analysisSessionManager.selectedRecords.isEmpty {
                            Text("Analysis set: \(analysisSessionManager.selectedRecords.count) selected")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let searchResponse = viewModel.searchResponse {
                        SearchResultsContent(searchResponse: searchResponse, addToAnalysis: viewModel.addToAnalysis)
                    } else {
                        FeaturedSupplementsContent(records: viewModel.featuredRecords, addToAnalysis: viewModel.addToAnalysis)
                    }
                }
                .padding()
            }
            .navigationTitle("Home")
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
            Text("Bundled Reference Dataset")
                .font(.headline)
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
            Text("Search Results")
                .font(.headline)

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
            Text(title)
                .font(.headline)

            if records.isEmpty {
                Text("No matches in this source.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.displayName)
                    .font(.headline)
                Spacer()
                Text(record.provenance.source.label)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(record.provenance.source == .personalLibrary ? Color.green.opacity(0.15) : Color.blue.opacity(0.15), in: Capsule())
            }
            Text(record.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SupplementDetailView: View {
    let record: SupplementRecord
    let onAddToAnalysis: (SupplementRecord) -> Void

    var body: some View {
        List {
            Section("Overview") {
                LabeledContent("Source", value: record.provenance.source.label)
                if let brandName = record.brandName {
                    LabeledContent("Brand", value: brandName)
                }
                Text(record.summary)
            }

            Section("Ingredients") {
                if record.ingredients.isEmpty {
                    Text("No ingredient list available.")
                } else {
                    ForEach(record.ingredients) { fact in
                        HStack {
                            Text(fact.name)
                            Spacer()
                            Text(fact.amount ?? "")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Active Compounds") {
                if record.activeCompounds.isEmpty {
                    Text("No active compound list available.")
                } else {
                    ForEach(record.activeCompounds) { fact in
                        HStack {
                            Text(fact.name)
                            Spacer()
                            Text(fact.amount ?? "")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Dosage Facts") {
                if record.dosageFacts.isEmpty {
                    Text("No dosage facts captured.")
                } else {
                    ForEach(record.dosageFacts) { fact in
                        HStack {
                            Text(fact.name)
                            Spacer()
                            Text(fact.amount ?? "")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if let ocrText = record.ocrText {
                Section("Saved OCR Text") {
                    Text(ocrText)
                        .font(.footnote.monospaced())
                }
            }

            Section {
                Button("Add To Analysis") {
                    onAddToAnalysis(record)
                }
            } footer: {
                Text("Adding a record only updates the explicit user-controlled analysis set. Analysis does not run until the user starts it from the Analysis tab.")
            }
        }
        .navigationTitle(record.productName)
        .navigationBarTitleDisplayMode(.inline)
    }
}
