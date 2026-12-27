#if os(iOS)
  import GoogleMobileAds
  import OSLog
  import SwiftUI
  import UserMessagingPlatform

  @MainActor
  final class BannerAdState: ObservableObject {
    @Published var canShow = false
    @Published var loaded = false
    @Published var privacyOptionsRequired = false
    private var started = false
    private var sdkStarted = false
    private var preparing = false
    private var consentUpdateFailed = false
    #if DEBUG && targetEnvironment(simulator)
      @Published var injectedFailure = false
      @Published var injectedConsentFailure = false
    #endif
    private let log = Logger(subsystem: "com.yuta322.campanadas", category: "ads")

    func prepare() async {
      guard !started else { return }
      started = true
      preparing = true
      defer { preparing = false }
      #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-testConsentFailure"), !injectedConsentFailure {
          injectedConsentFailure = true
          consentUpdateFailed = true
          return
        }
      #endif
      do {
        try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
        guard !Task.isCancelled else {
          started = false
          return
        }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        try await ConsentForm.loadAndPresentIfRequired(from: nil)
        consentUpdateFailed = false
      } catch {
        consentUpdateFailed = true
        log.error("Consent update or form failed: \((error as NSError).code)")
      }
      guard !Task.isCancelled else {
        started = false
        return
      }
      privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
      log.notice("Consent status: \(ConsentInformation.shared.consentStatus.rawValue); can request: \(ConsentInformation.shared.canRequestAds)")
      await startIfAllowed()
    }

    private func startIfAllowed() async {
      guard ConsentInformation.shared.canRequestAds else {
        log.notice("Ads disabled: consent does not permit requests")
        canShow = false
        return
      }
      if !sdkStarted {
        await MobileAds.shared.start()
        sdkStarted = true
        log.notice("Ad SDK initialized; consent permits requests")
      }
      canShow = true
    }

    func showPrivacyOptions() async {
      do {
        try await ConsentForm.presentPrivacyOptionsForm(from: nil)
      } catch {
        log.error("Privacy options failed: \((error as NSError).code)")
      }
      await startIfAllowed()
    }

    func recoverOnForeground() async {
      guard started, !preparing, !canShow else { return }
      if consentUpdateFailed {
        started = false
        await prepare()
      } else {
        await startIfAllowed()
      }
    }

    func bannerFailed() {
      loaded = false
      canShow = false
    }
  }

  struct BannerAd: UIViewRepresentable {
    let isRehearsal: Bool
    let state: BannerAdState

    func makeUIView(context: Context) -> BannerView {
      let banner = VisibleBanner(adSize: AdSizeBanner)
      #if DEBUG || targetEnvironment(simulator)
        banner.adUnitID = "ca-app-pub-3940256099942544/2435281174"
      #else
        banner.adUnitID = isRehearsal
          ? "ca-app-pub-3940256099942544/2435281174"
          : "ca-app-pub-8220669417943263/1171112255"
      #endif
      banner.delegate = context.coordinator
      return banner
    }

    func updateUIView(_ view: BannerView, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(state: state) }

    final class VisibleBanner: BannerView {
      private var requested = false
      private let log = Logger(subsystem: "com.yuta322.campanadas", category: "ads")

      override func didMoveToWindow() {
        super.didMoveToWindow()
        requestWhenVisible()
      }

      override func layoutSubviews() {
        super.layoutSubviews()
        requestWhenVisible()
      }

      private func requestWhenVisible() {
        guard !requested, window != nil, bounds.width >= 320, bounds.height >= 50 else { return }
        requested = true
        #if DEBUG || targetEnvironment(simulator)
          log.notice("Requesting demo banner")
        #else
          log.notice("Requesting banner")
        #endif
        load(Request())
      }
    }

    @MainActor
    final class Coordinator: NSObject, BannerViewDelegate {
      let state: BannerAdState
      private let log = Logger(subsystem: "com.yuta322.campanadas", category: "ads")
      init(state: BannerAdState) { self.state = state }
      func bannerViewDidReceiveAd(_ bannerView: BannerView) {
        #if DEBUG && targetEnvironment(simulator)
          if ProcessInfo.processInfo.arguments.contains("-testBannerFailure"), !state.injectedFailure {
            state.injectedFailure = true
            state.bannerFailed()
            return
          }
        #endif
        state.loaded = true
        log.notice("Banner loaded")
      }
      func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
        log.error("Banner load failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code): \(error.localizedDescription, privacy: .public)")
        state.bannerFailed()
      }
    }
  }
#endif
