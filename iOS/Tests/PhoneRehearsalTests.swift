import XCTest

final class PhoneRehearsalTests: XCTestCase {
  @MainActor
  func testFullRehearsal() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launch()
    let start = app.buttons["start-rehearsal"]
    XCTAssertTrue(start.waitForExistence(timeout: 10))
    start.tap()
    let tip = app.buttons["demo-tip"]
    XCTAssertFalse(tip.exists)
    XCTAssertTrue(app.staticTexts["¡Las doce campanadas!"].waitForExistence(timeout: 32))
    XCTAssertTrue(app.staticTexts["¡Feliz Año Nuevo!"].waitForExistence(timeout: 45))
    XCTAssertFalse(tip.exists)
    XCTAssertTrue(tip.waitForExistence(timeout: 22))
    tip.tap()
    app.buttons["キャンセル"].tap()
    tip.tap()
    app.buttons["送信を試す"].tap()
    XCTAssertTrue(app.staticTexts["¡Gracias por tu apoyo!"].waitForExistence(timeout: 4))
    app.buttons["最初に戻る"].tap()
    XCTAssertTrue(start.waitForExistence(timeout: 3))
  }
}
