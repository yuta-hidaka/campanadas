import StoreKit
import SwiftUI

struct TipButton: View {
  @ObservedObject var purchase: TipPurchase
  @State private var product: Product?
  var showUnavailable = false
  @State private var loaded = false

  var body: some View {
    VStack(spacing: 8) {
      switch purchase.state {
      case .pending: Text("Pendiente de aprobación")
      case .thanked: Text("¡Gracias por tu apoyo!")
      case .unverified: Text("No se pudo verificar la compra.")
      case .purchasing: ProgressView()
      case .ready, .failed:
        if purchase.state == .failed { Text("No se pudo enviar la propina.") }
        if let product {
          Button {
            Task { await NewYearTip.buy(product, purchase: purchase) }
          } label: {
            Label("Propina al desarrollador · \(product.displayPrice)", systemImage: "heart")
          }
          .buttonStyle(.borderedProminent)
          .foregroundStyle(.white)
          .tint(Color(red: 0.23, green: 0.39, blue: 0.16))
          .accessibilityIdentifier("new-year-tip")
          Text("Opcional · Pago único").font(.caption)
        } else if loaded && showUnavailable {
          Button("商品を再取得") { Task { await load() } }
        }
      }
    }
    .foregroundStyle(ClockPalette.ink)
    .task { await load() }
  }

  private func load() async {
    guard purchase.canBuy else { return }
    do { product = try await Product.products(for: [NewYearTip.id]).first } catch {
      print("Product error", error)
    }
    loaded = true
  }
}
