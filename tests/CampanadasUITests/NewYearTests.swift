import CampanadasCore
import Foundation
import Testing

@testable import CampanadasUI

@MainActor
struct NewYearTests {
  let calendar = CivilCalendar.gregorian(timeZone: TimeZone(secondsFromGMT: 32400)!)

  private final class Audio: ChimePlaying {
    var onFinaleEnded: (@MainActor (Bool) -> Void)?
    var cues: [ChimeCue] = []
    func perform(_ step: ChimeStep) { cues += step.cues }
  }

  @Test(arguments: [true, false])
  func waitsForPlaybackEnd(success: Bool) {
    let audio = Audio()
    let model = ChimeLoopModel(player: audio, calendar: calendar)
    let start = CivilCalendar.date(2027, 1, 1, 0, 0, 0, calendar: calendar)
    for second in 0...90 {
      model.tick(start.addingTimeInterval(Double(second)))
      #expect(!model.offersTip)
    }
    #expect(audio.cues == Array(repeating: .campanada, count: 12) + [.cheer])
    audio.onFinaleEnded?(success)
    #expect(model.offersTip == success)
    model.tick(start.addingTimeInterval(86400))
    #expect(!model.offersTip)
  }

  @Test func rehearsalCannotOfferTipsOrOverrideMidnight() {
    let audio = Audio()
    let model = ChimeLoopModel(player: audio, calendar: calendar)
    let start = CivilCalendar.date(2027, 1, 1, 0, 0, 0, calendar: calendar)
    model.tick(start.addingTimeInterval(-100))
    model.toggleTest()
    model.tick(start.addingTimeInterval(-24))
    #expect(!model.state.isTest)
    model.toggleTest()
    #expect(!model.state.isTest)
    model.tick(start.addingTimeInterval(3600))
    #expect(model.offersTip)
    model.toggleTest()
    #expect(!model.offersTip)
  }

  @Test func purchaseTransitions() async {
    let tip = TipPurchase()
    await tip.buy { .ready }
    #expect(tip.canBuy)
    await tip.buy { throw CancellationError() }
    #expect(tip.state == .failed)
    await tip.buy {
      await tip.buy {
        Issue.record("Duplicate purchase")
        return .ready
      }
      return .pending
    }
    #expect(!tip.canBuy)
    tip.receive(.unverified)
    #expect(tip.state == .unverified)
    tip.receive(.thanked)
    await tip.buy {
      Issue.record("Already paid")
      return .ready
    }
    #expect(tip.state == .thanked)
  }
}
