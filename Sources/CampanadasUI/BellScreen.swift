#if os(iOS)
  import CampanadasCore
  import SwiftUI
  import UIKit

  public struct BellScreen: View {
    @StateObject private var session = BellSession()
    @StateObject private var tip = TipPurchase()
    @Environment(\.scenePhase) private var phase
    @State private var showTipTest = false
    private let test: Bool
    private var storeTest: Bool {
      #if DEBUG
        return test || ProcessInfo.processInfo.arguments.contains("-rehearseNewYear")
      #else
        return test
      #endif
    }

    public init(test: Bool = false) { self.test = test }

    public var body: some View {
      TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
        let now = timeline.date
        let face = ClockFace(date: now)
        ScrollView {
          VStack(spacing: 18) {
            if let run = session.run {
              let display =
                run.practice
                ? CivilCalendar.date(2027, 1, 1, 0, 0, 0, calendar: CivilCalendar.gregorian())
                  .addingTimeInterval(now.timeIntervalSince(run.midnight)) : now
              let stage = run.phase(at: now)
              Text(title(stage)).font(.title2.bold())
              if stage == .feliz {
                Image(systemName: "party.popper.fill").font(.system(size: 58)).foregroundStyle(
                  .green)
              } else {
                Text("\(run.grapes(at:now))").font(
                  .system(size: 62, weight: .bold, design: .rounded))
              }
              ClockDial(face: ClockFace(date: display))
              if session.finished && (storeTest || (!run.practice && face.isNewYearsDay)) {
                TipButton(purchase: tip, showUnavailable: storeTest)
              }
              if run.practice {
                Text(test ? "StoreKit テスト・課金なし" : "TEST").font(.caption)
                Button(test ? "最初に戻る" : "Finalizar prueba") { session.stop() }.buttonStyle(
                  .bordered)
              }
            } else {
              Text("Las Campanadas").font(.largeTitle.bold())
              ClockDial(face: face)
              Button {
                session.start(Crossing(midnight: Date().addingTimeInterval(25), practice: true))
              } label: {
                Label(
                  test ? "TEST · 年越しを始める" : "TEST · Probar campanadas", systemImage: "play.fill")
              }
              .accessibilityIdentifier("start-rehearsal")
              .buttonStyle(.borderedProminent).controlSize(.large)
              Text(test ? "約72秒 · 開始後は画面をロックできます" : "72 s · Puedes bloquear la pantalla").font(
                .footnote)
              Button {
                Task { await session.toggleReminder(test: test) }
              } label: {
                Label(
                  session.reminder
                    ? (test ? "通知を取り消す" : "Quitar aviso")
                    : (test ? "通知テスト · 8秒後" : "Avisarme el 31 dic a las 23:58"), systemImage: "bell"
                )
              }.buttonStyle(.bordered)
              if test {
                Button("Appleの購入画面をテスト") { showTipTest.toggle() }.accessibilityIdentifier(
                  "test-store")
                if showTipTest { TipButton(purchase: tip, showUnavailable: true) }
              } else if face.isNewYearsDay && (face.hour > 0 || face.minute > 0) {
                Text(ChimeCopy.feliz)
                TipButton(purchase: tip)
              }
            }
            if !session.message.isEmpty { Text(session.message).font(.footnote) }
          }
          .frame(maxWidth: .infinity).padding(.vertical, 28)
        }
        .onChange(of: Int(now.timeIntervalSince1970), initial: true) { _, _ in
          if test { return }
          let keepAwake = face.month == 12 && face.day == 31 && face.hour == 23 && face.minute >= 55
          if UIApplication.shared.isIdleTimerDisabled != keepAwake {
            UIApplication.shared.isIdleTimerDisabled = keepAwake
          }
          if let run = session.run, !run.practice && !face.isNewYearsDay && now > run.midnight {
            session.stop()
          }
          if let offset = face.liveOffset, session.run?.practice == true, offset >= -24 {
            session.stop()
          }
          if session.run == nil, let offset = face.liveOffset {
            session.start(
              Crossing(
                midnight: Date(
                  timeIntervalSince1970: floor(now.timeIntervalSince1970) - Double(offset)),
                practice: false))
          }
        }
      }
      .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
      .preferredColorScheme(.light)
      .tint(Color(red: 0.20, green: 0.38, blue: 0.17))
      .task {
        await session.restore()
        #if DEBUG
          if !test && storeTest {
            session.start(Crossing(midnight: Date().addingTimeInterval(25), practice: true))
          }
        #endif
      }
      .task { await NewYearTip.observe(tip) }
      .onChange(of: phase) { _, next in
        if next == .active { Task { await session.becameActive() } }
      }
    }

    private func title(_ phase: ChimeState.Phase) -> String {
      switch phase {
      case .prepare: ChimeCopy.prepare
      case .cuartos: ChimeCopy.cuartos
      case .campanadas: ChimeCopy.campanadas
      case .feliz: ChimeCopy.feliz
      }
    }
  }
#endif
