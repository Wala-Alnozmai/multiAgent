import Combine
import Foundation

@MainActor
final class AppEnvironment: ObservableObject {
    let logger: BoundaryLogger
    let localReferenceDataStore: LocalReferenceDataStore
    let localUserDataStore: LocalUserDataStore
    let sqliteIndexRegistry: SQLiteIndexRegistry
    let datasetIngestionLayer: DatasetIngestionAndIndexingLayer
    let provenanceService: SourceProvenanceService
    let dsldIndexRepository: DSLDIndexRepository
    let meshOntologyRepository: MeSHOntologyRepository
    let pubMedAbstractIndexRepository: PubMedAbstractIndexRepository
    let faersIndexRepository: FAERSIndexRepository
    let personalLibraryRepository: PersonalLibraryRepository
    let referenceDatabaseRepository: ReferenceDatabaseRepository
    let unifiedSearchService: UnifiedSearchService
    let analysisSessionManager: AnalysisSessionManager
    let evidenceCache: EvidenceCache
    let ingredientNormalizationStage: IngredientNormalizationStage
    let terminologyGroundingStage: TerminologyGroundingStage
    let supplementAssociationResolver: SupplementAssociationResolver
    let literatureLinkageService: LiteratureLinkageService
    let adverseEventAggregationService: AdverseEventAggregationService
    let scientificEvidenceIntegrationService: ScientificEvidenceIntegrationService
    let evidenceCompositionService: EvidenceCompositionService
    let policyEnforcementService: PolicyEnforcementService
    let interactionAnalysisOrchestrator: InteractionAnalysisOrchestrator
    let evidenceSummaryComposer: EvidenceSummaryComposer
    let extractionService: BaselineOCRExtractionService
    let scanProcessingOrchestrator: ScanProcessingOrchestrator

    init() {
        let logger = BoundaryLogger()
        self.logger = logger
        self.localReferenceDataStore = LocalReferenceDataStore(logger: logger)
        self.localUserDataStore = LocalUserDataStore(logger: logger)
        self.sqliteIndexRegistry = SQLiteIndexRegistry(dataStore: localReferenceDataStore, logger: logger)
        self.datasetIngestionLayer = DatasetIngestionAndIndexingLayer(registry: sqliteIndexRegistry, logger: logger)
        self.provenanceService = SourceProvenanceService(logger: logger)
        self.dsldIndexRepository = DSLDIndexRepository(dataStore: localReferenceDataStore, registry: sqliteIndexRegistry, logger: logger)
        self.meshOntologyRepository = MeSHOntologyRepository(dataStore: localReferenceDataStore, registry: sqliteIndexRegistry, logger: logger)
        self.pubMedAbstractIndexRepository = PubMedAbstractIndexRepository(dataStore: localReferenceDataStore, registry: sqliteIndexRegistry, logger: logger)
        self.faersIndexRepository = FAERSIndexRepository(dataStore: localReferenceDataStore, registry: sqliteIndexRegistry, logger: logger)
        self.personalLibraryRepository = PersonalLibraryRepository(store: localUserDataStore, logger: logger)
        self.referenceDatabaseRepository = ReferenceDatabaseRepository(dataStore: localReferenceDataStore, dsldRepository: dsldIndexRepository, provenanceService: provenanceService, logger: logger)
        self.unifiedSearchService = UnifiedSearchService(personalLibraryRepository: personalLibraryRepository, referenceDatabaseRepository: referenceDatabaseRepository, logger: logger)
        self.analysisSessionManager = AnalysisSessionManager(logger: logger)
        self.evidenceCache = EvidenceCache(logger: logger)
        self.ingredientNormalizationStage = IngredientNormalizationStage(dsldRepository: dsldIndexRepository, dataStore: localReferenceDataStore, logger: logger)
        self.terminologyGroundingStage = TerminologyGroundingStage(meshRepository: meshOntologyRepository, logger: logger)
        self.supplementAssociationResolver = SupplementAssociationResolver(logger: logger)
        self.literatureLinkageService = LiteratureLinkageService(pubMedRepository: pubMedAbstractIndexRepository, provenanceService: provenanceService, logger: logger)
        self.adverseEventAggregationService = AdverseEventAggregationService(faersRepository: faersIndexRepository, provenanceService: provenanceService, logger: logger)
        let retrievalCoordinator = EvidenceRetrievalCoordinator(
            evidenceCache: evidenceCache,
            associationResolver: supplementAssociationResolver,
            literatureService: literatureLinkageService,
            adverseEventService: adverseEventAggregationService,
            datasetLayer: datasetIngestionLayer,
            logger: logger
        )
        self.scientificEvidenceIntegrationService = ScientificEvidenceIntegrationService(retrievalCoordinator: retrievalCoordinator)
        self.evidenceCompositionService = EvidenceCompositionService(logger: logger)
        self.policyEnforcementService = PolicyEnforcementService(logger: logger)
        self.interactionAnalysisOrchestrator = InteractionAnalysisOrchestrator(
            normalizationStage: ingredientNormalizationStage,
            groundingStage: terminologyGroundingStage,
            evidenceService: scientificEvidenceIntegrationService,
            compositionService: evidenceCompositionService,
            policyService: policyEnforcementService,
            logger: logger
        )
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
