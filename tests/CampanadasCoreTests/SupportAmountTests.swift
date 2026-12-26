import CampanadasCore
import Foundation
import Testing

@Test func fixedSupportAmounts() {
  for unit: Decimal in [1, 100] {
    let totals = SupportAmount.allCases.map { $0.total(unit: $0 == .small ? unit : 5 * unit) }
    #expect(totals == [unit, 5 * unit, 10 * unit, 30 * unit])
  }
}
