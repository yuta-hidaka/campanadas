import StoreKit

@MainActor
enum NewYearTip {
  static let id = "com.yuta322.campanadas.tip.newyear"
  static let ids = [id, id + ".large"]

  static func observe(_ purchase: TipPurchase) async {
    for await result in Transaction.unfinished { await process(result, purchase) }
    for await result in Transaction.updates { await process(result, purchase) }
  }

  @discardableResult
  static func buy(_ product: Product, quantity: Int = 1, purchase: TipPurchase) async
    -> Transaction?
  {
    guard ids.contains(product.id), (1...10).contains(quantity) else { return nil }
    var receipt: Transaction?
    await purchase.buy {
      switch try await product.purchase(options: [.quantity(quantity)]) {
      case .success(let result):
        if case .verified(let tx) = result { receipt = tx }
        await process(result, purchase)
        return purchase.state == .thanked ? .thanked : .unverified
      case .pending: return .pending
      case .userCancelled: return .ready
      @unknown default: return .unverified
      }
    }
    return receipt
  }

  private static func process(_ result: VerificationResult<Transaction>, _ purchase: TipPurchase)
    async
  {
    guard ids.contains(result.unsafePayloadValue.productID) else { return }
    guard case .verified(let transaction) = result else {
      purchase.receive(.unverified)
      return
    }
    if transaction.revocationDate == nil { purchase.receive(.thanked) }
    await transaction.finish()
  }
}
