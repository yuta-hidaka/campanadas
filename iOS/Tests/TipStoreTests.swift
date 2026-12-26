import StoreKit
import StoreKitTest
import XCTest

@testable import CampanadasUI

final class TipStoreTests: XCTestCase {
  @MainActor
  func testVerifiedConsumable() async throws {
    let session = try SKTestSession(configurationFileNamed: "Tips")
    session.resetToDefaultState()
    session.disableDialogs = true
    session.clearTransactions()
    defer { session.resetToDefaultState() }
    let products = try await Product.products(for: [NewYearTip.id])
    let product = try XCTUnwrap(products.first)
    XCTAssertEqual(product.type, .consumable)
    let purchase = TipPurchase()
    await NewYearTip.buy(product, purchase: purchase)
    XCTAssertEqual(purchase.state, .thanked)
    await NewYearTip.buy(product, purchase: purchase)
    XCTAssertEqual(session.allTransactions().count, 1)
  }
}
