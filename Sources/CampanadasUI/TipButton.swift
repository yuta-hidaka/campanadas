import CampanadasCore
import StoreKit
import SwiftUI

struct TipButton: View {
  @ObservedObject var purchase: TipPurchase
  var showUnavailable = false
  var compact = false
  @State private var products: [Product] = []
  @State private var loaded = false
  @State private var selected = SupportAmount.small
  @State private var expanded = false

  var body: some View {
    VStack(spacing: compact ? 4 : 8) {
      switch purchase.state {
      case .pending: Text(localized("pending"))
      case .thanked: Text(localized("thanks"))
      case .unverified: Text(localized("unverified"))
      case .purchasing: ProgressView()
      case .ready, .failed:
        if products.count == NewYearTip.ids.count {
          Text(localized("appeal")).font(.system(.title3, design: .serif).bold())
            .multilineTextAlignment(.center)
          Text(localized("supportDescription")).font(.footnote).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { primaryOptions }
            VStack(spacing: 6) { primaryOptions }
          }
          if expanded, let product = product(for: .extra) {
            Button {
              selected = .extra
            } label: {
              HStack {
                Text(optionPrice(.extra, product)).fontWeight(.semibold)
                Spacer(minLength: 0)
                if selected == .extra { Image(systemName: "checkmark.circle.fill") }
              }.frame(minHeight: 44).padding(.horizontal, 10).contentShape(Rectangle())
            }
              .buttonStyle(.plain)
              .overlay { outline(selected == .extra) }
              .accessibilityIdentifier("tip-extra")
              .accessibilityAddTraits(selected == .extra ? .isSelected : [])
          } else {
            Button {
              expanded = true
            } label: {
              HStack {
                Text(localized("more")).font(.subheadline.weight(.semibold))
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.caption)
              }.frame(minHeight: 44).padding(.horizontal, 10).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .overlay { outline(false) }
            .accessibilityIdentifier("tip-more")
          }
          if let product = product(for: selected) {
            let quantity = selected.quantity
            Button {
              Task { await NewYearTip.buy(product, quantity: quantity, purchase: purchase) }
            } label: {
              Text(String(format: localized("supportAmount"), optionPrice(selected, product)))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(ClockPalette.night)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!purchase.canBuy)
            .accessibilityIdentifier("new-year-tip")
          }
          Text(localized(showUnavailable ? "testPayment" : "optional")).font(.footnote)
          if purchase.state == .failed { Text(localized("failed")).foregroundStyle(.red) }
        } else if loaded {
          Button(localized("retry")) { Task { await load() } }
        }
      }
    }
    .foregroundStyle(ClockPalette.ink)
    .padding(compact ? 8 : 16)
    .background(Color(red: 0.08, green: 0.14, blue: 0.22))
    .clipShape(RoundedRectangle(cornerRadius: 20))
    .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.17)).allowsHitTesting(false) }
    .frame(maxWidth: 460)
    .padding(.horizontal, 16)
    .task {
      await load()
      for await _ in Storefront.updates {
        selected = .small
        expanded = false
        products = []
        await load()
      }
    }
  }

  private var primaryOptions: some View {
    ForEach(Array(SupportAmount.allCases.prefix(3)), id: \.self) { option in
      if let product = product(for: option) {
        let price = optionPrice(option, product)
        let caption = localized("tipCaption." + option.rawValue)
        Button {
          selected = option
        } label: {
          VStack(spacing: 3) {
            Text(price).font(.headline.bold())
              .foregroundStyle(selected == option ? ClockPalette.gold : ClockPalette.ink)
            Text(caption).font(.caption2)
          }
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity, minHeight: 52)
          .padding(.horizontal, 4)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay { outline(selected == option) }
        .accessibilityIdentifier("tip-" + option.rawValue)
        .accessibilityLabel("\(price), \(caption)")
        .accessibilityAddTraits(selected == option ? .isSelected : [])
      }
    }
  }

  private func outline(_ active: Bool) -> some View {
    RoundedRectangle(cornerRadius: 12)
      .strokeBorder(active ? ClockPalette.gold : .white.opacity(0.19))
      .allowsHitTesting(false)
  }

  private func product(for option: SupportAmount) -> Product? {
    let id = option == .small ? NewYearTip.id : NewYearTip.id + ".large"
    return products.first { $0.id == id }
  }

  private func optionPrice(_ option: SupportAmount, _ product: Product) -> String {
    option.total(unit: product.price).formatted(product.priceFormatStyle)
  }

  private func load() async {
    let items = (try? await Product.products(for: NewYearTip.ids)) ?? []
    products = items.filter { $0.type == .consumable }.sorted { $0.price < $1.price }
    loaded = true
  }
}
