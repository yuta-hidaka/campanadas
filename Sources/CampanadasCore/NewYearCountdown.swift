import Foundation

public struct NewYearCountdown: Equatable, Sendable {
  public let days: Int
  public let hours: Int
  public let minutes: Int
  public let seconds: Int
  public let year: Int

  public init(now: Date, target: Date? = nil, calendar: Calendar = CivilCalendar.gregorian()) {
    let yearNow = calendar.component(.year, from: now)
    let end = target ?? CivilCalendar.date(yearNow + 1, 1, 1, 0, 0, 0, calendar: calendar)
    year = calendar.component(.year, from: end)
    let remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
    days = remaining / 86400
    hours = remaining / 3600 % 24
    minutes = remaining / 60 % 60
    seconds = remaining % 60
  }
}
