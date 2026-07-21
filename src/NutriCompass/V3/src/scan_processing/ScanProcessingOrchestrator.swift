import Combine
import Foundation

@MainActor
final class ScanProcessingOrchestrator: ObservableObject {
    @Published private(set) var activeDraft: ScanReviewDraft?
    @Published private(set) var isProcessing = false
    @Published var errorMessage: String?

    private let extractionService: BaselineOCRExtractionService
    private let searchService: UnifiedSearchService
    private let personalLibraryRepository: PersonalLibraryRepository
    private let provenanceService: SourceProvenanceService
    private let logger: BoundaryLogger

    init(
        extractionService: BaselineOCRExtractionService,
        searchService: UnifiedSearchService,
        personalLibraryRepository: PersonalLibraryRepository,
        provenanceService: SourceProvenanceService,
        logger: BoundaryLogger
    ) {
        self.extractionService = extractionService
        self.searchService = searchService
        self.personalLibraryRepository = personalLibraryRepository
        self.provenanceService = provenanceService
        self.logger = logger
    }

    func process(payload: CapturedLabelPayload) async {
        isProcessing = true
        errorMessage = nil
        logger.log(component: "ScanProcessingOrchestrator", event: "process_start", metadata: [
            "payloadID": payload.id.uuidString,
            "assetDebugName": payload.assetDebugName
        ])

        let extraction = await extractionService.extract(from: payload)
        let candidateMatches = searchService.candidateMatches(for: extraction)

        activeDraft = ScanReviewDraft(
            id: UUID().uuidString,
            payload: payload,
            extraction: extraction,
            candidateMatches: candidateMatches
        )
        isProcessing = false

        logger.log(component: "ScanProcessingOrchestrator", event: "process_complete", metadata: [
            "draftID": activeDraft?.id ?? "missing",
            "candidateCount": String(candidateMatches.totalCount)
        ])
    }

    func reset() {
        activeDraft = nil
        isProcessing = false
        errorMessage = nil
    }

    func saveActiveDraft() throws -> SupplementRecord {
        guard let draft = activeDraft else {
            throw CocoaError(.coderInvalidValue)
        }

        let recordID = "user-\(UUID().uuidString)"
        let record = makeSupplementRecord(from: draft, recordID: recordID)
        try personalLibraryRepository.save(record: record, imageData: draft.payload.imageData)
        guard let saved = personalLibraryRepository.lookup(id: recordID) else {
            return record
        }
        logger.log(component: "ScanProcessingOrchestrator", event: "save_complete", metadata: [
            "recordID": saved.id
        ])
        return saved
    }

    private func makeSupplementRecord(from draft: ScanReviewDraft, recordID: String) -> SupplementRecord {
        let name = draft.extraction.proposedName.isEmpty ? "Scanned Supplement" : draft.extraction.proposedName
        return SupplementRecord(
            id: recordID,
            canonicalName: name.lowercased(),
            productName: name,
            brandName: nil,
            summary: "User-scanned supplement extracted from a local OCR baseline.",
            ingredients: draft.extraction.ingredients,
            activeCompounds: draft.extraction.activeCompounds,
            dosageFacts: draft.extraction.dosageFacts,
            formulationDetails: draft.extraction.formulationDetails,
            ocrText: draft.extraction.ocrText,
            provenance: provenanceService.makeProvenance(source: .personalLibrary, recordID: recordID, annotations: ["scan_saved_locally"]),
            scanMetadata: ScanMetadata(
                capturedAt: draft.payload.capturedAt,
                assetDebugName: draft.payload.assetDebugName,
                retainedImageFilename: nil
            )
        )
    }
}
