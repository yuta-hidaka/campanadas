import Combine

@MainActor
final class TipPurchase: ObservableObject {
  enum State: Equatable {
    case ready, purchasing, pending, thanked, failed, unverified
  }
  @Published private(set) var state = State.ready
  var canBuy: Bool { state == .ready || state == .failed }

  func buy(using purchase: () async throws -> State) async {
    guard canBuy else { return }
    state = .purchasing
    let outcome = (try? await purchase()) ?? .failed
    if state == .purchasing { state = outcome }
  }

  func receive(_ outcome: State) {
    if state != .thanked { state = outcome }
  }
}
