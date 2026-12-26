import CampanadasCore
import Foundation
import Testing

@Test func crossingRebuildsWithoutIntermediateTicks() {
  let midnight = Date(timeIntervalSince1970: 1_798_729_200)
  let run = Crossing(midnight: midnight, practice: true)
  #expect(run.start == midnight.addingTimeInterval(-25))
  #expect(run.phase(at: run.start) == .prepare)
  #expect(run.phase(at: midnight.addingTimeInterval(-16)) == .cuartos)
  #expect(run.phase(at: midnight.addingTimeInterval(-2)) == .campanadas)
  for strike in 0..<12 {
    #expect(run.grapes(at: midnight.addingTimeInterval(Double(strike * 3))) == 12 - strike)
  }
  #expect(run.grapes(at: midnight.addingTimeInterval(33.9)) == 1)
  #expect(run.phase(at: midnight.addingTimeInterval(34)) == .feliz)
  #expect(run.grapes(at: midnight.addingTimeInterval(90)) == 0)
}
