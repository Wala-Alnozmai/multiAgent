import SwiftUI

struct PersonalLibraryView: View {
    @ObservedObject private var repository: PersonalLibraryRepository
    @ObservedObject private var analysisSessionManager: AnalysisSessionManager
    private let evidenceCache: EvidenceCache

    @State private var query = ""

    init(environment: AppEnvironment) {
        self.repository = environment.personalLibraryRepository
        self.analysisSessionManager = environment.analysisSessionManager
        self.evidenceCache = environment.evidenceCache
    }

    private var filteredRecords: [SupplementRecord] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return repository.allRecords()
        }
        return repository.search(query: trimmed)
    }

    var body: some View {
        NavigationStack {
            RefreshScreen(title: "Library", subtitle: "Saved local scans, preserved provenance, and explicit selection for later analysis.") {
                RefreshCard {
                    RefreshSectionHeader(title: "Terminology Mapping", caption: "Presentation hook only")
                    Text("Mapped terminology and hierarchy exploration remain bounded by the current evidence and detail flows.")
                        .font(.subheadline)
                        .foregroundStyle(RefreshTheme.textSecondary)
                    Button("Mapping Unavailable In This Surface") {
                    }
                    .buttonStyle(RefreshSecondaryButtonStyle())
                    .disabled(true)
                }

                RefreshCard {
                    RefreshSectionHeader(title: "Search Saved Scans", caption: "Local library only")
                    RefreshSearchField(title: "Search saved scans", text: $query) {
                    }
                }

                if filteredRecords.isEmpty {
                    RefreshEmptyStateCard(title: "No Saved Scans", message: "Saved scan records appear here and remain separate from the bundled reference database.", systemImage: "shippingbox")
                } else {
                    RefreshSectionHeader(title: "Saved Records", caption: "Swipe to delete in the list below")

                    List {
                        ForEach(filteredRecords) { record in
                            NavigationLink {
                                SupplementDetailView(record: record) { selectedRecord in
                                    analysisSessionManager.add(record: selectedRecord)
                                }
                            } label: {
                                RefreshCard {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(record.displayName)
                                            .font(.headline)
                                            .foregroundStyle(RefreshTheme.textPrimary)
                                        Text(record.summary)
                                            .font(.subheadline)
                                            .foregroundStyle(RefreshTheme.textSecondary)
                                    }
                                }
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                            }
                            .listRowSeparator(.hidden)
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 280)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func delete(at offsets: IndexSet) {
        let recordsToDelete = offsets.map { filteredRecords[$0] }
        for record in recordsToDelete {
            do {
                try repository.delete(recordID: record.id)
                evidenceCache.purge(keysContaining: record.id)
            } catch {
            }
        }
    }
}
