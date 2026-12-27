import Foundation

public enum ReminderStage: String, CaseIterable, Sendable {
  case shop, evening, hour, ten, two, midnight

  public var components: DateComponents {
    let (month, day, hour, minute) =
      switch self {
      case .shop: (12, 30, 18, 0)
      case .evening: (12, 31, 18, 0)
      case .hour: (12, 31, 23, 0)
      case .ten: (12, 31, 23, 50)
      case .two: (12, 31, 23, 58)
      case .midnight: (1, 1, 0, 0)
      }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .autoupdatingCurrent
    return DateComponents(
      calendar: calendar, month: month, day: day, hour: hour, minute: minute, second: 0)
  }

  public var previewSecond: Int {
    switch self {
    case .shop: 7
    case .evening: 10
    case .hour: 13
    case .ten: 16
    case .two: 20
    case .midnight: 25
    }
  }
}
