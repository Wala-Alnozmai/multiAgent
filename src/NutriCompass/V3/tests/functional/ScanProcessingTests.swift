import XCTest
@testable import NutriCompass

@MainActor
final class ScanProcessingTests: NutriCompassTestCase {
    func test_fr001_fr002_fr003_scanReviewDisplaysStructuredExtractionSectionsFromExistingDraftData() {
        let populatedExtraction = StructuredExtractionResult(
            ocrText: "Vitamin D3 1000 IU\nServing Size 1 Softgel\nSoftgel",
            proposedName: "Vitamin D3",
            ingredients: [IngredientFact(name: "Vitamin D3", amount: "1000 IU", role: "ingredient")],
            activeCompounds: [IngredientFact(name: "Vitamin D3", amount: "1000 IU", role: "active compound")],
            dosageFacts: [IngredientFact(name: "Serving Size", amount: "1 Softgel", role: "label fact")],
            formulationDetails: ["Softgel"],
            uncertaintyMarkers: [],
            processingStatus: "completed"
        )

        let populatedSections = ScanReviewExtractedSection.sections(from: populatedExtraction)
        XCTAssertEqual(populatedSections.map(\.title), ["Active Compounds", "Dosage Facts", "Formulation Details"], "The pre-save review should expose only the additional structured field groups when they contain extracted data.")

        guard case .facts(let activeCompounds) = populatedSections[0].content else {
            return XCTFail("The Active Compounds section should render structured ingredient facts.")
        }
        XCTAssertEqual(activeCompounds, populatedExtraction.activeCompounds, "The Active Compounds review section should use the existing draft extraction values without modification.")

        guard case .facts(let dosageFacts) = populatedSections[1].content else {
            return XCTFail("The Dosage Facts section should render structured ingredient facts.")
        }
        XCTAssertEqual(dosageFacts, populatedExtraction.dosageFacts, "The Dosage Facts review section should use the existing draft extraction values without modification.")

        guard case .details(let formulationDetails) = populatedSections[2].content else {
            return XCTFail("The Formulation Details section should render the extracted formulation detail strings.")
        }
        XCTAssertEqual(formulationDetails, populatedExtraction.formulationDetails, "The Formulation Details review section should use the existing draft extraction values without modification.")
    }

    func test_fr004_fr006_scanReviewDoesNotSynthesizeStructuredExtractionSectionsFromOtherDraftContent() {
        let extractionWithoutStructuredFieldGroups = StructuredExtractionResult(
            ocrText: "Vitamin C 500 mg\nSupplement Facts\nVegetable Capsule",
            proposedName: "Vitamin C",
            ingredients: [IngredientFact(name: "Vitamin C", amount: "500 mg", role: "ingredient")],
            activeCompounds: [],
            dosageFacts: [],
            formulationDetails: [],
            uncertaintyMarkers: ["Serving size could not be confirmed from the capture."],
            processingStatus: "completed"
        )

        XCTAssertTrue(ScanReviewExtractedSection.sections(from: extractionWithoutStructuredFieldGroups).isEmpty, "The review should not synthesize active compounds, dosage facts, or formulation details from OCR text, extracted ingredients, or uncertainty markers when those structured fields are empty on the draft.")
    }

    func test_fr007_scanReviewDisplaysOnlyStructuredExtractionGroupsThatContainData() {
        let partiallyPopulatedExtraction = StructuredExtractionResult(
            ocrText: "Magnesium Glycinate\nSupplement Facts\nChelated mineral capsule",
            proposedName: "Magnesium Glycinate",
            ingredients: [IngredientFact(name: "Magnesium", amount: "200 mg", role: "ingredient")],
            activeCompounds: [IngredientFact(name: "Magnesium bisglycinate chelate", amount: "200 mg", role: "active compound")],
            dosageFacts: [],
            formulationDetails: ["Capsule"],
            uncertaintyMarkers: [],
            processingStatus: "completed"
        )

        let sections = ScanReviewExtractedSection.sections(from: partiallyPopulatedExtraction)

        XCTAssertEqual(sections.map(\.title), ["Active Compounds", "Formulation Details"], "The review should preserve current empty-state behavior by omitting only the newly added structured field groups that have no extracted data.")
    }

