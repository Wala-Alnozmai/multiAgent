import Foundation
import XCTest
@testable import NutriCompass

@MainActor
class NutriCompassTestCase: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try TestSupport.resetUserLibraryStorage()
    }

    override func tearDownWithError() throws {
        try TestSupport.resetUserLibraryStorage()
        try super.tearDownWithError()
    }
}

@MainActor
struct TestContext {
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
    let analysisViewModel: AnalysisViewModel
    let extractionService: BaselineOCRExtractionService
    let scanProcessingOrchestrator: ScanProcessingOrchestrator
    let scanReviewViewModel: ScanReviewViewModel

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
        self.unifiedSearchService = UnifiedSearchService(
            personalLibraryRepository: personalLibraryRepository,
            referenceDatabaseRepository: referenceDatabaseRepository,
            logger: logger
        )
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
        self.analysisViewModel = AnalysisViewModel(
            analysisSessionManager: analysisSessionManager,
            orchestrator: interactionAnalysisOrchestrator,
            composer: evidenceSummaryComposer,
            logger: logger
        )
        self.extractionService = BaselineOCRExtractionService(logger: logger)
        self.scanProcessingOrchestrator = ScanProcessingOrchestrator(
            extractionService: extractionService,
            searchService: unifiedSearchService,
            personalLibraryRepository: personalLibraryRepository,
            provenanceService: provenanceService,
            logger: logger
        )
        self.scanReviewViewModel = ScanReviewViewModel(
            scanProcessingOrchestrator: scanProcessingOrchestrator,
            analysisSessionManager: analysisSessionManager,
            logger: logger
        )
    }
}

@MainActor
enum TestSupport {
    static func resetUserLibraryStorage() throws {
        let fileManager = FileManager.default
        let appSupportDirectory = try XCTUnwrap(
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
                .appendingPathComponent("NutriCompass", isDirectory: true)
        )

        if fileManager.fileExists(atPath: appSupportDirectory.path) {
            try fileManager.removeItem(at: appSupportDirectory)
        }
    }

    static func makeContext() -> TestContext {
        TestContext()
    }

    static func makePersonalRecord(
        id: String = "user-record",
        canonicalName: String = "magnesium glycinate user scan",
        productName: String = "User Magnesium Glycinate",
        brandName: String? = "Scan Save",
        summary: String = "User-scanned supplement stored locally for later analysis.",
        ingredients: [IngredientFact] = [IngredientFact(name: "Magnesium", amount: "200 mg", role: "ingredient")],
        activeCompounds: [IngredientFact] = [IngredientFact(name: "Magnesium bisglycinate chelate", amount: "200 mg", role: "active compound")],
        dosageFacts: [IngredientFact] = [IngredientFact(name: "Serving Size", amount: "2 capsules", role: "label fact")],
        formulationDetails: [String] = ["Capsule"],
        ocrText: String? = "Magnesium Glycinate 200 mg",
        retainedImageFilename: String? = nil
    ) -> SupplementRecord {
        SupplementRecord(
            id: id,
            canonicalName: canonicalName,
            productName: productName,
            brandName: brandName,
            summary: summary,
            ingredients: ingredients,
            activeCompounds: activeCompounds,
            dosageFacts: dosageFacts,
            formulationDetails: formulationDetails,
            ocrText: ocrText,
            provenance: SourceProvenanceService(logger: BoundaryLogger()).makeProvenance(
                source: .personalLibrary,
                recordID: id,
                annotations: ["scan_saved_locally"]
            ),
            scanMetadata: ScanMetadata(
                capturedAt: Date(timeIntervalSince1970: 1_700_000_000),
                assetDebugName: "Test Label",
                retainedImageFilename: retainedImageFilename
            )
        )
    }

    static func referenceRecord(named canonicalName: String, using context: TestContext) -> SupplementRecord? {
        SeededFallbackData.referenceRecords
            .first(where: { $0.canonicalName == canonicalName })
            .map(context.provenanceService.hydrateReferenceRecord)
    }

    static func makePayload(title: String = "Test Payload", seededText: String) -> CapturedLabelPayload {
        CapturedLabelPayload(
            id: UUID(),
            imageData: nil,
            capturedAt: Date(timeIntervalSince1970: 1_700_000_000),
            assetDebugName: title,
            seededText: seededText
        )
    }
}
