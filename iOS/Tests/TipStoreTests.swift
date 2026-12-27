import CampanadasCore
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

extension TipStoreTests {
  @MainActor
  func testRegionalSupport() async throws {
    for (file, store, currency, base) in [
      ("TipsJP", "JPN", "JPY", 100), ("TipsEU", "ESP", "EUR", 1), ("Tips", "USA", "USD", 1),
    ] {
      let session = try SKTestSession(configurationFileNamed: file)
      session.resetToDefaultState()
      session.storefront = store
      session.disableDialogs = true
      session.clearTransactions()
      defer { session.resetToDefaultState() }
      let items = try await Product.products(for: NewYearTip.ids).sorted { $0.price < $1.price }
      print("Fixture", store, items.map { $0.displayPrice })
      XCTAssertEqual(items.count, 2)
      XCTAssertEqual(items.map(\.price), [Decimal(base), Decimal(5 * base)])
      XCTAssertEqual(items.map { $0.priceFormatStyle.currencyCode }, [currency, currency])
      for (option, multiplier) in zip(SupportAmount.allCases, [1, 5, 10, 30]) {
        let product = try XCTUnwrap(option == .small ? items.first : items.last)
        XCTAssertEqual(option.total(unit: product.price), Decimal(base * multiplier))
        let purchase = TipPurchase()
        let receipt = await NewYearTip.buy(product, quantity: option.quantity, purchase: purchase)
        XCTAssertEqual(purchase.state, .thanked)
        let tx = try XCTUnwrap(receipt)
        XCTAssertEqual(tx.productID, product.id)
        XCTAssertEqual(tx.purchasedQuantity, option.quantity)
        XCTAssertEqual(tx.environment, .xcode)
      }
      XCTAssertEqual(session.allTransactions().count, 4)
    }
  }
}