    func test_fr001_fr014_fr015_processesCapturedPayloadIntoStructuredOCRDraft() async throws {
        let context = TestSupport.makeContext()
        let payload = SampleScanCatalog.makePayload(for: try XCTUnwrap(SampleScanCatalog.samples.first))

        await context.scanProcessingOrchestrator.process(payload: payload)

        let draft = try XCTUnwrap(context.scanProcessingOrchestrator.activeDraft, "Processing a captured payload should produce a review draft.")
        XCTAssertEqual(draft.payload.assetDebugName, payload.assetDebugName, "The review draft should preserve the captured payload metadata.")
        XCTAssertEqual(draft.extraction.processingStatus, "completed", "OCR extraction should finish with a completed processing status.")
        XCTAssertTrue(draft.extraction.ocrText.contains("Vitamin D3"), "OCR output should contain machine-readable text from the captured label.")
        XCTAssertFalse(draft.extraction.ingredients.isEmpty, "Structured extraction should include ingredient facts when the label contains them.")
        XCTAssertFalse(draft.extraction.activeCompounds.isEmpty, "Structured extraction should include active compounds when present in the label text.")
        XCTAssertFalse(draft.extraction.dosageFacts.isEmpty, "Structured extraction should retain dosage and serving facts from the label text.")
        XCTAssertFalse(draft.extraction.formulationDetails.isEmpty, "Structured extraction should retain formulation details such as capsule or softgel.")
    }

    func test_fr007_savedScanRetainsStructuredSupplementFieldsForDisplay() async throws {
        let context = TestSupport.makeContext()
        let payload = SampleScanCatalog.makePayload(for: try XCTUnwrap(SampleScanCatalog.samples.first))

        await context.scanProcessingOrchestrator.process(payload: payload)
        let savedRecord = try context.scanReviewViewModel.saveDraft()

        XCTAssertEqual(savedRecord.provenance.source, .personalLibrary, "Saved scan records should enter the personal library boundary.")
        XCTAssertFalse(savedRecord.ingredients.isEmpty, "Saved scan records should preserve extracted ingredients for later display.")
        XCTAssertFalse(savedRecord.activeCompounds.isEmpty, "Saved scan records should preserve extracted active compounds for later display.")
        XCTAssertFalse(savedRecord.dosageFacts.isEmpty, "Saved scan records should preserve extracted dosage facts for later display.")
        XCTAssertFalse(savedRecord.formulationDetails.isEmpty, "Saved scan records should preserve extracted formulation details for later display.")
        XCTAssertNotNil(savedRecord.ocrText, "Saved scan records should preserve OCR text for later review.")
    }

    func test_fr016_scanCandidateMatchingSearchesAcrossPersonalAndReferenceSources() async throws {
        let context = TestSupport.makeContext()
        let savedUserRecord = TestSupport.makePersonalRecord(
            id: "user-magnesium-match",
            canonicalName: "magnesium glycinate",
            productName: "Magnesium Glycinate",
            summary: "Saved magnesium supplement for unified matching tests."
        )
        try context.personalLibraryRepository.save(record: savedUserRecord, imageData: nil)
        let payload = TestSupport.makePayload(
            title: "Magnesium Match Label",
            seededText: "Magnesium Glycinate\nSupplement Facts\nServing Size 2 Capsules\nMagnesium 200 mg\nChelated mineral capsule"
        )

        await context.scanProcessingOrchestrator.process(payload: payload)

        let response = try XCTUnwrap(context.scanProcessingOrchestrator.activeDraft?.candidateMatches, "Scan review should include candidate matches after extraction.")
        XCTAssertEqual(response.query, "Magnesium Glycinate", "Candidate matching should search using the extracted supplement name when available.")
        XCTAssertTrue(response.personalLibrary.contains(where: { $0.id == savedUserRecord.id }), "Candidate matching should include personal-library records that match the extracted supplement.")
        XCTAssertTrue(response.referenceDatabase.contains(where: { $0.canonicalName == "magnesium glycinate" }), "Candidate matching should include bundled reference records that match the extracted supplement.")
    }
}
