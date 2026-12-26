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
    private var player: AVAudioPlayer?
    private var liveID: String?
    private var live: Activity<BellAttributes>? {
      Activity<BellAttributes>.activities.first { $0.id == liveID }
    }
    private var refresh: Task<Void, Never>?
    private var lastCount = -1
    private let center = UNUserNotificationCenter.current()
    private let reminderID = "campanadas.reminder"
    private let completionID = "campanadas.finished"

    func restore() async {
      reminder = await center.pendingNotificationRequests().contains { $0.identifier == reminderID }
      for old in Activity<BellAttributes>.activities where old.id != live?.id {
        await old.end(nil, dismissalPolicy: .immediate)
      }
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
      reminder = await center.pendingNotificationRequests().contains { $0.identifier == reminderID }
      if reminder {
        center.removePendingNotificationRequests(withIdentifiers: [reminderID])
        reminder = false
        return
      }
      do {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
          message = "通知を許可してください / Activa las notificaciones"
          return
        }
        let content = UNMutableNotificationContent()
        content.title = "Las Campanadas"
        content.body =
          test
          ? "通知テストです。タップして年越しを始めましょう。"
          : "¡Prepara las uvas! Abre la app para escuchar las campanadas."
        content.sound = .default
        let trigger: UNNotificationTrigger
        if test {
          trigger = UNTimeIntervalNotificationTrigger(timeInterval: 8, repeats: false)
        } else {
          trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(
              calendar: CivilCalendar.gregorian(), month: 12, day: 31, hour: 23, minute: 58),
            repeats: true)
        }
        try await center.add(
          UNNotificationRequest(identifier: reminderID, content: content, trigger: trigger))
        reminder = true
        message = test ? "8秒後に通知します。ホーム画面に戻ってください。" : "31 dic · 23:58"
      } catch { message = error.localizedDescription }
    }

    func becameActive() async {
      reminder = await center.pendingNotificationRequests().contains { $0.identifier == reminderID }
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
        if ActivityAuthorizationInfo().areActivitiesEnabled {
          do {
            liveID = try Activity.request(
              attributes: BellAttributes(crossing),
              content: ActivityContent(
                state: .init(grapes: crossing.grapes(at: Date())), staleDate: end), pushType: nil
            ).id
          } catch { message = error.localizedDescription }
        }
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
        if reminder && !crossing.practice {
          let content = UNMutableNotificationContent()
          content.title = "¡Feliz Año Nuevo!"
          content.body = "¡Han sonado las doce campanadas!"
          let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, end.timeIntervalSinceNow), repeats: false)
          center.add(
            UNNotificationRequest(identifier: completionID, content: content, trigger: trigger),
            withCompletionHandler: nil)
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
          self.message = "Error de audio"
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
      center.removePendingNotificationRequests(withIdentifiers: [completionID])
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
