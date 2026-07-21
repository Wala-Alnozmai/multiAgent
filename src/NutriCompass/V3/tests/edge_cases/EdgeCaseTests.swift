import Foundation
import XCTest
import SwiftUI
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

    func test_fr001_fr002_fr005_refreshThemeCatalogDefinesSharedNonDefaultPresentationTokens() {
        XCTAssertEqual(RefreshTheme.screenPadding, 20, "The refresh should centralize screen spacing in the shared theme token catalog.")
        XCTAssertEqual(RefreshTheme.cardRadius, 24, "The refresh should centralize card corner treatment in the shared theme token catalog.")
        XCTAssertEqual(RefreshTheme.controlRadius, 18, "The refresh should centralize control corner treatment in the shared theme token catalog.")
        XCTAssertNotEqual(UIColor(RefreshTheme.backgroundTop).cgColor.components, UIColor(RefreshTheme.backgroundBottom).cgColor.components, "The refreshed theme should define a layered background instead of collapsing to a single flat color.")
        XCTAssertNotEqual(UIColor(RefreshTheme.accent).cgColor.components, UIColor(RefreshTheme.textPrimary).cgColor.components, "The refreshed theme should keep accent emphasis visually distinct from primary text.")
    }

    func test_fr003_fr004_fr009_fr010_fr011_fr030_discoveryRefreshPreservesHomeActionsAndBoundaryMessaging() throws {
        let source = try RefreshSourceFixture.contents(of: "src/discovery_search/DiscoveryView.swift")

        XCTAssertTrue(source.contains("title: \"NutriCompass\""), "The refreshed home screen should retain the NutriCompass branded landing title.")
        XCTAssertTrue(source.contains("NutriCompass helps you inspect local evidence, provenance, and uncertainty"), "The refreshed home screen should keep boundary messaging visible in the main layout.")
        XCTAssertTrue(source.contains("Open scan flow"), "The refreshed home screen should preserve direct navigation into the scan flow.")
        XCTAssertTrue(source.contains("Search brand, product, or ingredient"), "The refreshed home screen should preserve a search field that routes into discovery search.")
        XCTAssertTrue(source.contains("Search Records"), "The refreshed home screen should preserve a primary discovery search action.")
        XCTAssertTrue(source.contains("Open Analysis"), "The refreshed home screen should still expose the current analysis destination as part of the instructional card.")
        XCTAssertTrue(source.contains("Analysis remains available from the Analysis tab so the current information architecture stays intact."), "The refreshed home screen should explicitly preserve the existing analysis-tab information architecture.")
    }

    func test_fr005_fr024_fr025_fr030_fr050_libraryRefreshRetainsSearchAndUnsupportedTerminologyPlaceholder() throws {
        let source = try RefreshSourceFixture.contents(of: "src/personal_library/PersonalLibraryView.swift")

        XCTAssertTrue(source.contains("title: \"Library\""), "The refreshed library screen should retain its dedicated library destination.")
        XCTAssertTrue(source.contains("Search saved scans"), "The refreshed library screen should preserve local search over saved scans.")
        XCTAssertTrue(source.contains("Mapping Unavailable In This Surface"), "Unsupported terminology mapping controls should remain explicit disabled placeholders instead of implied functionality.")
        XCTAssertTrue(source.contains("Presentation hook only"), "Unsupported screenshot-driven terminology affordances should be labeled as presentation-only hooks.")
        XCTAssertTrue(source.contains("Saved scan records appear here and remain separate from the bundled reference database."), "The refreshed library empty state should preserve source separation messaging.")
    }

    func test_fr017_fr020_fr021_fr022_fr029_fr030_fr050_detailAndAnalysisRefreshKeepProvenanceAndPlaceholderSignalsVisible() throws {
        let discoverySource = try RefreshSourceFixture.contents(of: "src/discovery_search/DiscoveryView.swift")
        let analysisSource = try RefreshSourceFixture.contents(of: "src/analysis_presentation/AnalysisView.swift")

        XCTAssertTrue(discoverySource.contains("Evidence Filters"), "The detail surface should retain the evidence-filter presentation area from the refresh design.")
        XCTAssertTrue(discoverySource.contains("Presentation-only placeholders where repository support is unavailable"), "Unsupported screenshot-driven detail controls should be labeled as placeholders.")
        XCTAssertTrue(discoverySource.contains("These controls mirror the target visual structure but remain read-only until backed by current detail-screen behavior."), "Unsupported detail controls should explain that they are read-only until backend support exists.")
        XCTAssertTrue(analysisSource.contains("RefreshDisclaimerCard(title: \"Boundary\", message: presentation.disclaimer)"), "The refreshed analysis screen should keep the analysis disclaimer visible when presentation data exists.")
        XCTAssertTrue(analysisSource.contains("RefreshDisclaimerCard(title: \"Provenance\", message: presentation.provenanceFooter)"), "The refreshed analysis screen should keep provenance visible rather than hiding it behind summaries.")
        XCTAssertTrue(analysisSource.contains("title: \"Local Indices\""), "The refreshed analysis screen should preserve visible evidence-source manifests for drill-down context.")
    }

    func test_fr007_fr031_fr045_fr046_scanRefreshKeepsProcessingBoundaryAndRecoveryStatesInSharedVisualLanguage() throws {
        let source = try RefreshSourceFixture.contents(of: "src/scan_processing/ScanFlowView.swift")

        XCTAssertTrue(source.contains("RefreshScreen(title: \"Scan\", subtitle: \"Running local OCR and extraction\")"), "The scan flow should use the shared refresh container while processing.")
        XCTAssertTrue(source.contains("RefreshDisclaimerCard(title: \"Boundary\", message: \"Review and save remain user-controlled."), "The scan review surface should keep visible boundary messaging during refreshed save flows.")
        XCTAssertTrue(source.contains("Save To Personal Library"), "The refreshed scan review should preserve the direct save action.")
        XCTAssertTrue(source.contains("Save And Add To Analysis"), "The refreshed scan review should preserve the save-and-add action for the existing workflow.")
        XCTAssertTrue(source.contains("Capture Another Label"), "The refreshed scan review should preserve the recovery path back to capture.")
    }

    func test_fr005_fr031_fr032_rootTabRefreshPreservesExistingDestinationsWithRefreshedAccentChrome() throws {
        let source = try RefreshSourceFixture.contents(of: "src/app_shell/RootTabView.swift")

        XCTAssertTrue(source.contains("Label(\"Home\", systemImage: \"house.fill\")"), "The refreshed app shell should preserve the Home tab destination.")
        XCTAssertTrue(source.contains("Label(\"Library\", systemImage: \"books.vertical.fill\")"), "The refreshed app shell should preserve the Library tab destination.")
        XCTAssertTrue(source.contains("Label(\"Analysis\", systemImage: \"waveform.path.ecg.text\")"), "The refreshed app shell should preserve the Analysis tab destination.")
        XCTAssertTrue(source.contains(".tint(RefreshTheme.accent)"), "The refreshed tab chrome should route active-state emphasis through the shared theme accent.")
        XCTAssertTrue(source.contains(".toolbarBackground(.visible, for: .tabBar)"), "The refreshed tab bar should keep the tab chrome explicitly visible.")
    }
}

private enum RefreshSourceFixture {
    static func contents(of relativePath: String) throws -> String {
        let workspaceRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let fileURL = workspaceRoot.appendingPathComponent(relativePath)
        return try String(contentsOf: fileURL, encoding: .utf8)
    }
}
