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
}
