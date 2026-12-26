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
          Text(status(context.state.grapes))
            .font(.headline)
          ProgressView(value: Double(12 - context.state.grapes), total: 12).tint(.yellow)
        }
        countdown(context).frame(width: 75)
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
            status(context.state.grapes))
        }
      } compactLeading: {
        Image(systemName: "bell.fill").foregroundStyle(.yellow)
      } compactTrailing: {
        countdown(context).frame(width: 48)
      } minimal: {
        Image(systemName: "bell.fill")
      }
    }
  }
  private func status(_ count: Int) -> String {
    if count == 0 { return localized("happy") }
    return count == 1 ? localized("one") : String(format: localized("grapes"), count)
  }
  @ViewBuilder func countdown(_ context: ActivityViewContext<BellAttributes>) -> some View {
    if context.state.grapes == 0 {
      Image(systemName: "party.popper.fill")
    } else if context.state.grapes < 12 {
      Text("\(context.state.grapes) 🍇")
    } else {
      let end = context.attributes.midnight
      Text(timerInterval: end.addingTimeInterval(-25)...end, countsDown: true).monospacedDigit()
    }
  }
}
