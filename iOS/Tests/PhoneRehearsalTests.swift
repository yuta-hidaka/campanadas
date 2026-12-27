import StoreKitTest
import XCTest

final class PhoneRehearsalTests: XCTestCase {
  #if targetEnvironment(simulator)
    @MainActor
    func testStoreScreenshots() {
      continueAfterFailure = false
      let app = XCUIApplication(bundleIdentifier: "com.yuta322.campanadas")
      for (language, locale) in [("ja", "ja"), ("en", "en-US"), ("es", "es-ES")] {
        let arguments = ["-campanadasStoreCapture", "-AppleLanguages", "(\(language))"]
        app.launchArguments = arguments
        app.launch()
        let rehearsal = app.buttons["start-rehearsal"]
        XCTAssertTrue(rehearsal.waitForExistence(timeout: 12))
        assertVisible(app, ids: ["count-days", "count-seconds", "start-rehearsal", "legal-support"])
        capture("\(locale)-01-countdown")

        rehearsal.tap()
        let midnight = app.staticTexts["midnight-clock"]
        XCTAssertTrue(midnight.waitForExistence(timeout: 33))
        assertVisible(app, ids: ["midnight-clock", "grapes-remaining", "end-test"])
        capture("\(locale)-02-chimes")
        app.buttons["end-test"].tap()
        app.terminate()

        app.launchArguments = arguments + ["-campanadasPreviewJanuaryFirst"]
        app.launch()
        XCTAssertTrue(app.staticTexts["celebration-year"].waitForExistence(timeout: 12))
        assertVisible(app, ids: ["celebration-year", "phase-feliz", "legal-support"])
        capture("\(locale)-03-celebration")
        app.terminate()
      }
    }
  #endif

