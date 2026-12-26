import CampanadasCore
import StoreKit
import SwiftUI

struct TipButton: View {
  @ObservedObject var purchase: TipPurchase
  var showUnavailable = false
  @State private var products: [Product] = []
  @State private var loaded = false
  @Binding var selection: SupportSelection?

  var body: some View {
    VStack(spacing: 8) {
      switch purchase.state {
      case .pending: Text(localized("pending"))
      case .thanked: Text(localized("thanks"))
      case .unverified: Text(localized("unverified"))
      case .purchasing: ProgressView()
      case .ready, .failed:
        if !products.isEmpty {
          Text(localized("appeal")).font(.headline).multilineTextAlignment(.center)
          Button {
            selection = SupportSelection(products: products, testing: showUnavailable)
          } label: {
            Label(localized("tip"), systemImage: "heart")
          }
          .buttonStyle(.borderedProminent)
          .accessibilityIdentifier("new-year-tip")
        } else if loaded && showUnavailable {
          Button(localized("retry")) { Task { await load() } }
        }
      }
    }
    .foregroundStyle(ClockPalette.ink)
    .task {
      await load()
      for await _ in Storefront.updates {
        selection = nil
        products = []
        await load()
      }
    }
  }

  private func load() async {
    let items = (try? await Product.products(for: NewYearTip.ids)) ?? []
    products = items.filter { $0.type == .consumable }.sorted { $0.price < $1.price }
    loaded = true
  }
}

struct SupportSelection: Identifiable {
  let id = UUID()
  let products: [Product]
  let testing: Bool
}

struct SupportChoices: View {
  @ObservedObject var purchase: TipPurchase
  let products: [Product]
  let testing: Bool
  @State private var input = ""
  @State private var editing = false
  @FocusState private var focused: Bool
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 18) {
          Text(localized("appeal")).font(.headline).multilineTextAlignment(.center)
          HStack {
            ForEach(products, id: \.id) { product in
              Button {
                send(product, 1)
              } label: {
                Text(product.displayPrice).frame(maxWidth: .infinity, minHeight: 38)
              }
              .buttonStyle(.borderedProminent)
              .accessibilityIdentifier(product.id == NewYearTip.id ? "tip-small" : "tip-large")
            }
          }
          if editing, let first = products.first {
            HStack {
              Text(first.priceFormatStyle.currencyCode).foregroundStyle(.secondary)
              TextField(localized("custom"), text: $input)
                #if os(iOS)
                  .keyboardType(.decimalPad)
                #endif
                .textFieldStyle(.roundedBorder).focused($focused).accessibilityIdentifier("amount")
            }
            if let match = SupportAmount.resolve(input, prices: products.map(\.price)) {
              let product = products[match.productIndex]
              let total = (product.price * Decimal(match.quantity)).formatted(
                product.priceFormatStyle)
              Button(localized("continue") + " · " + total) { send(product, match.quantity) }
                .buttonStyle(.borderedProminent).accessibilityIdentifier("tip-confirm")
            } else if !input.isEmpty {
              Text(localized("invalid")).foregroundStyle(.red).font(.footnote)
                .accessibilityIdentifier("invalid-amount")
            }
            Text(products.map { $0.displayPrice }.joined(separator: " / ") + localized("multiples"))
              .font(.footnote)
          } else {
            Button(localized("custom")) {
              editing = true
              focused = true
            }
            .accessibilityIdentifier("tip-custom")
          }
          if purchase.state == .failed { Text(localized("failed")).foregroundStyle(.red) }
          if purchase.state == .purchasing { ProgressView() }
          Text(localized(testing ? "testPayment" : "optional")).font(.footnote).foregroundStyle(
            .secondary)
        }.padding(22).disabled(!purchase.canBuy)
      }
      .navigationTitle(localized("tip"))
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(localized("later")) { dismiss() }.disabled(!purchase.canBuy)
        }
      }
    }.interactiveDismissDisabled(!purchase.canBuy)
  }

  private func send(_ product: Product, _ quantity: Int) {
    focused = false
    Task { await NewYearTip.buy(product, quantity: quantity, purchase: purchase) }
  }
}
