import XCTest
@testable import GardenBirds

final class ConnectionTests: XCTestCase {
    func testAcceptOnlyViewerOriginOrBase() {
        for text in ["https://birds.example.org/", "https://birds.example.org/api/v2"] {
            XCTAssertEqual(BirdNET.endpoint(text)?.absoluteString, "https://birds.example.org/api/v2")
        }
        for text in ["http://birds.example.org", "https://user@birds.example.org",
                     "https://birds.example.org?query", "https://birds.example.org/private",
                     "https://birds.example.org#x", "file:///tmp"] {
            XCTAssertNil(BirdNET.endpoint(text))
        }
    }

    func testSampleData() async throws {
        let birds = try await BirdNET.preview.birds(day: "2025-01-01")
        XCTAssertEqual(birds.count, 4)
        XCTAssertFalse(BirdNET.preview.onlinePhotos)
    }
}
