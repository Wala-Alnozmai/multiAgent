import Combine
import Foundation

@MainActor
final class AppEnvironment: ObservableObject {
    let logger: BoundaryLogger
    let localReferenceDataStore: LocalReferenceDataStore
    let localUserDataStore: LocalUserDataStore
    let provenanceService: SourceProvenanceService
    let personalLibraryRepository: PersonalLibraryRepository
    let referenceDatabaseRepository: ReferenceDatabaseRepository
    let unifiedSearchService: UnifiedSearchService
    let analysisSessionManager: AnalysisSessionManager
    let evidenceCache: EvidenceCache
    let scientificEvidenceIntegrationService: ScientificEvidenceIntegrationService
    let interactionAnalysisOrchestrator: InteractionAnalysisOrchestrator
    let evidenceSummaryComposer: EvidenceSummaryComposer
    let extractionService: BaselineOCRExtractionService
    let scanProcessingOrchestrator: ScanProcessingOrchestrator

    init() {
        let logger = BoundaryLogger()
        self.logger = logger
        self.localReferenceDataStore = LocalReferenceDataStore(logger: logger)
        self.localUserDataStore = LocalUserDataStore(logger: logger)
        self.provenanceService = SourceProvenanceService(logger: logger)
        self.personalLibraryRepository = PersonalLibraryRepository(store: localUserDataStore, logger: logger)
        self.referenceDatabaseRepository = ReferenceDatabaseRepository(dataStore: localReferenceDataStore, provenanceService: provenanceService, logger: logger)
        self.unifiedSearchService = UnifiedSearchService(personalLibraryRepository: personalLibraryRepository, referenceDatabaseRepository: referenceDatabaseRepository, logger: logger)
        self.analysisSessionManager = AnalysisSessionManager(logger: logger)
        self.evidenceCache = EvidenceCache(logger: logger)
        self.scientificEvidenceIntegrationService = ScientificEvidenceIntegrationService(referenceStore: localReferenceDataStore, evidenceCache: evidenceCache, logger: logger)
        self.interactionAnalysisOrchestrator = InteractionAnalysisOrchestrator(evidenceService: scientificEvidenceIntegrationService, logger: logger)
        self.evidenceSummaryComposer = EvidenceSummaryComposer(logger: logger)
        self.extractionService = BaselineOCRExtractionService(logger: logger)
        self.scanProcessingOrchestrator = ScanProcessingOrchestrator(
            extractionService: extractionService,
            searchService: unifiedSearchService,
            personalLibraryRepository: personalLibraryRepository,
            provenanceService: provenanceService,
            logger: logger
        )
        logger.log(component: "AppShellAndNavigationCoordinator", event: "environment_initialized")
    }
}
