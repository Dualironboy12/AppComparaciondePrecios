import XCTest

final class BasketFlowUITests: XCTestCase {
    @MainActor
    func testListEstimateAndSampleReceipt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-catalog", "-skip-location"]
        app.launch()

        let store = app.staticTexts["basket.store"]
        XCTAssertTrue(store.waitForExistence(timeout: 8))
        XCTAssertEqual(store.label, "Super Norte")
        let total = app.staticTexts["basket.total"]
        XCTAssertTrue(amount("140.50", isIn: total))

        tapTab("Escanear", in: app)
        XCTAssertTrue(app.buttons["Elegir foto"].waitForExistence(timeout: 4))
        app.buttons["Usar ticket de ejemplo"].tap()
        let save = app.buttons["save.receipt"]
        XCTAssertTrue(save.waitForExistence(timeout: 4))
        save.tap()

        tapTab("Tickets", in: app)
        XCTAssertTrue(app.staticTexts["Super Norte"].waitForExistence(timeout: 4))

        tapTab("Lista", in: app)
        let updated = app.staticTexts["basket.total"]
        XCTAssertTrue(updated.waitForExistence(timeout: 4))
        XCTAssertTrue(amount("142.00", isIn: updated))
    }

    @MainActor
    private func tapTab(_ name: String, in app: XCUIApplication) {
        let tab = app.tabBars.buttons[name]
        if tab.waitForExistence(timeout: 2) {
            tab.tap()
            return
        }
        app.buttons[name].tap()
    }

    @MainActor
    private func amount(_ expected: String, isIn element: XCUIElement) -> Bool {
        let comma = expected.replacingOccurrences(of: ".", with: ",")
        let blob = "\(element.label) \(String(describing: element.value ?? ""))"
        return blob.contains(expected) || blob.contains(comma)
    }
}
