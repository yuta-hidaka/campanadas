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
              .foregroundStyle(.white)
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
  @State private var expanded = false
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 18) {
          Text(localized("appeal")).font(.headline).multilineTextAlignment(.center)
          ForEach(SupportAmount.allCases, id: \.self) { option in
            let id = option == .small ? NewYearTip.id : NewYearTip.id + ".large"
            if let product = products.first(where: { $0.id == id }) {
              if option == .extra && !expanded {
                Button { expanded = true } label: {
                  Label(localized("more"), systemImage: "chevron.down")
                }.accessibilityIdentifier("tip-more")
              } else {
                let total = option.total(unit: product.price).formatted(product.priceFormatStyle)
                Button {
                  Task { await NewYearTip.buy(product, quantity: option.quantity, purchase: purchase) }
                } label: {
                  Text(total).fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("tip-" + option.rawValue)
              }
            }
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
}
