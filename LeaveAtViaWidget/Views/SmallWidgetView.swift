import SwiftUI
import WidgetKit

struct SmallWidgetView: View {
    let entry: NextDepartureEntry

    private var next: NextDepartureEntry.DepartureSnapshot? { entry.departures.first }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "tram.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(entry.stopName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                if entry.alertCount > 0 {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            if let dep = next {
                routeBadge(dep)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(dep.headsign)
                    .font(.caption).fontWeight(.medium)
                    .lineLimit(2)
                    .foregroundStyle(.primary)

                Spacer()

                HStack(alignment: .firstTextBaseline) {
                    Text(dep.minutesAway == 0 ? "Now" : "\(dep.minutesAway)")
                        .font(.title2).fontWeight(.bold)
                        .foregroundStyle(dep.minutesAway <= 2 ? .orange : .primary)
                    if dep.minutesAway > 0 {
                        Text("min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Walk \(entry.walkMinutes) min")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Spacer()
                Text("No departures")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(12)
        .containerBackground(.regularMaterial, for: .widget)
    }

    private func routeBadge(_ dep: NextDepartureEntry.DepartureSnapshot) -> some View {
        Text(dep.routeShortName)
            .font(.caption).fontWeight(.bold)
            .foregroundStyle(.white)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(routeColor(for: dep.routeShortName), in: RoundedRectangle(cornerRadius: 4))
    }

    private func routeColor(for name: String) -> Color {
        NYCRouteColors.color(for: name)
    }
}
