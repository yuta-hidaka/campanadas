import CampanadasCore
import Foundation
import Testing

@Test func exactSupportAmounts() {
  for unit in [1, 100] {
    let prices = [Decimal(unit), Decimal(5 * unit)]
    for n in 1...10 {
      let choice = SupportAmount.resolve(String(unit * n), prices: prices)
      #expect(choice?.quantity == (n % 5 == 0 ? n / 5 : n))
      #expect(choice?.productIndex == (n % 5 == 0 ? 1 : 0))
    }
    #expect(SupportAmount.resolve(String(unit * 50), prices: prices)?.quantity == 10)
    #expect(SupportAmount.resolve(String(unit * 11), prices: prices) == nil)
  }
  for bad in ["", "-1", "2abc", "0", "03.2", "2.001", "1e1", "1,000", "100000000000000000000"] {
    #expect(SupportAmount.resolve(bad, prices: [1, 5], locale: Locale(identifier: "en_US")) == nil)
  }
  #expect(
    SupportAmount.resolve("2,50", prices: [0.5], locale: Locale(identifier: "es_ES"))?.quantity == 5
  )
}
