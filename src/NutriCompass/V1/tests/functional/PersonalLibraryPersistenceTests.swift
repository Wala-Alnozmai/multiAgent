import XCTest
@testable import NutriCompass

@MainActor
final class PersonalLibraryPersistenceTests: NutriCompassTestCase {
    func test_fr013_fr022_persistedUserScansReloadFromLocalStorage() throws {
        let initialContext = TestSupport.makeContext()
        let savedRecord = TestSupport.makePersonalRecord(
            id: "user-persisted-record",
            canonicalName: "persisted magnesium glycinate",
            productName: "Persisted Magnesium Glycinate"
        )

        try initialContext.personalLibraryRepository.save(record: savedRecord, imageData: Data("fake-image".utf8))

        let reloadedContext = TestSupport.makeContext()
        let reloadedRecord = try XCTUnwrap(reloadedContext.personalLibraryRepository.lookup(id: savedRecord.id), "Persisted user scans should reload when the personal library repository is recreated.")
        XCTAssertEqual(reloadedRecord.canonicalName, savedRecord.canonicalName, "Reloaded records should preserve the canonical supplement identity.")
        XCTAssertEqual(reloadedRecord.provenance.source, .personalLibrary, "Reloaded records should remain in the personal-library domain.")
        XCTAssertEqual(reloadedRecord.scanMetadata?.retainedImageFilename, "\(savedRecord.id).jpg", "Reloaded records should preserve the locally retained scan image reference.")
        XCTAssertEqual(reloadedContext.personalLibraryRepository.allRecords().count, 1, "Only the saved user scan should exist in the local personal-library store for this test.")
    }
}
