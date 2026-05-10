import SwiftUI
import WidgetKit

struct MediumWidgetView: View {
    let entry: NextDepartureEntry

    var body: some View {
        HStack(spacing: 12) {
            // Left: stop info + top departure highlighted
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "tram.fill").font(.caption2).foregroundStyle(.secondary)
                    Text(entry.stopName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    if entry.alertCount > 0 {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2).foregroundStyle(.orange)
                    }
                }

                if let first = entry.departures.first {
                    Text(first.routeShortName)
                        .font(.title).fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(NYCRouteColors.color(for: first.routeShortName), in: RoundedRectangle(cornerRadius: 10))

                    Text(first.minutesAway == 0 ? "Now" : "\(first.minutesAway) min")
                        .font(.title3).fontWeight(.semibold)
                        .foregroundStyle(first.minutesAway <= 2 ? .orange : .primary)

                    Text("Walk \(entry.walkMinutes) min")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }

            Divider()

            // Right: next 2 departures
            VStack(alignment: .leading, spacing: 8) {
                ForEach(entry.departures.dropFirst().prefix(2).indices, id: \.self) { i in
                    let dep = Array(entry.departures.dropFirst())[i]
                    HStack(spacing: 8) {
                        Text(dep.routeShortName)
                            .font(.caption2).fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(NYCRouteColors.color(for: dep.routeShortName), in: RoundedRectangle(cornerRadius: 4))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(dep.headsign).font(.caption).lineLimit(1)
                            Text(dep.minutesAway == 0 ? "Now" : "\(dep.minutesAway) min")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                if entry.isLocationStale {
                    Label("Location stale", systemImage: "location.slash")
                        .font(.caption2).foregroundStyle(.red)
                }
            }
        }
        .padding(12)
        .containerBackground(.regularMaterial, for: .widget)
    }
}

// Shared NYC route color lookup used by both widget sizes
enum NYCRouteColors {
    static func color(for routeID: String) -> Color {
        switch routeID.uppercased() {
        case "1", "2", "3":       return Color(red: 0.93, green: 0.20, blue: 0.22)
        case "4", "5", "6", "6X": return Color(red: 0.03, green: 0.53, blue: 0.28)
        case "7", "7X":           return Color(red: 0.71, green: 0.25, blue: 0.64)
        case "A", "C", "E":       return Color(red: 0.11, green: 0.36, blue: 0.72)
        case "B", "D", "F", "M":  return Color(red: 0.96, green: 0.49, blue: 0.08)
        case "G":                  return Color(red: 0.42, green: 0.73, blue: 0.27)
        case "J", "Z":             return Color(red: 0.60, green: 0.40, blue: 0.22)
        case "L":                  return Color(red: 0.60, green: 0.60, blue: 0.60)
        case "N", "Q", "R", "W":  return Color(red: 0.98, green: 0.80, blue: 0.07)
        case "S", "FS", "GS":     return Color(red: 0.50, green: 0.50, blue: 0.50)
        case "SIR":                return Color(red: 0.11, green: 0.36, blue: 0.72)
        default:                   return .gray
        }
    }
}
