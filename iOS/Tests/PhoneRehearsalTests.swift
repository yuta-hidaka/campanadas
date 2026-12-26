import StoreKitTest
import XCTest

final class PhoneRehearsalTests: XCTestCase {
  @MainActor
  func testCountdownLanguages() {
    continueAfterFailure = false
    let app = XCUIApplication()
    for (lang, unit) in [("en", "Seconds"), ("es", "Segundos"), ("ja", "秒")] {
      app.launchArguments = ["-AppleLanguages", "(" + lang + ")"]
      app.launch()
      XCTAssertTrue(app.staticTexts[unit].waitForExistence(timeout: 10))
      let seconds = app.staticTexts["count-seconds"]
      let before = seconds.label
      sleep(2)
      XCTAssertNotEqual(before, seconds.label)
      let shot = XCTAttachment(screenshot: app.screenshot())
      shot.name = lang
      shot.lifetime = .keepAlways
      add(shot)
    }
  }
  private var session: SKTestSession?
  private func configureTestStore() throws {
    let local = try SKTestSession(configurationFileNamed: "Tips")
    local.resetToDefaultState()
    local.disableDialogs = false
    session = local
  }

  @MainActor
  func testFullRehearsal() throws {
    try configureTestStore()
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launch()
    let start = app.buttons["start-rehearsal"]
    XCTAssertTrue(start.waitForExistence(timeout: 15))
    let dial = XCTAttachment(screenshot: app.screenshot())
    dial.name = "Clock"
    dial.lifetime = .keepAlways
    add(dial)
    start.tap()
    let counter = app.staticTexts["count-seconds"]
    XCTAssertTrue(counter.waitForExistence(timeout: 3))
    XCTAssertTrue((21...25).contains(Int(counter.label) ?? 0))
    let sample = XCTAttachment(screenshot: app.screenshot())
    sample.name = "Countdown"
    sample.lifetime = .keepAlways
    add(sample)
    let tip = app.buttons["new-year-tip"]
    XCTAssertFalse(tip.exists)
    sleep(4)
    XCUIDevice.shared.press(.home)
    sleep(28)
    app.activate()
    XCTAssertFalse(counter.exists)
    XCTAssertTrue(app.staticTexts["phase-campanadas"].waitForExistence(timeout: 6))
    XCTAssertFalse(tip.exists)
    XCUIDevice.shared.press(.home)
    sleep(40)
    app.activate()
    XCTAssertTrue(app.staticTexts["phase-feliz"].waitForExistence(timeout: 6))
    XCTAssertTrue(tip.waitForExistence(timeout: 12))
    app.buttons["end-test"].tap()
    XCTAssertTrue(start.waitForExistence(timeout: 3))
  }

  @MainActor
  func testStandalone() {
    let app = XCUIApplication()
    app.launch()
    let dial = XCTAttachment(screenshot: app.screenshot())
    dial.name = "Clock"
    dial.lifetime = .keepAlways
    add(dial)
    app.buttons["test-store"].tap()
    XCTAssertTrue(app.buttons["new-year-tip"].waitForExistence(timeout: 8))
  }

  @MainActor
  func testShareGreeting() {
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(ja)"]
    app.launch()
    app.buttons["test-store"].tap()
    app.buttons["share-greeting"].tap()
    sleep(3)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = "Greeting"
    shot.lifetime = .keepAlways
    add(shot)
    XCTAssertTrue(app.otherElements["ActivityListView"].exists || app.buttons["Copy"].exists || app.buttons["コピー"].exists || app.navigationBars.firstMatch.exists)
  }

  @MainActor
  func testFixedSupport() throws {
    continueAfterFailure = false
    let japan = try SKTestSession(configurationFileNamed: "TipsJP")
    japan.resetToDefaultState()
    japan.storefront = "JPN"
    japan.disableDialogs = false
    session = japan
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(ja)"]
    app.launch()
    app.buttons["test-store"].tap()
    let share = app.buttons["share-greeting"]
    XCTAssertTrue(share.waitForExistence(timeout: 5))
    let button = app.buttons["new-year-tip"]
    XCTAssertTrue(button.waitForExistence(timeout: 10))
    button.tap()
    XCTAssertTrue(app.buttons["tip-small"].waitForExistence(timeout: 5))
    XCTAssertFalse(app.textFields["amount"].exists)
    XCTAssertFalse(app.buttons["tip-extra"].exists)
    for (name, price) in [("small","100"), ("large","500"), ("toast","1000")] {
      XCTAssertTrue(app.buttons["tip-" + name].label.replacingOccurrences(of: ",", with: "").contains(price))
    }
    app.buttons["tip-more"].tap()
    let confirm = app.buttons["tip-extra"]
    XCTAssertTrue(confirm.waitForExistence(timeout: 4))
    XCTAssertTrue(confirm.label.replacingOccurrences(of: ",", with: "").contains("3000"))
    let choice = XCTAttachment(screenshot: app.screenshot())
    choice.name = "Expanded"
    choice.lifetime = .keepAlways
    add(choice)
    confirm.tap()
    sleep(4)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = "JPY"
    shot.lifetime = .keepAlways
    add(shot)
  }

  @MainActor
  func testStoreSheet() throws {
    try configureTestStore()
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launch()
    XCTAssertTrue(app.buttons["test-store"].waitForExistence(timeout: 10))
    app.buttons["test-store"].tap()
    let tip = app.buttons["new-year-tip"]
    XCTAssertTrue(tip.waitForExistence(timeout: 12))
    tip.tap()
    XCTAssertTrue(app.buttons["tip-large"].waitForExistence(timeout: 5))
    let chooser = XCTAttachment(screenshot: app.screenshot())
    chooser.name = "Support"
    chooser.lifetime = .keepAlways
    add(chooser)
    app.buttons["tip-large"].tap()
    sleep(4)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = "Local StoreKit confirmation"
    shot.lifetime = .keepAlways
    add(shot)
  }
}

#if targetEnvironment(simulator)
  extension PhoneRehearsalTests {
    @MainActor
    func testNotification() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["-AppleLanguages", "(ja)"]
      app.launch()
      let request = app.buttons["通知テスト · 8秒後"]
      XCTAssertTrue(request.waitForExistence(timeout: 10))
      request.tap()
      let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
      let permission = springboard.alerts.firstMatch
      if permission.waitForExistence(timeout: 3) {
        let allow = permission.buttons.matching(
          NSPredicate(format: "label IN %@", ["Allow", "許可"])
        ).firstMatch
        XCTAssertTrue(allow.exists)
        allow.tap()
      }
      XCTAssertTrue(app.staticTexts["8秒後に通知します。ホーム画面に戻ってください。"].waitForExistence(timeout: 3))
      XCUIDevice.shared.press(.home)
      let banner = springboard.staticTexts.matching(
        NSPredicate(format: "label CONTAINS %@", "通知テストです")
      ).firstMatch
      XCTAssertTrue(banner.waitForExistence(timeout: 12))
      banner.tap()
      XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
    }
  }
#endif
