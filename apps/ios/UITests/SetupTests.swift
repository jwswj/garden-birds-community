import XCTest

final class SetupTests: XCTestCase {
    @MainActor
    func testOfflineTour() {
        let app = XCUIApplication()
        app.launch()
        let sample = app.buttons["sample"]
        XCTAssertTrue(app.textFields["viewerAddress"].waitForExistence(timeout: 8))
        if !sample.isHittable { app.swipeUp() }
        sample.tap()
        let bird = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'bird.'")).firstMatch
        XCTAssertTrue(bird.waitForExistence(timeout: 5))
        bird.tap()
        XCTAssertTrue(app.buttons["closeBird"].waitForExistence(timeout: 5))
        app.buttons["closeBird"].tap()
        app.buttons["gardenSettings"].tap()
        XCTAssertTrue(app.textFields["viewerAddress"].waitForExistence(timeout: 5))
    }
}
