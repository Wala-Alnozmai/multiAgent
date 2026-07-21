import Foundation
import XCTest
@testable import NutriCompass

@MainActor
final class EdgeCaseTests: NutriCompassTestCase {
    func test_fr024_evidenceGapBehaviorAppearsWhenNoBundledMatchExists() throws {
        let context = TestSupport.makeContext()
        let unmatchedFirst = TestSupport.makePersonalRecord(
            id: "user-edge-1",
            canonicalName: "novel mitochondrial blend",
            productName: "Novel Mitochondrial Blend",
            ingredients: [IngredientFact(name: "Mitochondrial Blend X", amount: "300 mg", role: "ingredient")],
            activeCompounds: [IngredientFact(name: "Experimental Cofactor X", amount: "300 mg", role: "active compound")]
        )
        let unmatchedSecond = TestSupport.makePersonalRecord(
            id: "user-edge-2",
            canonicalName: "rare botanical stack",
            productName: "Rare Botanical Stack",
            ingredients: [IngredientFact(name: "Rare Botanical Stack", amount: "180 mg", role: "ingredient")],
            activeCompounds: [IngredientFact(name: "Unindexed Botanical Fraction", amount: "180 mg", role: "active compound")]
        )
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [unmatchedFirst, unmatchedSecond], createdAt: Date(timeIntervalSince1970: 1_700_000_000))

        let result = context.interactionAnalysisOrchestrator.analyze(request: request)

        XCTAssertEqual(result.findings.count, 1, "No-match analysis should collapse to a single explicit evidence-gap finding rather than multiple unsupported conclusions.")
        XCTAssertTrue(result.globalUncertaintyNotes.contains("The app surfaces gaps instead of inferring unsupported conclusions."), "No-match analysis should explicitly state that unsupported conclusions are not inferred.")
    }

    func test_edge_limitedOcrTextProducesUncertaintyMarkers() async {
        let context = TestSupport.makeContext()
        let payload = TestSupport.makePayload(title: "Short OCR", seededText: "Magnesium")

        let extraction = await context.extractionService.extract(from: payload)

        XCTAssertFalse(extraction.uncertaintyMarkers.isEmpty, "Short or incomplete captures should surface uncertainty markers instead of pretending extraction is complete.")
    }

    func test_edge_dhp009_deletingUserLibraryDataRemovesPersistedRecordAndImageWithoutTouchingReferenceData() throws {
        let context = TestSupport.makeContext()
        let record = TestSupport.makePersonalRecord(
            id: "user-delete-target",
            canonicalName: "delete target",
            productName: "Delete Target"
        )
        try context.personalLibraryRepository.save(record: record, imageData: Data("delete-image".utf8))
        let referenceBeforeDelete = try XCTUnwrap(context.referenceDatabaseRepository.lookup(id: "ref-magnesium-glycinate"), "Expected bundled reference data before deletion.")

        try context.personalLibraryRepository.delete(recordID: record.id)
        let reloadedContext = TestSupport.makeContext()
        let appSupportDirectory = try XCTUnwrap(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("NutriCompass", isDirectory: true))
        let deletedImageURL = appSupportDirectory.appendingPathComponent("scan-images", isDirectory: true).appendingPathComponent("\(record.id).jpg")

        XCTAssertNil(reloadedContext.personalLibraryRepository.lookup(id: record.id), "Deleting a personal-library record should remove the persisted user record from local storage.")
        XCTAssertFalse(FileManager.default.fileExists(atPath: deletedImageURL.path), "Deleting a personal-library record should remove the retained local image file.")
        XCTAssertEqual(reloadedContext.referenceDatabaseRepository.lookup(id: referenceBeforeDelete.id)?.id, referenceBeforeDelete.id, "Deleting user-library data must not modify the bundled reference database.")
    }

    func test_edge_emptySearchQueryDoesNotProduceSyntheticResults() {
        let context = TestSupport.makeContext()
        let viewModel = DiscoveryViewModel(
            searchService: context.unifiedSearchService,
            referenceDatabaseRepository: context.referenceDatabaseRepository,
            analysisSessionManager: context.analysisSessionManager,
            logger: context.logger
        )

		viewModel.query = "   "
		viewModel.runSearch()
		XCTAssertNil(viewModel.searchResponse, "An empty search query should not synthesize discovery results.")
    }

    func test_edge_fr027_fr028_localHandlesAndUserStorageStayOnDevice() throws {
        let context = TestSupport.makeContext()
        let record = TestSupport.makePersonalRecord(
            id: "user-local-only",
            canonicalName: "local only magnesium",
            productName: "Local Only Magnesium"
        )

        try context.personalLibraryRepository.save(record: record, imageData: Data("local-image".utf8))
        let appSupportDirectory = try XCTUnwrap(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("NutriCompass", isDirectory: true))
        let imageURL = appSupportDirectory.appendingPathComponent("scan-images", isDirectory: true).appendingPathComponent("\(record.id).jpg")
        let handles = context.sqliteIndexRegistry.allHandles()

        XCTAssertTrue(FileManager.default.fileExists(atPath: imageURL.path), "Saved scan images should remain in the app-managed local storage path.")
        XCTAssertTrue(handles.allSatisfy { handle in
            !handle.localIndexPath.contains("://") && handle.localIndexPath.hasPrefix("ApplicationSupport/NutriCompass/indices/")
        }, "Registered dataset handles should point to local app-managed paths and must not encode network transport URLs.")
    }
}
