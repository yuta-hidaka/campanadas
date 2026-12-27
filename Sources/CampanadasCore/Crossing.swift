import Foundation

public struct Crossing: Equatable, Sendable {
  public let midnight: Date
  public let practice: Bool
  public init(midnight: Date, practice: Bool) {
    self.midnight = midnight
    self.practice = practice
  }
  public var start: Date { midnight.addingTimeInterval(-25) }
  public func phase(at now: Date) -> ChimeState.Phase {
    switch now.timeIntervalSince(midnight) {
    case ..<(-16): .prepare
    case ..<(-2): .cuartos
    case ..<34: .campanadas
    default: .feliz
    }
  }
  public func grapes(at now: Date) -> Int {
    let seconds = now.timeIntervalSince(midnight)
    return seconds >= 34 ? 0 : 12 - Int(max(0, seconds) / 3)
  }
}

#if os(iOS)
  import ActivityKit

  public struct BellAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
      public let grapes: Int
      public init(grapes: Int) { self.grapes = grapes }
    }
    public let midnight: Date
    public let practice: Bool
    public init(_ crossing: Crossing) {
      midnight = crossing.midnight
      practice = crossing.practice
    }
  }
#endif
