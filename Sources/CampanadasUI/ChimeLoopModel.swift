import CampanadasCore
import Combine
import Foundation

@MainActor
public final class ChimeLoopModel: ObservableObject {
  @Published public private(set) var face: ClockFace
  @Published private var engine: ChimeEngine
  @Published private var finale: Finale = .idle
  private enum Finale { case idle, playing, finished, failed }
  private let player: any ChimePlaying
  private let calendar: Calendar
  private var resetAt: Date?

  public var state: ChimeState { engine.state }
  public var testTitle: String { state.isTest ? "TEST STOP" : "TEST" }
  public var offersTip: Bool {
    face.isNewYearsDay && !state.isTest && face.liveOffset == nil
      && (finale == .finished || (finale == .idle && (face.hour > 0 || face.minute > 0)))
  }

  public init(
    player: any ChimePlaying, now: Date = Date(), calendar: Calendar = CivilCalendar.gregorian()
  ) {
    self.player = player
    self.calendar = calendar
    engine = ChimeEngine()
    face = ClockFace(date: now, calendar: calendar)
    player.onFinaleEnded = { [weak self] success in
      guard let self, self.finale == .playing else { return }
      self.finale = success ? .finished : .failed
    }
  }

  var canToggleTest: Bool { face.liveOffset == nil && finale != .playing }
  func stopPlayback() { player.perform(ChimeStep(stopAll: true)) }
  public func toggleTest() {
    guard canToggleTest else { return }
    resetAt = nil
    player.perform(engine.setTesting(!state.isTest))
  }

  public func tick(_ date: Date) {
    face = ClockFace(date: date, calendar: calendar)
    if !face.isNewYearsDay { finale = .idle }
    if face.liveOffset != nil && state.isTest {
      player.perform(engine.setTesting(false))
      resetAt = nil
    }
    if let resetAt, date >= resetAt {
      self.resetAt = nil
      engine.finishCelebrationReset()
    }
    let step = engine.tick(date, calendar: calendar)
    guard !step.isNoOp else { return }
    if let delay = step.resetGrapesAfter { resetAt = date.addingTimeInterval(delay) }
    if step.cues.contains(.cheer) && !state.isTest { finale = .playing }
    player.perform(step)
  }
}