  @MainActor
  func testDemoBanner() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launch()
    let banner = app.otherElements["ad-banner"]
    XCTAssertTrue(banner.waitForExistence(timeout: 30), "Demo banner did not load or consent was unavailable")
    let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "loaded"), object: banner)
    XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 30), .completed, "Demo banner was not received")
    assertVisible(app, ids: ["start-rehearsal", "count-seconds", "legal-privacy", "legal-terms", "legal-support"])
    let shot = XCTAttachment(screenshot: app.screenshot())
    shot.name = "Demo banner and clock"
    shot.lifetime = .keepAlways
    add(shot)
  }

  #if targetEnvironment(simulator)
    @MainActor
    func testBannerFailureRecoversOnForeground() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["-testBannerFailure"]
      app.launch()
      let rehearsal = app.buttons["start-rehearsal"]
      XCTAssertTrue(rehearsal.waitForExistence(timeout: 15))
      let failed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "ad-test-failed"), object: rehearsal)
      XCTAssertEqual(XCTWaiter.wait(for: [failed], timeout: 30), .completed)
      XCTAssertFalse(app.otherElements["ad-banner"].exists)
      XCTAssertTrue(rehearsal.isHittable)
      let noAd = XCTAttachment(screenshot: app.screenshot())
      noAd.name = "Banner failure - countdown remains usable"
      noAd.lifetime = .keepAlways
      add(noAd)
      rehearsal.tap()
      XCTAssertTrue(app.buttons["end-test"].waitForExistence(timeout: 10))
      app.buttons["end-test"].tap()
      XCUIDevice.shared.press(.home)
      app.activate()
      let banner = app.otherElements["ad-banner"]
      XCTAssertTrue(banner.waitForExistence(timeout: 15))
      let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "loaded"), object: banner)
      XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 30), .completed)
      XCTAssertTrue(rehearsal.isHittable)
    }

    @MainActor
    func testConsentFailureRecoversOnForeground() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["-testConsentFailure"]
      app.launch()
      let rehearsal = app.buttons["start-rehearsal"]
      let failed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "consent-test-failed"), object: rehearsal)
      XCTAssertEqual(XCTWaiter.wait(for: [failed], timeout: 15), .completed)
      XCTAssertFalse(app.otherElements["ad-banner"].exists)
      XCTAssertTrue(rehearsal.isHittable)
      XCUIDevice.shared.press(.home)
      app.activate()
      let banner = app.otherElements["ad-banner"]
      XCTAssertTrue(banner.waitForExistence(timeout: 20))
      let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "loaded"), object: banner)
      XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 30), .completed)
    }
  #endif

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
      assertVisible(app, ids: ["alerts", "sound", "start-rehearsal", "count-days",
                               "count-hours", "count-minutes", "count-seconds", "grapes-remaining",
                               "legal-privacy", "legal-terms", "legal-support"])
      switch lang {
      case "es": assertLegalLinks(app, ["Política de privacidad", "Condiciones de uso", "Ayuda"])
      case "ja": assertLegalLinks(app, ["プライバシーポリシー", "利用規約", "サポート"])
      default: assertLegalLinks(app)
      }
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
    XCTAssertFalse(app.otherElements["ad-banner"].exists, "Ad must not cover the rehearsal")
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
    XCTAssertFalse(app.otherElements["ad-banner"].exists, "Ad must not cover the celebration")
    XCTAssertTrue(tip.waitForExistence(timeout: 12))
    app.buttons["end-test"].tap()
    XCTAssertTrue(start.waitForExistence(timeout: 3))
  }

  @MainActor
  func testProductionPractice() {
    continueAfterFailure = false
    let app = XCUIApplication(bundleIdentifier: "com.yuta322.campanadas")
    app.launchArguments = ["-AppleLanguages", "(en)"]
    app.launch()
    let start = app.buttons["start-rehearsal"]
    XCTAssertTrue(start.waitForExistence(timeout: 15))
    capture("Production clock")
    let sound = app.buttons["sound"]
    XCTAssertEqual(sound.label, "Mute chimes")
    sound.tap()
    XCTAssertEqual(sound.label, "Unmute chimes")
    sound.tap()
    assertLegalLinks(app)
    openLegalPage("privacy", title: "Privacy Policy", from: app)
    start.tap()
    XCTAssertTrue(app.buttons["end-test"].waitForExistence(timeout: 5), "Rehearsal did not start")
    XCTAssertTrue(app.staticTexts["midnight-clock"].waitForExistence(timeout: 35))
    assertVisible(app, ids: ["alerts", "sound", "midnight-clock", "grapes-remaining", "end-test"],
                  disabled: ["alerts"])
    capture("Production midnight")
    XCTAssertTrue(app.staticTexts["celebration-year"].waitForExistence(timeout: 90))
    XCTAssertTrue(app.staticTexts["phase-feliz"].exists)
    XCTAssertTrue(app.buttons["share-greeting"].exists)
    XCTAssertTrue(app.buttons["end-test"].exists)
    assertLegalLinks(app)
    capture("Production rehearsal celebration")
    openLegalPage("terms", title: "Terms of Service", from: app)
    waitUntilHittable(app.buttons["end-test"])
    app.buttons["end-test"].tap()
    XCTAssertTrue(start.waitForExistence(timeout: 5))
  }

  @MainActor
  func testProductionJanuaryFirstLegalLinks() {
    continueAfterFailure = false
    let app = XCUIApplication(bundleIdentifier: "com.yuta322.campanadas")
    app.launchArguments = ["-campanadasPreviewJanuaryFirst", "-AppleLanguages", "(en)"]
    app.launch()
    XCTAssertTrue(app.staticTexts["celebration-year"].waitForExistence(timeout: 10))
    XCTAssertFalse(app.buttons["end-test"].exists)
    assertLegalLinks(app)
    capture("January 1 celebration")
    openLegalPage("support", title: "Support · Ayuda", from: app)
    waitUntilHittable(app.buttons["Back to clock"])
    app.buttons["Back to clock"].tap()
    XCTAssertTrue(app.buttons["start-rehearsal"].exists)
    assertLegalLinks(app)
    app.buttons["Back to celebration"].tap()
    XCTAssertTrue(app.staticTexts["celebration-year"].exists)
  }

  @MainActor
  func testProductionHomeIcon() {
    let app = XCUIApplication(bundleIdentifier: "com.yuta322.campanadas")
    app.launch()
    XCUIDevice.shared.press(.home)
    let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let icons = home.icons
    let icon = icons.matching(NSPredicate(format: "label IN %@", ["Las Campanadas", "Campanadas"])).firstMatch
    // The Simulator may return to the App Library rather than the first Home Screen page.
    for _ in 0..<6 {
      if icon.isHittable { break }
      home.swipeRight()
    }
    for _ in 0..<6 {
      if icon.isHittable { break }
      home.swipeLeft()
    }
    if !icon.isHittable {
      capture("SpringBoard after Home Screen search")
    }
    XCTAssertTrue(icon.isHittable, "Las Campanadas icon not visible on the Home Screen")
    if icon.isHittable {
      let screenshot = XCTAttachment(screenshot: icon.screenshot())
      screenshot.name = "Las Campanadas Home Screen icon"
      screenshot.lifetime = .keepAlways
      add(screenshot)
    }
    app.activate()
  }

  @MainActor
  private func waitUntilHittable(_ element: XCUIElement) {
    let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: element)
    XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed, "Button is not tappable")
  }

  @MainActor
  private func assertVisible(_ app: XCUIApplication, ids: [String], disabled: Set<String> = []) {
    let bounds = app.frame.insetBy(dx: 0, dy: 20)
    for id in ids {
      let element = app.descendants(matching: .any)[id].firstMatch
      XCTAssertTrue(element.exists, "Missing \(id)")
      XCTAssertTrue(bounds.contains(element.frame), "\(id) is outside the screen: \(element.frame)")
      if element.elementType == .button && !disabled.contains(id) {
        XCTAssertTrue(element.isHittable, "\(id) is not tappable")
      }
    }
  }

  @MainActor
  private func assertLegalLinks(
    _ app: XCUIApplication, _ labels: [String] = ["Privacy Policy", "Terms of Service", "Support"]
  ) {
    for (page, label) in zip(["privacy", "terms", "support"], labels) {
      let link = app.descendants(matching: .any)["legal-" + page].firstMatch
      XCTAssertTrue(link.exists, "Missing \(page) link")
      XCTAssertEqual(link.label, label)
    }
  }

  @MainActor
  private func openLegalPage(_ page: String, title: String, from app: XCUIApplication) {
    app.descendants(matching: .any)["legal-" + page].firstMatch.tap()
    let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    let heading = browser.webViews.staticTexts.matching(
      NSPredicate(format: "label CONTAINS[c] %@", title)
    ).firstMatch
    XCTAssertTrue(heading.waitForExistence(timeout: 25), "Missing \(page) page in Safari")
    capture("Opened \(page)")
    app.activate()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "App did not return to foreground")
  }

  @MainActor
  private func capture(_ name: String) {
    let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    screenshot.name = name
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  @MainActor
  func testCelebrationDay() throws {
    try configureTestStore()
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(ja)"]
    app.launch()
    app.buttons["test-store"].tap()
    XCTAssertTrue(app.staticTexts["celebration-year"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["new-year-tip"].waitForExistence(timeout: 8))
    XCTAssertTrue(app.buttons["share-greeting"].exists)
    XCTAssertFalse(app.staticTexts["count-seconds"].exists)
    XCUIDevice.shared.press(.home)
    app.activate()
    XCTAssertTrue(app.staticTexts["phase-feliz"].waitForExistence(timeout: 5))
    let shot = XCTAttachment(screenshot: app.screenshot())
    shot.name = "Celebration"
    shot.lifetime = .keepAlways
    add(shot)
    app.buttons["end-test"].tap()
    XCTAssertTrue(app.buttons["start-rehearsal"].waitForExistence(timeout: 5))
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
    XCTAssertTrue(
      app.otherElements["ActivityListView"].exists || app.buttons["Copy"].exists
        || app.buttons["コピー"].exists || app.navigationBars.firstMatch.exists)
  }

  @MainActor
  func testFixedSupport() throws {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(ja)"]
    app.launch()
    app.terminate()
    let japan = try SKTestSession(configurationFileNamed: "TipsJP")
    japan.resetToDefaultState()
    japan.storefront = "JPN"
    japan.disableDialogs = false
    session = japan
    app.launch()
    app.buttons["test-store"].tap()
    let share = app.buttons["share-greeting"]
    XCTAssertTrue(share.waitForExistence(timeout: 5))
    let button = app.buttons["new-year-tip"]
    XCTAssertTrue(button.waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["tip-small"].waitForExistence(timeout: 5))
    XCTAssertFalse(app.textFields["amount"].exists)
    XCTAssertFalse(app.buttons["tip-extra"].exists)
    for (name, price) in [("small", "100"), ("large", "500"), ("toast", "1000")] {
      XCTAssertTrue(
        app.buttons["tip-" + name].label.replacingOccurrences(of: ",", with: "").contains(price))
    }
    app.buttons["tip-more"].tap()
    let confirm = app.buttons["tip-extra"]
    XCTAssertTrue(confirm.waitForExistence(timeout: 4))
    XCTAssertTrue(confirm.label.replacingOccurrences(of: ",", with: "").contains("3000"))
    assertVisible(app, ids: ["tip-small", "tip-large", "tip-toast", "tip-extra", "new-year-tip",
                             "share-greeting", "end-test", "legal-privacy", "legal-terms", "legal-support"])
    let choice = XCTAttachment(screenshot: app.screenshot())
    choice.name = "Expanded"
    choice.lifetime = .keepAlways
    add(choice)
    confirm.tap()
    XCTAssertTrue(button.label.replacingOccurrences(of: ",", with: "").contains("3000"))
    button.tap()
    sleep(4)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = "JPY"
    shot.lifetime = .keepAlways
    add(shot)
  }

  @MainActor
  func testStoreSheet() throws {
    try configureTestStore()
    let store = try XCTUnwrap(session)
    store.clearTransactions()
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launch()
    XCTAssertTrue(app.buttons["test-store"].waitForExistence(timeout: 10))
    app.buttons["test-store"].tap()
    let tip = app.buttons["new-year-tip"]
    XCTAssertTrue(tip.waitForExistence(timeout: 12))
    XCTAssertTrue(app.buttons["tip-large"].waitForExistence(timeout: 5))
    let chooser = XCTAttachment(screenshot: app.screenshot())
    chooser.name = "Support"
    chooser.lifetime = .keepAlways
    add(chooser)
    app.buttons["tip-large"].tap()
    tip.tap()
    let storeUI = XCUIApplication(bundleIdentifier: "com.apple.StoreKitUISceneService")
    let close = storeUI.buttons.matching(NSPredicate(format: "label IN %@", ["Close", "Cancel"])).firstMatch
    if close.waitForExistence(timeout: 4) {
      capture("Local StoreKit confirmation")
      close.tap()
    } else {
      #if targetEnvironment(simulator)
        // On the iPhone 18 Pro simulator this OS sheet is visible but not exposed to XCTest.
        // Tap only its upper-left close control, never the purchase action at the bottom.
        let screen = XCUIScreen.main.screenshot().image
        let pixels = try XCTUnwrap(screen.cgImage)
        guard pixels.width == 1206, pixels.height == 2622 else {
          XCTFail("Local StoreKit confirmation close control is unavailable on this display")
          return
        }
        XCTAssertFalse(tip.exists, "Purchase must be in progress before attempting to dismiss")
        capture("Local StoreKit confirmation before cancel")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.11, dy: 0.465)).tap()
      #else
        XCTFail("Local StoreKit confirmation close control is unavailable")
        return
      #endif
    }
    XCTAssertTrue(tip.waitForExistence(timeout: 5))
    XCTAssertFalse(close.exists)
    XCTAssertTrue(tip.isEnabled)
    XCTAssertTrue(store.allTransactions().isEmpty, "Cancellation must not record a transaction")
    capture("Support restored after local cancellation")
  }
}

