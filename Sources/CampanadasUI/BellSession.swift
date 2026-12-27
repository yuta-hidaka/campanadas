#if os(iOS)
  @preconcurrency import ActivityKit
  import AVFoundation
  import CampanadasCore
  import UIKit
  import UserNotifications

  @MainActor
  final class BellSession: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var run: Crossing?
    @Published private(set) var finished = false
    @Published private(set) var message = ""
    @Published private(set) var reminder = false
    @Published var muted = false {
      didSet { player?.volume = muted ? 0 : 1 }
    }
    private var player: AVAudioPlayer?
    private var liveID: String?
    private var live: Activity<BellAttributes>? {
      Activity<BellAttributes>.activities.first { $0.id == liveID }
    }
    private var refresh: Task<Void, Never>?
    private var lastCount = -1
    private let center = UNUserNotificationCenter.current()
    private let reminderID = "campanadas.reminder"
    @Published private(set) var scheduling = false
    private let previewID = "campanadas.preview."
    private var previewIDs: [String] { ReminderStage.allCases.map { previewID + $0.rawValue } }
    private var annualIDs: [String] {
      ReminderStage.allCases.map { reminderID + "." + $0.rawValue }
    }

    func restore() async {
      let pending = await center.pendingNotificationRequests()
      reminder = pending.contains { annualIDs.contains($0.identifier) }
      if pending.contains(where: { $0.identifier == reminderID }) {
        center.removePendingNotificationRequests(withIdentifiers: [reminderID])
        if !reminder { await toggleReminder(test: false) }
      }
      if liveID == nil {
        liveID =
          Activity<BellAttributes>.activities.first {
            $0.attributes.midnight > Date() && $0.activityState == .active
              && !$0.attributes.practice
          }?.id
      }
      for old in Activity<BellAttributes>.activities where old.id != liveID {
        if #available(iOS 26, *), old.activityState == .pending && reminder { continue }
        await old.end(nil, dismissalPolicy: .immediate)
      }
      if reminder { await scheduleEvening() }
      guard run == nil, let date = UserDefaults.standard.object(forKey: "crossingStart") as? Date
      else { return }
      let crossing = Crossing(
        midnight: date.addingTimeInterval(25),
        practice: UserDefaults.standard.bool(forKey: "practice"))
      if Date().timeIntervalSince(date) < 71 && date <= Date() {
        start(crossing)
      } else {
        UserDefaults.standard.removeObject(forKey: "crossingStart")
      }
    }

    func toggleReminder(test: Bool) async {
      guard !scheduling, run == nil else { return }
      scheduling = true
      defer { scheduling = false }
      if reminder && !test {
        center.removePendingNotificationRequests(withIdentifiers: annualIDs)
        reminder = false
        if #available(iOS 26, *) {
          for activity in Activity<BellAttributes>.activities
          where activity.activityState == .pending {
            await activity.end(nil, dismissalPolicy: .immediate)
          }
        }
        message = ""
        return
      }
      let ids = test ? previewIDs : annualIDs
      do {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
          message = localized("allow")
          return
        }
        guard run == nil else { return }
        let startDate = Date()
        for (stage, id) in zip(ReminderStage.allCases, ids) {
          let content = UNMutableNotificationContent()
          content.title = test ? "Las Campanadas · " + localized("practice") : "Las Campanadas"
          content.body = localized("alert." + stage.rawValue)
          if stage != .midnight { content.sound = .default }
          let trigger: UNNotificationTrigger
          if test {
            let delay = startDate.addingTimeInterval(Double(stage.previewSecond))
              .timeIntervalSinceNow
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delay), repeats: false)
          } else {
            trigger = UNCalendarNotificationTrigger(dateMatching: stage.components, repeats: true)
          }
          try await center.add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
        if test {
          start(Crossing(midnight: startDate.addingTimeInterval(25), practice: true))
          if message.isEmpty { message = localized("scheduled") }
        } else {
          reminder = true
          message = localized("enabled")
          await scheduleEvening()
        }
      } catch {
        center.removePendingNotificationRequests(withIdentifiers: ids)
        message = error.localizedDescription
      }
    }

    // The system alert that starts the scheduled activity replaces the 18:00 notification.
    private func scheduleEvening() async {
      guard #available(iOS 26, *), reminder, run == nil,
        UIApplication.shared.applicationState == .active,
        let midnight = CivilCalendar.gregorian().dateInterval(of: .year, for: Date())?.end
      else { return }
      let start = midnight.addingTimeInterval(-21600)
      guard start > Date() else { return }
      let id = reminderID + "." + ReminderStage.evening.rawValue
      for activity in Activity<BellAttributes>.activities where activity.activityState == .pending {
        if activity.attributes.midnight == midnight {
          center.removePendingNotificationRequests(withIdentifiers: [id])
          return
        }
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      let body = localized("alert.evening")
      do {
        _ = try Activity<BellAttributes>.request(
          attributes: BellAttributes(Crossing(midnight: midnight, practice: false)),
          content: ActivityContent(state: .init(grapes: 12), staleDate: midnight),
          pushType: nil, style: .standard,
          alertConfiguration: AlertConfiguration(
            title: "Las Campanadas", body: "\(body)", sound: .default),
          start: start)
        center.removePendingNotificationRequests(withIdentifiers: [id])
      } catch {
        let content = UNMutableNotificationContent()
        content.title = "Las Campanadas"
        content.body = body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
          dateMatching: ReminderStage.evening.components, repeats: true)
        do {
          try await center.add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        } catch { message = error.localizedDescription }
      }
    }

    func showCountdown(at now: Date) {
      guard run == nil, UIApplication.shared.applicationState == .active else { return }
      let face = ClockFace(date: now)
      guard face.month == 12, face.day == 31, face.hour >= 18,
        let midnight = CivilCalendar.gregorian().dateInterval(of: .year, for: now)?.end
      else { return }
      showLive(Crossing(midnight: midnight, practice: false))
    }

    private func showLive(_ crossing: Crossing) {
      if let existing = Activity<BellAttributes>.activities.first(where: {
        $0.activityState == .active && $0.attributes.practice == crossing.practice
          && abs($0.attributes.midnight.timeIntervalSince(crossing.midnight)) < 1
      }) {
        liveID = existing.id
        return
      }
      if let current = live {
        Task { await current.end(nil, dismissalPolicy: .immediate) }
      }
      guard ActivityAuthorizationInfo().areActivitiesEnabled else {
        message = localized("allowLive")
        return
      }
      do {
        liveID = try Activity.request(
          attributes: BellAttributes(crossing),
          content: ActivityContent(
            state: .init(grapes: crossing.grapes(at: Date())),
            staleDate: crossing.midnight), pushType: nil
        ).id
      } catch { message = error.localizedDescription }
    }

    func becameActive() async {
      #if DEBUG
        if run?.practice == true {
          let delivered = await center.deliveredNotifications().map { $0.request.identifier }.filter
          { previewIDs.contains($0) }
          print("Rehearsal deliveries", delivered.sorted())
        }
      #endif
      if reminder && !scheduling && run == nil { await scheduleEvening() }
      guard let run, !finished else { return }
      let elapsed = Date().timeIntervalSince(run.start)
      guard elapsed >= 0, let player else { return }
      #if DEBUG
        print("Resume audio", player.isPlaying, player.currentTime, elapsed)
      #endif
      if elapsed >= player.duration {
        complete()
      } else if !player.isPlaying || abs(player.currentTime - elapsed) > 1 {
        do {
          try AVAudioSession.sharedInstance().setActive(true)
          player.currentTime = elapsed
          if !player.play() { throw CocoaError(.fileReadUnknown) }
        } catch {
          stop()
          message = error.localizedDescription
        }
      }
    }

    func start(_ crossing: Crossing) {
      guard run == nil else { return }
      message = ""
      do {
        guard let url = Bundle.module.url(forResource: "Crossing", withExtension: "m4a") else {
          throw CocoaError(.fileNoSuchFile)
        }
        let audio = try AVAudioPlayer(contentsOf: url)
        audio.volume = muted ? 0 : 1
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        audio.delegate = self
        audio.prepareToPlay()
        audio.currentTime = max(0, Date().timeIntervalSince(crossing.start))
        guard audio.play() else { throw CocoaError(.fileReadUnknown) }
        player = audio
        run = crossing
        finished = false
        UserDefaults.standard.set(crossing.start, forKey: "crossingStart")
        UserDefaults.standard.set(crossing.practice, forKey: "practice")
        let end = crossing.start.addingTimeInterval(audio.duration)
        showLive(crossing)
        refresh = Task { [weak self] in
          while !Task.isCancelled {
            let count = crossing.grapes(at: Date())
            if count != self?.lastCount {
              self?.lastCount = count
              await self?.live?.update(ActivityContent(state: .init(grapes: count), staleDate: end))
            }
            try? await Task.sleep(for: .milliseconds(250))
          }
        }
      } catch {
        stop()
        message = error.localizedDescription
      }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ audio: AVAudioPlayer, successfully flag: Bool) {
      let id = ObjectIdentifier(audio)
      Task { @MainActor [weak self] in
        guard let self, let current = self.player, ObjectIdentifier(current) == id else { return }
        if flag {
          self.complete()
        } else {
          self.stop()
          self.message = localized("audioError")
        }
      }
    }

    private func releaseAudio() {
      refresh?.cancel()
      refresh = nil
      player?.stop()
      player = nil
      lastCount = -1
      UserDefaults.standard.removeObject(forKey: "crossingStart")
      try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func complete() {
      guard !finished else { return }
      finished = true
      releaseAudio()
      if let id = liveID {
        Task {
          await Activity<BellAttributes>.activities.first(where: { $0.id == id })?.end(
            ActivityContent(state: .init(grapes: 0), staleDate: nil),
            dismissalPolicy: .after(Date().addingTimeInterval(45)))
        }
      }
    }

    func stop() {
      releaseAudio()
      center.removePendingNotificationRequests(withIdentifiers: previewIDs)
      center.removeDeliveredNotifications(withIdentifiers: previewIDs)
      message = ""
      if let id = liveID {
        Task {
          await Activity<BellAttributes>.activities.first(where: { $0.id == id })?.end(
            nil, dismissalPolicy: .immediate)
        }
      }
      liveID = nil
      run = nil
      finished = false
    }
  }
#endif
