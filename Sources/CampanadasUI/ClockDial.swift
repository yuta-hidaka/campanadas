import CampanadasCore
import SwiftUI

enum ClockPalette {
  static let night = Color(red: 12 / 255, green: 25 / 255, blue: 46 / 255)
  static let gold = Color(red: 0.96, green: 0.80, blue: 0.54)
  static let paper = Color.white
  static let ink = Color(red: 0.94, green: 0.91, blue: 0.82)
  static let grape = Color(red: 170 / 255, green: 207 / 255, blue: 83 / 255)
  static let ring = Color(red: 0.83, green: 0.85, blue: 0.81)
  static let quiet = Color(red: 0.54, green: 0.56, blue: 0.52)
}

struct ClockDial: View {
  var face: ClockFace
  var diameter: CGFloat = 300

  var body: some View {
    ZStack {
      layer("ClockFace")
      layer("HourHand").rotationEffect(.degrees(face.shortHand))
      layer("MinuteHand").rotationEffect(.degrees(face.longHand))
      layer("SecondHand")
        .rotationEffect(.degrees(face.secondTickAngle))
        .transaction {
          $0.animation = nil
          $0.disablesAnimations = true
        }
      layer("ClockPin")
    }
    .aspectRatio(1, contentMode: .fit)
    .frame(maxWidth: diameter)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(String(format: "%02d:%02d:%02d", face.hour, face.minute, face.second))
  }

  private func layer(_ name: String) -> some View {
    Image(name, bundle: .module).resizable().aspectRatio(contentMode: .fit)
  }
}
