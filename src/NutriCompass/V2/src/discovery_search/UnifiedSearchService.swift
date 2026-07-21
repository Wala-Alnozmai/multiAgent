import Foundation

@MainActor
struct UnifiedSearchService {
    private let personalLibraryRepository: PersonalLibraryRepository
    private let referenceDatabaseRepository: ReferenceDatabaseRepository
    private let logger: BoundaryLogger

    init(personalLibraryRepository: PersonalLibraryRepository, referenceDatabaseRepository: ReferenceDatabaseRepository, logger: BoundaryLogger) {
        self.personalLibraryRepository = personalLibraryRepository
        self.referenceDatabaseRepository = referenceDatabaseRepository
        self.logger = logger
    }

    func search(query: String) -> UnifiedSearchResponse {
        logger.log(component: "UnifiedSearchService", event: "search_start", metadata: [
            "query": query
        ])
        let personalLibrary = personalLibraryRepository.search(query: query)
        let referenceDatabase = referenceDatabaseRepository.search(query: query)
        let response = UnifiedSearchResponse(
            query: query,
            personalLibrary: personalLibrary,
            referenceDatabase: referenceDatabase,
            generatedAt: Date()
        )
        logger.log(component: "UnifiedSearchService", event: "search_complete", metadata: [
            "query": query,
            "personalLibraryCount": String(personalLibrary.count),
            "referenceDatabaseCount": String(referenceDatabase.count)
        ])
        return response
    }

    func candidateMatches(for extraction: StructuredExtractionResult) -> UnifiedSearchResponse {
        let terms = [extraction.proposedName] + extraction.ingredients.map(\.name) + extraction.activeCompounds.map(\.name)
        let query = terms.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? extraction.ocrText
        return search(query: query)
    }
}
