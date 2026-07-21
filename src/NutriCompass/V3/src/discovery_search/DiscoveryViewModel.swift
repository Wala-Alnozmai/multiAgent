import Combine
import Foundation

@MainActor
final class DiscoveryViewModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var searchResponse: UnifiedSearchResponse?
    @Published private(set) var featuredRecords: [SupplementRecord] = []

    private let searchService: UnifiedSearchService
    private let referenceDatabaseRepository: ReferenceDatabaseRepository
    private let analysisSessionManager: AnalysisSessionManager
    private let logger: BoundaryLogger

    init(searchService: UnifiedSearchService, referenceDatabaseRepository: ReferenceDatabaseRepository, analysisSessionManager: AnalysisSessionManager, logger: BoundaryLogger) {
        self.searchService = searchService
        self.referenceDatabaseRepository = referenceDatabaseRepository
        self.analysisSessionManager = analysisSessionManager
        self.logger = logger
        self.featuredRecords = referenceDatabaseRepository.featuredRecords()
    }

    func runSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResponse = nil
            return
        }
        searchResponse = searchService.search(query: trimmed)
        logger.log(component: "DiscoveryAndSearchPresentationLayer", event: "run_search", metadata: [
            "query": trimmed,
            "resultCount": String(searchResponse?.totalCount ?? 0)
        ])
    }

    func addToAnalysis(_ record: SupplementRecord) {
        analysisSessionManager.add(record: record)
        logger.log(component: "DiscoveryAndSearchPresentationLayer", event: "add_to_analysis", metadata: [
            "recordID": record.id,
            "source": record.provenance.source.rawValue
        ])
    }
}
