import AVFoundation
import CampanadasCore

@MainActor
public protocol ChimePlaying: AnyObject {
  func perform(_ step: ChimeStep)
  var onFinaleEnded: (@MainActor (Bool) -> Void)? { get set }
}

public enum ChimeAudio {
  public static func resourceURL(for cue: ChimeCue) -> URL? {
    Bundle.module.url(forResource: cue.fileName, withExtension: "mp3")
  }
}

@MainActor
public final class AVChimePlayer: NSObject, ChimePlaying, AVAudioPlayerDelegate {
  public var onFinaleEnded: (@MainActor (Bool) -> Void)?
  private var active: [AVAudioPlayer] = []
  private weak var finale: AVAudioPlayer?

  public func perform(_ step: ChimeStep) {
    if step.stopAll || step.retirePrevious {
      finale = nil
      active.forEach { $0.stop() }
      active.removeAll()
    }
    for cue in step.cues {
      do {
        #if os(iOS)
          let session = AVAudioSession.sharedInstance()
          try session.setCategory(.playback)
          try session.setActive(true)
        #endif
        guard let url = ChimeAudio.resourceURL(for: cue) else { throw CocoaError(.fileNoSuchFile) }
        let player = try AVAudioPlayer(contentsOf: url)
        player.delegate = self
        guard player.play() else { throw CocoaError(.fileReadUnknown) }
        if cue == .cheer { finale = player }
        active.append(player)
      } catch {
        if cue == .cheer { onFinaleEnded?(false) }
        print("Playback failed for \(cue): \(error)")
      }
    }
  }

  nonisolated public func audioPlayerDidFinishPlaying(
    _ player: AVAudioPlayer, successfully flag: Bool
  ) {
    let id = ObjectIdentifier(player)
    Task { @MainActor [weak self] in self?.finished(id, success: flag) }
  }

  private func finished(_ id: ObjectIdentifier, success: Bool) {
    if let finale, ObjectIdentifier(finale) == id { onFinaleEnded?(success) }
    active.removeAll { ObjectIdentifier($0) == id }
  }
}
