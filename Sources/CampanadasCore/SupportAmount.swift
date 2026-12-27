import Foundation

public enum SupportAmount: String, CaseIterable, Sendable {
  case small, large, toast, extra

  public var quantity: Int {
    switch self {
    case .small, .large: 1
    case .toast: 2
    case .extra: 6
    }
  }

  public func total(unit: Decimal) -> Decimal { unit * Decimal(quantity) }
}
