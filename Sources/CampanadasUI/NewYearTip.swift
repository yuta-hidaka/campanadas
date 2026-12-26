import StoreKit

@MainActor
enum NewYearTip {
  static let id = "com.yuta322.campanadas.tip.newyear"

  static func observe(_ purchase: TipPurchase) async {
    for await result in Transaction.unfinished { await process(result, purchase) }
    for await result in Transaction.updates { await process(result, purchase) }
  }

  static func buy(_ product: Product, purchase: TipPurchase) async {
    await purchase.buy {
      switch try await product.purchase() {
      case .success(let result):
        await process(result, purchase)
        return purchase.state == .thanked ? .thanked : .unverified
      case .pending: return .pending
      case .userCancelled: return .ready
      @unknown default: return .unverified
      }
    }
  }

  private static func process(_ result: VerificationResult<Transaction>, _ purchase: TipPurchase)
    async
  {
    guard result.unsafePayloadValue.productID == id else { return }
    guard case .verified(let transaction) = result else {
      purchase.receive(.unverified)
      return
    }
    if transaction.revocationDate == nil { purchase.receive(.thanked) }
    await transaction.finish()
  }
}
