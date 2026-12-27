import CampanadasCore
import Foundation
import Testing

@Test func countdownUsesLocalNewYear() {
  for zone in ["Asia/Tokyo", "Europe/Madrid", "Pacific/Honolulu"] {
    let calendar = CivilCalendar.gregorian(timeZone: TimeZone(identifier: zone)!)
    let end = CivilCalendar.date(2028, 1, 1, 0, 0, 0, calendar: calendar)
    let almost = NewYearCountdown(now: end.addingTimeInterval(-0.01), calendar: calendar)
    #expect(almost.seconds == 1)
    #expect(almost.year == 2028)
    let exact = NewYearCountdown(now: end, target: end, calendar: calendar)
    #expect(exact.days == 0 && exact.hours == 0 && exact.minutes == 0 && exact.seconds == 0)
    let next = NewYearCountdown(now: end, calendar: calendar)
    #expect(next.days == 366 && next.year == 2029)
    let sample = NewYearCountdown(now: end.addingTimeInterval(-93784), calendar: calendar)
    #expect(sample.days == 1 && sample.hours == 2 && sample.minutes == 3 && sample.seconds == 4)
  }
}
