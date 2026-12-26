import CampanadasCore
import SwiftUI

enum ClockPalette {
  static let paper = Color.white
  static let ink = Color(red: 0.36, green: 0.38, blue: 0.34)
  static let grape = Color(red: 170 / 255, green: 207 / 255, blue: 83 / 255)
  static let ring = Color(red: 0.83, green: 0.85, blue: 0.81)
  static let quiet = Color(red: 0.54, green: 0.56, blue: 0.52)
}

struct ClockDial: View {
  var face: ClockFace
  private let navy = Color(red: 0.09, green: 0.13, blue: 0.20)
  private let copper = Color(red: 0.65, green: 0.17, blue: 0.10)
  private let brass = Color(red: 0.69, green: 0.48, blue: 0.23)
  private let cream = Color(red: 1, green: 0.97, blue: 0.87)

  var body: some View {
    ZStack {
      Circle().fill(navy).shadow(color: .black.opacity(0.24), radius: 9, y: 6)
      Circle().strokeBorder(
        AngularGradient(colors: [brass, cream, brass, cream, brass], center: .center), lineWidth: 5
      ).padding(3)
      Circle().fill(
        RadialGradient(
          colors: [.white, cream, brass.opacity(0.78)], center: .center, startRadius: 4,
          endRadius: 158)
      ).padding(10)
      Circle().stroke(navy.opacity(0.65), lineWidth: 0.7).padding(16)
      ForEach(0..<60, id: \.self) { n in
        let major = n.isMultiple(of: 5)
        Rectangle().fill(navy)
          .frame(width: major ? 2.6 : 1, height: major ? 11 : 5)
          .offset(y: major ? -126 : -129)
          .rotationEffect(.degrees(Double(n) * 6))
      }
      ForEach(1..<13, id: \.self) { n in
        Text("\(n)").font(.system(size: 23, weight: .semibold, design: .serif))
          .foregroundStyle(navy)
          .offset(x: 105 * sin(Double(n) * Double.pi / 6), y: -105 * cos(Double(n) * Double.pi / 6))
      }
      hand(71, 7, face.shortHand)
      hand(112, 4.5, face.longHand)
      ZStack {
        Rectangle().fill(copper).frame(width: 1.5, height: 151).offset(y: -49)
        Circle().stroke(copper, lineWidth: 2).frame(width: 9, height: 9).offset(y: 25)
      }.rotationEffect(.degrees(face.secondAngle))
      Circle().fill(navy).frame(width: 15, height: 15)
      Circle().fill(brass).frame(width: 9, height: 9)
      Circle().fill(cream).frame(width: 3, height: 3)
    }
    .frame(width: 300, height: 300)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(String(format: "%02d:%02d:%02d", face.hour, face.minute, face.second))
  }

  private func hand(_ length: CGFloat, _ width: CGFloat, _ angle: Double) -> some View {
    Capsule().fill(navy).frame(width: width, height: length + 12)
      .offset(y: (12 - length) / 2)
      .rotationEffect(.degrees(angle))
      .shadow(color: .black.opacity(0.20), radius: 1, y: 1)
  }
}
