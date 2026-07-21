import XCTest
@testable import NutriCompass

@MainActor
final class AnalysisFlowTests: NutriCompassTestCase {
    func test_fr006_fr018_analysisRunsOnlyAfterExplicitUserSelection() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")

        context.analysisSessionManager.add(record: magnesium)
        context.analysisViewModel.runAnalysis()
        XCTAssertNil(context.analysisViewModel.presentation, "Analysis should remain blocked until the user has explicitly selected at least two supplements.")

        context.analysisSessionManager.add(record: vitaminD)
        context.analysisViewModel.runAnalysis()
        let presentation = try XCTUnwrap(context.analysisViewModel.presentation, "Analysis should run after the user explicitly selects at least two supplements.")
        XCTAssertEqual(Set(presentation.selectedRecords.map(\.id)), Set([magnesium.id, vitaminD.id]), "Analysis output should contain exactly the supplements explicitly selected by the user.")
    }

    func test_fr010_fr011_fr012_mixedSourceComparisonsAreSupported() throws {
        let context = TestSupport.makeContext()
        let personalRecord = TestSupport.makePersonalRecord(
            id: "user-analysis-magnesium",
            canonicalName: "magnesium glycinate",
            productName: "User Magnesium Glycinate"
        )
        try context.personalLibraryRepository.save(record: personalRecord, imageData: nil)
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let iron = try XCTUnwrap(TestSupport.referenceRecord(named: "iron with vitamin c", using: context), "Expected seeded iron reference record.")

        context.analysisSessionManager.add(record: vitaminD)
        context.analysisSessionManager.add(record: iron)
        context.analysisSessionManager.add(record: personalRecord)
        context.analysisViewModel.runAnalysis()

        let presentation = try XCTUnwrap(context.analysisViewModel.presentation, "The analysis flow should support selected sets containing both reference and personal-library supplements.")
        XCTAssertTrue(presentation.selectedRecords.contains(where: { $0.provenance.source == .personalLibrary }), "Mixed-source analysis should preserve personal-library selections.")
        XCTAssertTrue(presentation.selectedRecords.contains(where: { $0.provenance.source == .referenceDatabase }), "Mixed-source analysis should preserve bundled reference selections.")
        XCTAssertEqual(presentation.selectedRecords.count, 3, "Mixed-source comparative analysis should preserve the full explicit selection set across sources.")
    }

    func test_fr008_fr009_fr019_fr020_fr021_fr023_analysisPresentationRemainsEvidenceBasedAndNonPrescriptive() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")

        context.analysisSessionManager.add(record: magnesium)
        context.analysisSessionManager.add(record: vitaminD)
        context.analysisViewModel.runAnalysis()

        let presentation = try XCTUnwrap(context.analysisViewModel.presentation, "Expected an analysis presentation for the selected supplement pair.")
        let finding = try XCTUnwrap(presentation.findings.first, "Expected at least one evidence-backed finding for the selected supplement pair.")
        XCTAssertEqual(finding.evidenceLevel, .moderate, "Analysis should preserve evidence-level distinctions from the evidence dataset.")
        XCTAssertFalse(finding.conflictingFindings.isEmpty, "Analysis should surface conflicting findings from the evidence dataset.")
        XCTAssertFalse(finding.uncertaintyNotes.isEmpty, "Analysis should surface uncertainty markers from the evidence dataset.")
        XCTAssertTrue(presentation.disclaimer.contains("Decision-support only"), "Analysis output should remain explicitly informational rather than prescriptive.")
        XCTAssertTrue(presentation.provenanceFooter.contains("Source labels are preserved"), "Analysis output should preserve provenance messaging for mixed-source auditing.")
    }

    func test_fr003_fr004_fr005_fr006_fr012_fr015_layeredAnalysisUsesStructuredStageOutputsBeforeRetrieval() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [magnesium, vitaminD], createdAt: Date(timeIntervalSince1970: 1_700_000_000))

        let result = context.interactionAnalysisOrchestrator.analyze(request: request)

        XCTAssertFalse(result.normalizedIngredients.isEmpty, "Layered analysis should normalize selected supplement ingredients into explicit structured records before retrieval.")
        XCTAssertTrue(result.normalizedIngredients.allSatisfy { !$0.sourceCandidates.isEmpty && !$0.matchedDSLDIngredientIDs.isEmpty }, "Normalized ingredient records should retain source-candidate contracts and DSLD-backed identifiers.")
        XCTAssertFalse(result.terminologyGrounding.isEmpty, "Layered analysis should ground normalized ingredients through MeSH-backed terminology records before literature retrieval.")
        XCTAssertTrue(result.terminologyGrounding.allSatisfy { grounding in
            result.normalizedIngredients.contains(where: { $0.id == grounding.normalizedIngredientID }) && !grounding.retrievalTerms.isEmpty
        }, "Terminology grounding should reference normalized ingredient IDs and produce explicit retrieval terms rather than consuming raw label text.")
        XCTAssertEqual(result.retrievalBundle.normalizedIngredients, result.normalizedIngredients, "Evidence retrieval should consume the normalized-ingredient stage output directly.")
        XCTAssertEqual(result.retrievalBundle.terminologyGrounding, result.terminologyGrounding, "Evidence retrieval should consume the terminology-grounding stage output directly.")
        XCTAssertFalse(result.retrievalBundle.literatureEvidence.isEmpty, "Literature evidence should only be present after normalization and terminology grounding complete for the active request.")
    }

    func test_fr007_fr008_fr009_fr010_fr011_fr013_fr014_fr016_fr017_fr029_datasetIndicesAndCacheRemainLocalAndRepresentative() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [magnesium, vitaminD], createdAt: Date(timeIntervalSince1970: 1_700_000_000))
        let manifests = context.datasetIngestionLayer.registeredManifests()
        let firstResult = context.interactionAnalysisOrchestrator.analyze(request: request)
        let secondBundle = context.scientificEvidenceIntegrationService.retrieveEvidence(
            for: request,
            normalizedIngredients: firstResult.normalizedIngredients,
            grounding: firstResult.terminologyGrounding
        )

        XCTAssertEqual(Set(manifests.map(\.dataset)), Set(PublicDataset.allCases), "Representative local manifests should be registered for DSLD, PubMed-derived abstracts, MeSH 2026, and FAERS.")
        XCTAssertEqual(manifests.first(where: { $0.dataset == .dsld })?.expectedRecordCount, 64_444, "The DSLD manifest should advertise the expected canonical ingredient scale required by the local index seam.")
        XCTAssertEqual(manifests.first(where: { $0.dataset == .pubMedAbstracts })?.expectedRecordCount, 23_562, "The PubMed-derived manifest should advertise the expected indexed abstract scale required by the local evidence seam.")
        XCTAssertEqual(manifests.first(where: { $0.dataset == .mesh2026 })?.expectedRecordCount, 355_016, "The MeSH manifest should advertise the expected descriptor scale required by the terminology seam.")
        XCTAssertEqual(manifests.first(where: { $0.dataset == .faers })?.expectedRecordCount, 470_000, "The FAERS manifest should advertise the expected adverse-event scale required by the local aggregation seam.")
        XCTAssertTrue(PublicDataset.allCases.allSatisfy { dataset in
            guard let handle = context.sqliteIndexRegistry.handle(for: dataset) else { return false }
            return handle.isAvailableLocally && handle.localIndexPath.contains("ApplicationSupport/NutriCompass/indices/") && handle.localIndexPath.hasSuffix(".sqlite")
        }, "Each dataset should resolve through a local index handle path rather than a remote transport path.")
        XCTAssertEqual(firstResult.retrievalBundle.cacheStatus, "miss", "The first retrieval for a selection set should populate the local evidence cache.")
        XCTAssertEqual(secondBundle.cacheStatus, "miss", "Cached retrieval bundles should preserve the original cache metadata while being reused locally.")
        XCTAssertEqual(secondBundle, firstResult.retrievalBundle, "Repeated retrieval for the same explicit selection should reuse the cached local retrieval bundle without recomputing a different result.")
        XCTAssertFalse(firstResult.retrievalBundle.adverseEventEvidence.isEmpty, "Representative retrieval should include separately aggregated adverse-event evidence when matching FAERS bootstrap records exist.")
        XCTAssertTrue(firstResult.findings.allSatisfy { !$0.provenanceCitations.isEmpty }, "Composed findings should preserve provenance citations for every retrieved evidence item.")
    }
}
