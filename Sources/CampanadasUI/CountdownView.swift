import CampanadasCore
import SwiftUI

struct CountdownView: View {
  let time: NewYearCountdown
  var body: some View {
    VStack(spacing: 8) {
      Text(String(format: localized("until"), time.year))
        .font(.headline)
        .accessibilityIdentifier("until-year")
      HStack(spacing: 4) {
        if time.days > 0 { unit(time.days, "days") }
        unit(time.hours, "hours")
        unit(time.minutes, "minutes")
        unit(time.seconds, "seconds")
      }
      .frame(maxWidth: 360)
    }
    .padding(.horizontal, 12)
  }

  private func unit(_ value: Int, _ key: String) -> some View {
    VStack(spacing: 3) {
      Text(String(format: "%02d", value))
        .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
        .foregroundStyle(Color(red: 0.11, green: 0.15, blue: 0.22))
        .accessibilityIdentifier("count-" + key)
      Text(localized(key)).font(.subheadline.weight(.medium)).foregroundStyle(ClockPalette.ink)
    }
    .lineLimit(1).minimumScaleFactor(0.7)
    .frame(maxWidth: .infinity)
  }
}
