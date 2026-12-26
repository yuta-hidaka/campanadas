import Foundation

public enum ChimeCopy {
  public static let prepare = "¡Prepara las doce uvas!"
  public static let cuartos = "Los cuartos"
  public static let campanadas = "¡Las doce campanadas!"
  public static let feliz = "¡Feliz Año Nuevo!"
  public static let grapeCount = 12
}

public enum ChimeCue: String, CaseIterable, Equatable, Sendable {
  case readyBell
  case cuartos
  case campanada
  case cheer

  public var fileName: String {
    switch self {
    case .readyBell: "bell2"
    case .cuartos: "cuartos"
    case .campanada: "bell"
    case .cheer: "cheer"
    }
  }
}

public struct ChimeStep: Equatable, Sendable {
  public var cues: [ChimeCue]
  public var retirePrevious: Bool
  public var stopAll: Bool
  public var resetGrapesAfter: TimeInterval?

  public init(
    cues: [ChimeCue] = [],
    retirePrevious: Bool = false,
    stopAll: Bool = false,
    resetGrapesAfter: TimeInterval? = nil
  ) {
    self.cues = cues
    self.retirePrevious = retirePrevious
    self.stopAll = stopAll
    self.resetGrapesAfter = resetGrapesAfter
  }

  public static let none = ChimeStep()

  public var isNoOp: Bool {
    cues.isEmpty && !retirePrevious && !stopAll && resetGrapesAfter == nil
  }
}

public struct ChimeState: Equatable, Sendable {
  public enum Phase: Sendable { case prepare, cuartos, campanadas, feliz }
  public var phase: Phase = .prepare
  public var grapes = ChimeCopy.grapeCount
  public let isTest: Bool

  public var label: String {
    switch phase {
    case .prepare: ChimeCopy.prepare
    case .cuartos: ChimeCopy.cuartos
    case .campanadas: ChimeCopy.campanadas
    case .feliz: ChimeCopy.feliz
    }
  }
}

/// Live and rehearsal use the same script. Zero is midnight.
public struct ChimeEngine: Sendable {
  public private(set) var state: ChimeState
  private var previous: Int?

  public init(isTest: Bool = false) {
    state = ChimeState(isTest: isTest)
  }

  public mutating func setTesting(_ enabled: Bool) -> ChimeStep {
    self = Self(isTest: enabled)
    return ChimeStep(stopAll: !enabled)
  }

  public mutating func finishCelebrationReset() { state.grapes = ChimeCopy.grapeCount }

  public mutating func tick(_ date: Date, calendar: Calendar = CivilCalendar.gregorian())
    -> ChimeStep
  {
    let instant = Int(date.timeIntervalSince1970.rounded(.down))
    guard instant != previous else { return .none }
    defer { previous = instant }
    let face = ClockFace(date: date, calendar: calendar)
    guard
      let offset = state.isTest
        ? (face.second >= 36 ? face.second - 60 : face.second) : face.liveOffset
    else {
      if face.isNewYearsDay && face.hour == 0 && face.minute == 0 && face.second == 35
        && previous == instant - 2
      {
        return advance(34)
      }
      if !face.isNewYearsDay { state.phase = .prepare }
      return .none
    }
    // A delayed frame may cross a strike. Never replay a backlog on resume.
    let elapsed = instant - (previous ?? instant)
    if elapsed == 2, offset != -24 {
      let missed = advance(offset - 1)
      let current = advance(offset)
      if current.isNoOp { return missed }
      var combined = current
      combined.cues = missed.cues + current.cues
      return combined
    }
    return advance(offset)
  }

  private mutating func advance(_ offset: Int) -> ChimeStep {
    switch offset {
    case -24:
      state.phase = .prepare
      state.grapes = ChimeCopy.grapeCount
      return ChimeStep(cues: [.readyBell])
    case -16:
      state.phase = .cuartos
      return ChimeStep(cues: [.cuartos])
    case -2:
      state.phase = .campanadas
    case 0...33:
      state.phase = .campanadas
      state.grapes = ChimeCopy.grapeCount - offset / 3
      if offset.isMultiple(of: 3) {
        return ChimeStep(cues: [.campanada], retirePrevious: offset == 0)
      }
    case 34:
      state.phase = .feliz
      state.grapes = 0
      return ChimeStep(cues: [.cheer], resetGrapesAfter: 5)
    default: break
    }
    return .none
  }
}

extension ClockFace {
  public var isNewYearsDay: Bool { month == 1 && day == 1 }

  // A fresh launch must not offer a tip during the recorded finale.
  public var afterNewYearFinale: Bool {
    isNewYearsDay && (hour > 0 || minute > 0 || second >= 47)
  }

  public var liveOffset: Int? {
    if month == 12 && day == 31 && hour == 23 && minute == 59 && second >= 36 {
      return second - 60
    }
    if isNewYearsDay && hour == 0 && minute == 0 && second <= 34 { return second }
    return nil
  }
}
