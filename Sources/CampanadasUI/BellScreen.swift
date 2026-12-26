#if os(iOS)
  import CampanadasCore
  import SwiftUI
  import UIKit

  public struct BellScreen: View {
    @StateObject private var session = BellSession()
    @StateObject private var tip = TipPurchase()
    @Environment(\.scenePhase) private var phase
    @State private var selection: SupportSelection?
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
          VStack(spacing: 13) {
            if (test && showTipTest)
              || (storeTest && session.finished && session.run?.practice == true)
            {
              let next = CivilCalendar.gregorian().dateInterval(of: .year, for: now)?.end ?? now
              celebration(next)
              Button(localized("stop")) {
                showTipTest = false
                if session.run != nil { session.stop() }
              }.accessibilityIdentifier("end-test")
            } else if !test && face.isNewYearsDay && (session.run == nil || session.finished) {
              celebration(now, offerSupport: session.finished || face.afterNewYearFinale)
            } else if let run = session.run {
              let simulatedMidnight =
                CivilCalendar.gregorian().dateInterval(of: .year, for: run.start)?.end
                ?? run.midnight
              let display =
                run.practice
                ? simulatedMidnight
                  .addingTimeInterval(now.timeIntervalSince(run.midnight)) : now
              let stage = run.phase(at: now)
              if now >= run.midnight && stage != .feliz {
                Text(localized("happy")).font(.title2.bold())
              }
              Text(title(stage)).font(.title2.bold()).accessibilityIdentifier(
                "phase-" + String(describing: stage))
              if stage == .feliz {
                Image(systemName: "party.popper.fill").font(.system(size: 58)).foregroundStyle(
                  .green)
              } else if now >= run.midnight {
                Text("\(run.grapes(at:now))").font(
                  .system(size: 62, weight: .bold, design: .rounded))
              }
              ClockDial(face: ClockFace(date: display))
              if now < run.midnight {
                CountdownView(
                  time: NewYearCountdown(
                    now: display, target: run.practice ? simulatedMidnight : run.midnight))
              }
              if run.practice {
                Text(test ? localized("noCharge") : localized("practice")).font(.caption)
                Button(localized("stop")) { session.stop() }.accessibilityIdentifier("end-test")
                  .buttonStyle(
                    .bordered)
              }
            } else {
              Text("Las Campanadas").font(.largeTitle.bold())
              ClockDial(face: face)
              CountdownView(time: NewYearCountdown(now: now))
              Button {
                session.start(Crossing(midnight: Date().addingTimeInterval(25), practice: true))
              } label: {
                Label(
                  localized("start"), systemImage: "play.fill")
              }
              .accessibilityIdentifier("start-rehearsal").disabled(session.scheduling)
              .buttonStyle(.borderedProminent).controlSize(.large)
              Text(localized("hint")).font(
                .footnote)
              Button {
                Task { await session.toggleReminder(test: test) }
              } label: {
                Label(
                  session.reminder && !test
                    ? localized("cancelAlert")
                    : (test ? localized("testAlert") : localized("remind")), systemImage: "bell"
                )
              }.buttonStyle(.bordered).disabled(session.scheduling).accessibilityIdentifier(
                "alerts")
              if test {
                Button(localized("store")) { showTipTest.toggle() }.accessibilityIdentifier(
                  "test-store")
              }
            }
            if !session.message.isEmpty { Text(session.message).font(.footnote) }
          }
          .frame(maxWidth: .infinity).padding(.vertical, 18)
        }
        .onChange(of: Int(now.timeIntervalSince1970), initial: true) { _, _ in
          if test { return }
          if !face.isNewYearsDay && !storeTest && tip.canBuy { selection = nil }
          if face.second % 10 == 0 || face.second == 36 { session.showCountdown(at: now) }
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
      .sheet(item: $selection) { choice in
        SupportChoices(purchase: tip, products: choice.products, testing: choice.testing)
          .presentationDetents([.medium, .large])
      }
      .onChange(of: tip.state) { _, state in
        if state == .pending || state == .thanked || state == .unverified { selection = nil }
      }
      .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
      .preferredColorScheme(.light)
      .tint(Color(red: 0.20, green: 0.38, blue: 0.17))
      .task {
        await session.restore()
        if !test { session.showCountdown(at: Date()) }
        #if DEBUG
          if !test && storeTest {
            session.start(Crossing(midnight: Date().addingTimeInterval(25), practice: true))
          }
        #endif
      }
      .task { await NewYearTip.observe(tip) }
      .onChange(of: phase) { _, next in
        if next == .active {
          Task {
            await session.becameActive()
            if !test { session.showCountdown(at: Date()) }
          }
        }
      }
    }

    @ViewBuilder
    private func celebration(_ date: Date, offerSupport: Bool = true) -> some View {
      let year = CivilCalendar.gregorian().component(.year, from: date)
      VStack(spacing: 20) {
        Image(systemName: "party.popper.fill")
          .font(.system(size: 58)).foregroundStyle(.green).accessibilityHidden(true)
        Text(String(year)).font(.system(size: 64, weight: .bold, design: .rounded))
          .accessibilityIdentifier("celebration-year")
        Text(localized("happy")).font(.title.bold()).multilineTextAlignment(.center)
          .accessibilityIdentifier("phase-feliz")
        if offerSupport {
          TipButton(purchase: tip, showUnavailable: storeTest, selection: $selection)
          greeting(date)
        }
      }.padding(.horizontal).padding(.vertical, 36)
    }

    private func greeting(_ date: Date) -> some View {
      let year = CivilCalendar.gregorian().component(.year, from: date)
      return ShareLink(item: String(format: localized("greeting"), year)) {
        Label(localized("share"), systemImage: "square.and.arrow.up")
      }
      .buttonStyle(.bordered)
      .accessibilityIdentifier("share-greeting")
    }

    private func title(_ phase: ChimeState.Phase) -> String {
      switch phase {
      case .prepare: localized("prepare")
      case .cuartos: localized("cuartos")
      case .campanadas: localized("bells")
      case .feliz: localized("happy")
      }
    }
  }
#endif
