import ActivityKit
import CampanadasCore
import SwiftUI
import WidgetKit

@main struct Bells: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: BellAttributes.self) { context in
      HStack(spacing: 16) {
        Image(systemName: context.state.grapes == 0 ? "party.popper.fill" : "bell.fill")
          .font(.title).foregroundStyle(.yellow)
        VStack(alignment: .leading) {
          Text(
            context.attributes.practice
              ? "Las Campanadas · " + localized("practice") : "Las Campanadas"
          ).font(
            .caption)
          Text(status(context.isStale ? 0 : context.state.grapes))
            .font(.headline)
          if !context.isStale && context.state.grapes == 12 {
            let end = context.attributes.midnight
            ProgressView(
              timerInterval: end.addingTimeInterval(
                context.attributes.practice ? -25 : -21600)...end, countsDown: false
            ) {
              EmptyView()
            } currentValueLabel: {
              EmptyView()
            }.tint(.yellow)
          } else {
            ProgressView(value: Double(12 - context.state.grapes), total: 12).tint(.yellow)
          }
        }
        countdown(context).frame(width: 90)
      }.padding().foregroundStyle(.white).activityBackgroundTint(
        Color(red: 0.09, green: 0.08, blue: 0.18))
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "bell.fill").foregroundStyle(.yellow)
        }
        DynamicIslandExpandedRegion(.trailing) { countdown(context) }
        DynamicIslandExpandedRegion(.bottom) {
          Text(
            status(context.isStale ? 0 : context.state.grapes))
        }
      } compactLeading: {
        Image(systemName: "bell.fill").foregroundStyle(.yellow)
      } compactTrailing: {
        countdown(context).frame(width: 62)
      } minimal: {
        Image(systemName: "bell.fill")
      }
    }
  }
  private func status(_ count: Int) -> String {
    if count == 12 { return localized("untilMidnight") }
    if count == 0 { return localized("happy") }
    return count == 1 ? localized("one") : String(format: localized("grapes"), count)
  }
  @ViewBuilder func countdown(_ context: ActivityViewContext<BellAttributes>) -> some View {
    if context.isStale || context.state.grapes == 0 {
      Image(systemName: "party.popper.fill")
    } else if context.state.grapes < 12 {
      Text("\(context.state.grapes) 🍇")
    } else {
      let end = context.attributes.midnight
      Text(
        timerInterval: end.addingTimeInterval(context.attributes.practice ? -25 : -21600)...end,
        countsDown: true
      ).monospacedDigit()
    }
  }
}
