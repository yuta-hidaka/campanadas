import CampanadasCore
import Foundation
import Testing

@Test func reminderTimeline() {
  #expect(ReminderStage.allCases.map(\.previewSecond) == [7, 10, 13, 16, 20, 25])
  for zone in ["Asia/Tokyo", "Europe/Madrid", "America/New_York"] {
    let cal = CivilCalendar.gregorian(timeZone: TimeZone(identifier: zone)!)
    let midnight = CivilCalendar.date(2027, 1, 1, 0, 0, 0, calendar: cal)
    let dates = ReminderStage.allCases.map { stage in
      var parts = stage.components
      parts.calendar = cal
      parts.year = stage == .midnight ? 2027 : 2026
      return cal.date(from: parts)!.timeIntervalSince(midnight)
    }
    #expect(dates == [-108000, -21600, -3600, -600, -120, 0])
  }
}
