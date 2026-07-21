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
            List {
                Section {
                    TextField("Search saved scans", text: $query)
                }

                if filteredRecords.isEmpty {
                    ContentUnavailableView("No Saved Scans", systemImage: "shippingbox", description: Text("Saved scan records appear here and remain separate from the bundled reference database."))
                } else {
                    ForEach(filteredRecords) { record in
                        NavigationLink {
                            SupplementDetailView(record: record) { selectedRecord in
                                analysisSessionManager.add(record: selectedRecord)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(record.displayName)
                                    .font(.headline)
                                Text(record.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
            .navigationTitle("Library")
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
