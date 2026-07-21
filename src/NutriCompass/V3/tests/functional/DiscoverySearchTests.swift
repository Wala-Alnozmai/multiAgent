import XCTest
@testable import NutriCompass

@MainActor
final class DiscoverySearchTests: NutriCompassTestCase {
    func test_fr002_fr003_fr004_fr005_unifiedSearchMergesReferenceAndPersonalResultsWithSourceLabels() throws {
        let context = TestSupport.makeContext()
        let personalRecord = TestSupport.makePersonalRecord(
            id: "user-magnesium-search",
            canonicalName: "magnesium glycinate user scan",
            productName: "Magnesium Glycinate User Scan"
        )
        try context.personalLibraryRepository.save(record: personalRecord, imageData: nil)

        let response = context.unifiedSearchService.search(query: "magnesium")

        XCTAssertEqual(response.query, "magnesium", "Unified search should preserve the user-entered text query.")
        XCTAssertFalse(response.personalLibrary.isEmpty, "Unified search should return matching personal-library results.")
        XCTAssertFalse(response.referenceDatabase.isEmpty, "Unified search should return matching bundled reference results.")
        XCTAssertTrue(response.personalLibrary.allSatisfy { $0.provenance.source == .personalLibrary }, "Personal-library results should retain their personal-library source labels.")
        XCTAssertTrue(response.referenceDatabase.allSatisfy { $0.provenance.source == .referenceDatabase }, "Reference results should retain their bundled reference source labels.")
    }

    func test_fr017_sourceSeparationKeepsPersonalAndReferenceRecordsDistinctAcrossLookupAndSearch() throws {
        let context = TestSupport.makeContext()
        let personalRecord = TestSupport.makePersonalRecord(
            id: "user-magnesium-separated",
            canonicalName: "magnesium glycinate",
            productName: "Magnesium Glycinate"
        )
        try context.personalLibraryRepository.save(record: personalRecord, imageData: nil)
        let referenceRecord = try XCTUnwrap(TestSupport.referenceRecord(named: "magnesium glycinate", using: context), "Expected seeded reference record for magnesium glycinate.")

        let response = context.unifiedSearchService.search(query: "magnesium glycinate")

        XCTAssertNotEqual(personalRecord.id, referenceRecord.id, "User-authored records must remain distinct from read-only reference records even when they describe the same supplement.")
        XCTAssertTrue(response.personalLibrary.contains(where: { $0.id == personalRecord.id }), "The personal-library search path should return the user-authored record.")
        XCTAssertTrue(response.referenceDatabase.contains(where: { $0.id == referenceRecord.id }), "The reference-data search path should return the bundled reference record.")
        XCTAssertEqual(context.personalLibraryRepository.lookup(id: personalRecord.id)?.provenance.source, .personalLibrary, "Personal-library lookups should preserve the personal-library provenance label.")
        XCTAssertEqual(context.referenceDatabaseRepository.lookup(id: referenceRecord.id)?.provenance.source, .referenceDatabase, "Reference lookups should preserve the reference-database provenance label.")
    }
}
