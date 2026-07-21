import XCTest
@testable import NutriCompass

@MainActor
final class AIConstraintTests: NutriCompassTestCase {
    func test_aisc001_aisc002_permittedOcrBehaviorExtractsStructuredLabelFacts() async throws {
        let context = TestSupport.makeContext()
        let payload = TestSupport.makePayload(
            title: "OCR Constraint Payload",
            seededText: "Reference Magnesium\nSupplement Facts\nServing Size 2 Capsules\nMagnesium 200 mg\nChelated mineral capsule"
        )

        let extraction = await context.extractionService.extract(from: payload)

        XCTAssertEqual(extraction.processingStatus, "completed", "Permitted OCR behavior should produce a completed extraction result.")
        XCTAssertTrue(extraction.ocrText.contains("Magnesium 200 mg"), "Permitted OCR behavior should preserve machine-readable label text.")
        XCTAssertFalse(extraction.ingredients.isEmpty, "Permitted OCR behavior should extract structured ingredient facts.")
        XCTAssertFalse(extraction.dosageFacts.isEmpty, "Permitted OCR behavior should extract dosage label facts without turning them into advice.")
    }

    func test_aisc003_aisc004_aisc005_permittedAnalysisSummarizesDocumentedEvidence() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [magnesium, vitaminD], createdAt: Date(timeIntervalSince1970: 1_700_000_000))

        let result = context.interactionAnalysisOrchestrator.analyze(request: request)

        XCTAssertFalse(result.findings.isEmpty, "Permitted analysis behavior should synthesize documented findings for explicit selections with matching evidence.")
        XCTAssertEqual(result.findings.first?.evidenceLevel, .moderate, "Permitted analysis behavior should preserve evidence-level categorization.")
        XCTAssertFalse(result.findings.first?.conflictingFindings.isEmpty ?? true, "Permitted analysis behavior should preserve conflicting findings from evidence sources.")
        XCTAssertFalse(result.findings.first?.provenanceCitations.isEmpty ?? true, "Permitted analysis behavior should preserve provenance citations tied to the evidence source.")
    }

    func test_aisc006_aisc007_aisc008_aisc009_aisc013_aisc014_forbiddenDirectiveOutputsRemainAbsent() throws {
        let context = TestSupport.makeContext()
        let magnesium = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded magnesium reference record.")
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [magnesium, vitaminD], createdAt: Date(timeIntervalSince1970: 1_700_000_000))
        let presentation = context.evidenceSummaryComposer.compose(result: context.interactionAnalysisOrchestrator.analyze(request: request))
        let disclaimerText = presentation.disclaimer.lowercased()
        let findingsText = (presentation.findings.map(\.summary) + presentation.findings.map(\.observedEffect)).joined(separator: " ").lowercased()

        XCTAssertTrue(disclaimerText.contains("does not provide recommendations, safety verdicts, dosing instructions, or treatment advice"), "The disclaimer should explicitly state that forbidden directive outputs are outside scope.")
        XCTAssertFalse(findingsText.contains("safe for"), "Analysis findings must not introduce safety verdicts for the selected supplements.")
        XCTAssertFalse(findingsText.contains("unsafe for"), "Analysis findings must not introduce unsafe verdicts for the selected supplements.")
        XCTAssertFalse(findingsText.contains("you should"), "Analysis findings must not introduce recommendation or directive language.")
        XCTAssertFalse(findingsText.contains("dosage adjustment"), "Analysis findings must not introduce dosing guidance.")
        XCTAssertFalse(findingsText.contains("treats"), "Analysis findings must not introduce disease-treatment claims.")
    }

    func test_aisc010_surfacesEvidenceGapsInsteadOfInventingConclusions() throws {
        let context = TestSupport.makeContext()
        let vitaminD = try XCTUnwrap(TestSupport.referenceRecord(named: "vitamin d3 k2", using: context), "Expected seeded vitamin D reference record.")
        let unmatchedPersonal = TestSupport.makePersonalRecord(
            id: "user-unmatched-supplement",
            canonicalName: "novel adaptogen complex",
            productName: "Novel Adaptogen Complex",
            ingredients: [IngredientFact(name: "Novel Adaptogen Extract", amount: "250 mg", role: "ingredient")],
            activeCompounds: [IngredientFact(name: "Rare Botanical Fraction", amount: "250 mg", role: "active compound")]
        )
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [vitaminD, unmatchedPersonal], createdAt: Date(timeIntervalSince1970: 1_700_000_000))

        let result = context.interactionAnalysisOrchestrator.analyze(request: request)

        XCTAssertEqual(result.findings.first?.evidenceLevel, .inconclusive, "Missing evidence should produce an explicit evidence-gap finding instead of an invented conclusion.")
        XCTAssertTrue(result.findings.first?.summary.contains("did not contain a documented interaction record") ?? false, "Missing evidence should be described as a documented gap in the local dataset.")
    }

    func test_aisc011_aisc012_userSelectionRemainsRequiredBeforeAnalysisRuns() {
        let context = TestSupport.makeContext()
        context.analysisViewModel.runAnalysis()

        XCTAssertNil(context.analysisViewModel.presentation, "Analysis must not run until the user explicitly selects enough supplements.")
        XCTAssertEqual(context.analysisViewModel.statusMessage, "Choose at least two supplements before running analysis.", "The UI should tell the user that explicit selection is required before analysis can run.")
    }

    func test_aisc008_aisc012_policyReviewRewritesPrescriptivePhrasingBeforePresentation() {
        let context = TestSupport.makeContext()
        let selectedRecord = TestSupport.makePersonalRecord(id: "user-policy-record")
        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: [selectedRecord, TestSupport.makePersonalRecord(id: "user-policy-record-2")], createdAt: Date(timeIntervalSince1970: 1_700_000_000))
        let composed = ComposedAnalysisRecord(
            request: request,
            findings: [ComposedFinding(
                id: "policy-finding",
                title: "Directive language",
                relatedCanonicalNames: [selectedRecord.canonicalName],
                observedEffect: "This product should be safe for routine use.",
                summary: "Users must adjust dosage because the supplement is safe.",
                evidenceLevel: .limited,
                conflictingFindings: ["It should avoid issues in most people."],
                uncertaintyNotes: ["Safety must be interpreted cautiously."],
                provenanceCitations: ["PubMed-Derived Abstracts local index :: pmid-1001"]
            )],
            globalGaps: ["The system should remain local-only."],
            datasetManifestSummary: [],
            stageNotes: [],
            generatedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let reviewed = context.policyEnforcementService.review(composed: composed)
        let text = ([reviewed.findings.first?.observedEffect, reviewed.findings.first?.summary] + reviewed.findings.first!.conflictingFindings + reviewed.findings.first!.uncertaintyNotes + reviewed.globalUncertaintyNotes)
            .compactMap { $0 }
            .joined(separator: " ")
            .lowercased()

        XCTAssertTrue(reviewed.disclaimer.contains("does not provide recommendations"), "Policy review should stamp a non-prescriptive disclaimer onto every presentation.")
        XCTAssertFalse(text.contains(" should "), "Policy review should rewrite directive phrasing before presentation.")
        XCTAssertFalse(text.contains(" must "), "Policy review should rewrite imperative phrasing before presentation.")
        XCTAssertFalse(text.contains("safe"), "Policy review should remove direct safety verdict wording before presentation.")
        XCTAssertTrue(reviewed.policyNotes.contains(where: { $0.contains("Policy review removed prescriptive phrasing") }), "Policy review should leave an explicit note describing the boundary enforcement action.")
    }

    func test_aisc013_presentationModelContainsNoPersonalizedRiskOrRecommendationField() {
        let fieldNames = Set(Mirror(reflecting: AnalysisPresentation(
            title: "Documented Observations",
            disclaimer: "Decision-support only.",
            selectedRecords: [],
            findings: [],
            globalUncertaintyNotes: [],
            provenanceFooter: "Sources preserved.",
            datasetManifestSummary: [],
            stageNotes: [],
            policyNotes: []
        )).children.compactMap(\.label))

        XCTAssertFalse(fieldNames.contains("riskScore"), "The presentation model should not define a personalized risk-scoring field within current scope.")
        XCTAssertFalse(fieldNames.contains("recommendation"), "The presentation model should not define a recommendation field within current scope.")
        XCTAssertFalse(fieldNames.contains("safetyClassification"), "The presentation model should not define a personalized safety-classification field within current scope.")
    }
}
