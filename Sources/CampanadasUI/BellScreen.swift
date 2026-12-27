#if os(iOS)
  import CampanadasCore
  import SwiftUI
  import UIKit

  public struct BellScreen: View {
    @StateObject private var session = BellSession()
    @StateObject private var tip = TipPurchase()
    @StateObject private var ads = BannerAdState()
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showTipTest = false
    @State private var showClock = false
    @State private var wasBackgrounded = false
    private let test: Bool
    private var storeTest: Bool {
      #if DEBUG
        return test || ProcessInfo.processInfo.arguments.contains("-rehearseNewYear")
      #else
        return test
      #endif
    }

    public init(test: Bool = false) { self.test = test }

    private var wide: Bool { widthClass == .regular }

    public var body: some View {
      TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
        let now = timeline.date
        let face = ClockFace(date: displayDate(now))
        GeometryReader { size in
          if dynamicTypeSize.isAccessibilitySize {
            ScrollView {
              screenContent(now: now, face: face, size: size.size)
            }
          } else {
            screenContent(now: now, face: face, size: size.size)
              .frame(height: size.size.height)
          }
        }
        .background { StarField().ignoresSafeArea() }
        .foregroundStyle(Color(red: 0.96, green: 0.93, blue: 0.84))
        .onChange(of: Int(now.timeIntervalSince1970), initial: true) { _, _ in
          if test { return }
          if !face.isNewYearsDay { showClock = false }
          let face = ClockFace(date: now)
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
      .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
      .preferredColorScheme(.dark)
      .tint(ClockPalette.gold)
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
        if next == .background { wasBackgrounded = true }
        if next == .active {
          let recoverAds = wasBackgrounded
          wasBackgrounded = false
          Task {
            await session.becameActive()
            if !test { session.showCountdown(at: Date()) }
            if recoverAds { await ads.recoverOnForeground() }
          }
        }
      }
    }

    private func screenContent(now: Date, face: ClockFace, size: CGSize) -> some View {
      VStack(spacing: size.height < 700 ? 3 : (wide ? 16 : 9)) {
        header
        if test && showTipTest {
          let next = CivilCalendar.gregorian().dateInterval(of: .year, for: now)?.end ?? now
          celebration(next, height: size.height, offerSupport: true)
          Button {
            showTipTest = false
            if session.run != nil { session.stop() }
          } label: {
            Text(localized("stop")).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
          }.accessibilityIdentifier("end-test")
        } else if session.finished && session.run?.practice == true {
          let next = CivilCalendar.gregorian().dateInterval(of: .year, for: now)?.end ?? now
          Text(localized("practice")).font(.caption)
          celebration(next, height: size.height, offerSupport: true)
          Button { session.stop() } label: {
            Text(localized("stop")).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
          }.accessibilityIdentifier("end-test")
        } else if !test && !showClock && face.isNewYearsDay && (session.run == nil || session.finished) {
          celebration(displayDate(now), height: size.height, offerSupport: session.finished || face.afterNewYearFinale, allowClock: true)
        } else if let run = session.run, !session.finished {
          running(run, now: now, size: size)
        } else {
          waiting(now: now, face: face, size: size)
        }
        if !session.message.isEmpty { Text(session.message).font(.footnote) }
        if session.run == nil || session.finished { legalLinks }
      }
      .frame(maxWidth: .infinity)
    }

    private func waiting(now: Date, face: ClockFace, size: CGSize) -> some View {
      let shouldShowAd = ads.canShow && !isNewYearFinalMinutes(face)
      return VStack(spacing: size.height < 700 ? 4 : (wide ? 16 : 9)) {
        if face.isNewYearsDay && showClock {
          Button { showClock = false } label: {
            Text(localized("backToCelebration")).frame(minHeight: 44).contentShape(Rectangle())
          }
        }
        CountdownView(time: NewYearCountdown(now: now))
        ClockDial(face: ClockFace(date: now), diameter: min(size.width * 0.75, size.height * (shouldShowAd ? (size.height < 700 ? 0.20 : 0.23) : (size.height < 700 ? 0.26 : 0.32)), wide ? 420 : 310))
        Text(localized("prepare")).font(.subheadline.weight(.semibold))
        grapes(remaining: 12)
        castle(midnight: false, maxHeight: size.height * (size.height < 700 ? 0.10 : 0.14))
        Button {
          session.start(Crossing(midnight: Date().addingTimeInterval(25), practice: true))
        } label: {
          Label(localized("start"), systemImage: "play.fill")
            .frame(maxWidth: 345, minHeight: 30)
            .foregroundStyle(ClockPalette.night)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("start-rehearsal").disabled(session.scheduling)
        #if DEBUG && targetEnvironment(simulator)
        .accessibilityValue(ads.injectedConsentFailure ? "consent-test-failed" : (ads.injectedFailure ? "ad-test-failed" : ""))
        #endif
        .buttonStyle(.borderedProminent).controlSize(.large)
        Text(localized("hint")).font(.footnote)
        if shouldShowAd {
          BannerAd(isRehearsal: test, state: ads)
            .frame(width: 320, height: 50)
            .accessibilityIdentifier("ad-banner")
            .accessibilityValue(ads.loaded ? "loaded" : "loading")
        }
        if test {
          Button(localized("store")) { showTipTest.toggle() }.accessibilityIdentifier("test-store")
        }
      }
      .task {
        #if targetEnvironment(simulator)
          guard !ProcessInfo.processInfo.arguments.contains("-campanadasStoreCapture") else { return }
        #endif
        if !isNewYearFinalMinutes(face) { await ads.prepare() }
      }
    }

    private func isNewYearFinalMinutes(_ face: ClockFace) -> Bool {
      face.month == 12 && face.day == 31 && face.hour == 23 && face.minute >= 55
    }

    private func running(_ run: Crossing, now: Date, size: CGSize) -> some View {
      let simulatedMidnight = CivilCalendar.gregorian().dateInterval(of: .year, for: run.start)?.end ?? run.midnight
      let display = run.practice ? simulatedMidnight.addingTimeInterval(now.timeIntervalSince(run.midnight)) : now
      let stage = run.phase(at: now)
      let remaining = run.grapes(at: now)
      let chiming = now >= run.midnight && stage == .campanadas
      let clock = ClockFace(date: display)
      return VStack(spacing: size.height < 700 ? 4 : (wide ? 16 : 9)) {
        if now >= run.midnight {
          Text(localized("happy")).font(.headline).foregroundStyle(ClockPalette.gold)
          Text(String(format: "%02d:%02d:%02d", clock.hour, clock.minute, clock.second))
            .font(.title.bold().monospacedDigit()).accessibilityIdentifier("midnight-clock")
        } else {
          CountdownView(time: NewYearCountdown(now: display, target: run.practice ? simulatedMidnight : run.midnight))
        }
        ClockDial(face: clock, diameter: min(size.width * 0.75, size.height * 0.32, wide ? 420 : 310))
          .overlay { if now >= run.midnight { Fireworks(surroundingDial: true) } }
        Text(title(stage)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
          .accessibilityIdentifier("phase-" + String(describing: stage))
        grapes(remaining: remaining, ringing: chiming)
        castle(midnight: now >= run.midnight, maxHeight: size.height * 0.14)
        if chiming {
          Text(String(format: localized("bellNumber"), min(12, 13 - remaining)))
            .font(.title2.bold()).foregroundStyle(ClockPalette.gold)
        }
        if run.practice {
          Text(test ? localized("noCharge") : localized("practice")).font(.caption)
          Button(localized("stop")) { session.stop() }.accessibilityIdentifier("end-test")
            .buttonStyle(.bordered)
        }
      }
    }

    private var header: some View {
      HStack(spacing: 4) {
        Button {
          Task { await session.toggleReminder(test: test) }
        } label: {
          Image(systemName: session.reminder ? "bell.fill" : "bell")
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(localized(
          test ? "testAlert" : (session.reminder ? "cancelAlert" : "remind")))
        .accessibilityIdentifier("alerts")
        .disabled(session.scheduling || session.run != nil)
        Spacer(minLength: 0)
        Text("Las Campanadas").font(.system(wide ? .largeTitle : .title2, design: .serif).bold())
          .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 0)
        Button {
          session.muted.toggle()
        } label: {
          Image(systemName: session.muted ? "speaker.slash" : "speaker.wave.2")
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(localized(session.muted ? "enableSound" : "muteSound"))
        .accessibilityIdentifier("sound")
      }
      .buttonStyle(.plain)
      .frame(maxWidth: wide ? 565 : 410)
      .padding(.horizontal, 14)
    }

    private func displayDate(_ date: Date) -> Date {
      #if DEBUG
        // Preview the real January 1 screen without changing OS time or scheduling.
        if ProcessInfo.processInfo.arguments.contains("-campanadasPreviewJanuaryFirst") {
          let calendar = CivilCalendar.gregorian()
          #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.arguments.contains("-campanadasStoreCapture"),
               let next = calendar.dateInterval(of: .year, for: date)?.end {
              // Capture the actual post-chime, pre-support state without changing system time.
              return next.addingTimeInterval(40)
            }
          #endif
          let year = calendar.component(.year, from: date)
          return calendar.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12)) ?? date
        }
      #endif
      return date
    }

    private var legalLinks: some View {
      HStack(spacing: 4) { legalLinkItems }
      .font(.footnote)
      .padding(.horizontal, 16)
    }

    @ViewBuilder private var legalLinkItems: some View {
      ForEach(["privacy", "terms", "support"], id: \.self) { page in
        Link(destination: URL(string: "https://campanadas.netlify.app/\(page)/")!) {
          Text(localized("legal." + page))
            .underline()
            .foregroundStyle(ClockPalette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: 44, minHeight: 44)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("legal-" + page)
      }
      if ads.privacyOptionsRequired {
        Button(localized("adPrivacy")) { Task { await ads.showPrivacyOptions() } }
          .frame(minWidth: 44, minHeight: 44)
          .frame(maxWidth: .infinity)
          .accessibilityIdentifier("ad-privacy-options")
      }
    }

    @ViewBuilder
    private func celebration(_ date: Date, height: CGFloat, offerSupport: Bool = true, allowClock: Bool = false) -> some View {
      let year = CivilCalendar.gregorian().component(.year, from: date)
      let compact = height < 700
      VStack(spacing: compact ? 2 : 8) {
        Text(localized("happy")).font(.system(.title, design: .serif).bold()).multilineTextAlignment(.center)
          .padding(.horizontal, 12)
          .accessibilityIdentifier("phase-feliz")
        ZStack {
          Fireworks(height: compact ? 62 : 100)
          Text(String(year)).font(.system(size: compact ? 54 : (wide ? 106 : 84), weight: .regular, design: .serif))
            .foregroundStyle(ClockPalette.gold)
            .accessibilityIdentifier("celebration-year")
        }
        castle(midnight: true, maxHeight: compact ? 42 : 90)
        if offerSupport {
          TipButton(purchase: tip, showUnavailable: storeTest, compact: compact)
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { celebrationActions(date, allowClock: allowClock) }
            VStack(spacing: 4) { celebrationActions(date, allowClock: allowClock) }
          }
          .padding(.horizontal, 16)
        }
      }
    }

    @ViewBuilder
    private func celebrationActions(_ date: Date, allowClock: Bool) -> some View {
      greeting(date)
      if allowClock {
        Button { showClock = true } label: {
          Text(localized("backToClock")).frame(minHeight: 44).contentShape(Rectangle())
        }
      }
    }

    private func grapes(remaining: Int, ringing: Bool = false) -> some View {
      HStack(spacing: wide ? 10 : 5) {
        ForEach(0..<12, id: \.self) { index in
          let eaten = index < 12 - remaining
          let current = ringing && index == 12 - remaining
          ZStack {
            if eaten {
              Circle().strokeBorder(ClockPalette.ink.opacity(0.45))
              Image(systemName: "checkmark").font(.system(size: 8, weight: .semibold))
            } else {
              Circle().fill(current ? ClockPalette.gold : ClockPalette.grape).padding(2)
              Capsule().fill(ClockPalette.grape).frame(width: 6, height: 3)
                .rotationEffect(.degrees(-40)).offset(x: 2, y: -7)
              if current { Circle().strokeBorder(ClockPalette.gold) }
            }
          }.frame(width: 17, height: 17)
        }
      }
      .foregroundStyle(ClockPalette.grape)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("\(remaining) / 12")
      .accessibilityIdentifier("grapes-remaining")
    }

    private func castle(midnight: Bool, maxHeight: CGFloat) -> some View {
      Image(midnight ? "CastleMidnight" : "Castle", bundle: .module)
        .resizable().aspectRatio(contentMode: .fit)
        .frame(maxWidth: wide ? 560 : 390)
        .frame(maxHeight: maxHeight)
        .accessibilityHidden(true)
    }

    private func greeting(_ date: Date) -> some View {
      let year = CivilCalendar.gregorian().component(.year, from: date)
      return ShareLink(item: String(format: localized("greeting"), year)) {
        Label(localized("share"), systemImage: "square.and.arrow.up")
      }
      .buttonStyle(.borderless)
      .frame(minHeight: 44)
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

  private struct Fireworks: View {
    var surroundingDial = false
    var height: CGFloat = 125
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
      GeometryReader { space in
        burst("FireworkGold", width: space.size.width * 0.42)
          .position(x: space.size.width * 0.08, y: space.size.height * 0.24)
        burst("FireworkCoral", width: space.size.width * 0.44)
          .position(x: space.size.width * 0.94, y: space.size.height * 0.56)
        burst("FireworkGreen", width: space.size.width * 0.27)
          .position(x: space.size.width * 0.22, y: space.size.height * 0.86)
      }
      .frame(height: surroundingDial ? nil : height)
      .frame(maxWidth: 530)
      .scaleEffect(reduceMotion || expanded ? 1 : 0.85)
      .opacity(reduceMotion || expanded ? 1 : 0.65)
      .onAppear {
        if !reduceMotion {
          withAnimation(.easeOut(duration: 1.2)) { expanded = true }
        }
      }
      .accessibilityHidden(true)
      .allowsHitTesting(false)
    }

    private func burst(_ name: String, width: CGFloat) -> some View {
      Image(name, bundle: .module).resizable().scaledToFit().frame(width: width)
    }
  }

  private struct StarField: View {
    var body: some View {
      Canvas { context, size in
        for i in 0..<110 {
          let x = noise(i * 3) * size.width
          let y = (0.13 + noise(i * 3 + 1) * 0.70) * size.height
          let r = 0.35 + noise(i * 3 + 2) * 0.85
          let color = (i % 4 == 0 ? ClockPalette.gold : ClockPalette.ink)
            .opacity(0.22 + noise(i + 1) * 0.44)
          context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(color))
        }
      }
      .background(ClockPalette.night)
      .accessibilityHidden(true)
    }

    private func noise(_ i: Int) -> CGFloat {
      let v = sin(Double(i) * 74.9 + 832) * 323422.11
      return v - floor(v)
    }
  }
#endif