extension PhoneRehearsalTests {
  @MainActor
  func testNotification() throws {
    try configureTestStore()
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(ja)"]
    app.launch()
    let request = app.buttons["alerts"]
    XCTAssertTrue(request.waitForExistence(timeout: 10))
    request.tap()
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let permission = springboard.alerts.firstMatch
    if permission.waitForExistence(timeout: 1.5) {
      let allow = permission.buttons.matching(
        NSPredicate(format: "label IN %@", ["Allow", "許可"])
      ).firstMatch
      if allow.exists { allow.tap() }
    }
    XCTAssertTrue(app.staticTexts["count-seconds"].waitForExistence(timeout: 5))
    func capture(_ name: String) {
      let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      shot.name = name
      shot.lifetime = .keepAlways
      add(shot)
    }
    capture("Started")
    XCUIDevice.shared.press(.home)
    sleep(3)
    capture("Island")
    let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.001))
    let bottom = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.85))
    top.press(forDuration: 0.08, thenDragTo: bottom)
    sleep(5)
    capture("Midpoint")
    sleep(6)
    capture("LastAlert")
    XCUIDevice.shared.press(.home)
    sleep(8)
    capture("Midnight")
    app.activate()
    XCTAssertTrue(app.staticTexts["phase-campanadas"].waitForExistence(timeout: 6))
    XCUIDevice.shared.press(.home)
    sleep(43)
    app.activate()
    XCTAssertTrue(app.staticTexts["phase-feliz"].waitForExistence(timeout: 6))
    XCTAssertTrue(app.buttons["share-greeting"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["new-year-tip"].waitForExistence(timeout: 10))
    app.buttons["end-test"].tap()
    XCTAssertTrue(request.waitForExistence(timeout: 5))
  }
}
