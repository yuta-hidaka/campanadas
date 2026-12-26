import CampanadasCore
import SwiftUI

#if os(iOS)
  import UIKit
#endif

public struct ChimeLoopView: View {
  @StateObject private var model: ChimeLoopModel

  #if os(iOS)
    @StateObject private var tip = TipPurchase()
    @Environment(\.scenePhase) private var phase
  #endif

  public init(player: (any ChimePlaying)? = nil) {
    let resolved = player ?? AVChimePlayer()
    _model = StateObject(wrappedValue: ChimeLoopModel(player: resolved))
  }

  public init(model: ChimeLoopModel) {
    _model = StateObject(wrappedValue: model)
  }

  public var body: some View {
    ZStack {
      ClockPalette.paper.ignoresSafeArea()
      ScrollView {
        VStack(spacing: 26) {
          Text(model.offersTip ? ChimeCopy.feliz : model.state.label)
            .font(.system(size: 22, weight: .semibold, design: .serif))
            .foregroundStyle(ClockPalette.ink)
            .multilineTextAlignment(.center)
            .lineSpacing(2)
            .padding(.top, 44)
            .accessibilityAddTraits(.updatesFrequently)
          if model.state.phase != .feliz && !model.offersTip {
            Text("\(model.state.grapes)")
              .font(.system(size: 72, weight: .bold, design: .rounded))
              .foregroundStyle(ClockPalette.ink)
              .accessibilityLabel("\(model.state.grapes) uvas")
          } else {
            Image(systemName: "party.popper.fill").font(.system(size: 68)).foregroundStyle(
              ClockPalette.grape)
          }
          ClockDial(face: model.face)

          #if os(iOS)
            if model.offersTip { TipButton(purchase: tip) }
          #endif
          Button(model.testTitle) {
            model.toggleTest()
          }
          .font(.system(size: 17, weight: .medium, design: .serif))
          .buttonStyle(.bordered)
          .tint(ClockPalette.quiet)
          .disabled(!model.canToggleTest)
          .accessibilityIdentifier("chime-test-toggle")
          .padding(.bottom, 28)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    #if os(iOS)
      .task { await NewYearTip.observe(tip) }
      .onChange(of: phase, initial: true) { _, value in
        UIApplication.shared.isIdleTimerDisabled = value == .active
      }
      .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    #endif
    .task {
      #if DEBUG && targetEnvironment(simulator)
        let start = Date()
        let rehearsal = ProcessInfo.processInfo.arguments.contains("-rehearseNewYear")
        let midnight = CivilCalendar.date(2027, 1, 1, 0, 0, 0, calendar: CivilCalendar.gregorian())
      #endif
      while !Task.isCancelled {
        var now = Date()
        #if DEBUG && targetEnvironment(simulator)
          if rehearsal { now = midnight.addingTimeInterval(now.timeIntervalSince(start) - 25) }
        #endif
        model.tick(now)
        try? await Task.sleep(for: .milliseconds(100))
      }
    }
  }
}
