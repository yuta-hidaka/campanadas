import Foundation

public struct SupportAmount: Equatable, Sendable {
  public let productIndex: Int
  public let quantity: Int

  // One exact StoreKit transaction. Never round or split a user's amount.
  public static func resolve(_ input: String, prices: [Decimal], locale: Locale = .current) -> Self?
  {
    let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
    let separator = locale.decimalSeparator ?? "."
    let parts = raw.components(separatedBy: separator)
    guard raw.count <= 18, parts.count <= 2,
      parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }),
      let amount = Decimal(
        string: parts.joined(separator: "."), locale: Locale(identifier: "en_US_POSIX")),
      amount > 0
    else { return nil }
    for n in 1...10 {
      if let index = prices.firstIndex(where: { $0 > 0 && $0 * Decimal(n) == amount }) {
        return Self(productIndex: index, quantity: n)
      }
    }
    return nil
  }
}
