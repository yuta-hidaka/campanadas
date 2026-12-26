#if DEBUG && os(iOS)
  import SwiftUI

  public struct PhoneRehearsal: View {
    @State private var running = false
    public init() {}

    public var body: some View {
      if running {
        ChimeLoopView(endRehearsal: { running = false })
      } else {
        VStack(spacing: 24) {
          Image(systemName: "bell.fill").font(.largeTitle).foregroundStyle(.green)
          Text("Las Campanadas").font(.largeTitle.bold())
          Text("実機リハーサル・約72秒").font(.headline)
          Text("23:59:35から始まります。音量を上げて、アプリを開いたままお待ちください。")
          Text("12回の鐘とファンファーレのあとにチップを試せます。実際の支払いは発生しません。")
          Button("年越しを始める") { running = true }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .accessibilityIdentifier("start-rehearsal")
        }
        .padding(32)
      }
    }
  }

  struct RehearsalTip: View {
    @ObservedObject var purchase: TipPurchase
    @State private var confirming = false

    var body: some View {
      if purchase.state == .thanked {
        Text("¡Gracias por tu apoyo!").foregroundStyle(ClockPalette.ink)
      } else {
        Button("♡  Propina al desarrollador · $0.99") { confirming = true }
          .buttonStyle(.borderedProminent)
          .tint(Color(red: 0.23, green: 0.39, blue: 0.16))
          .accessibilityIdentifier("demo-tip")
          .alert("チップのテスト", isPresented: $confirming) {
            Button("キャンセル", role: .cancel) {}
            Button("送信を試す") {
              Task { await purchase.buy { .thanked } }
            }
          } message: {
            Text("テスト用の表示です。請求は発生しません。")
          }
      }
    }
  }
#endif
