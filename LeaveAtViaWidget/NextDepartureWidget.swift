import WidgetKit
import SwiftUI

struct NextDepartureWidget: Widget {
    let kind = "NextDepartureWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ConfigureStopIntent.self,
            provider: NextDepartureProvider()
        ) { entry in
            NextDepartureWidgetView(entry: entry)
        }
        .configurationDisplayName("Next Departure")
        .description("See upcoming trains and buses near you.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct NextDepartureWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: NextDepartureEntry

    var body: some View {
        switch family {
        case .systemSmall:  SmallWidgetView(entry: entry)
        case .systemMedium: MediumWidgetView(entry: entry)
        default:            SmallWidgetView(entry: entry)
        }
    }
}

#Preview(as: .systemSmall) {
    NextDepartureWidget()
} timeline: {
    NextDepartureEntry.placeholder
}

#Preview(as: .systemMedium) {
    NextDepartureWidget()
} timeline: {
    NextDepartureEntry.placeholder
}
