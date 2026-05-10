import WidgetKit
import LeaveAtViaKit

struct NextDepartureEntry: TimelineEntry {
    let date: Date
    let departures: [DepartureSnapshot]
    let stopName: String
    let walkMinutes: Int
    let alertCount: Int
    let isLocationStale: Bool

    // Lightweight snapshot safe to pass across extension boundaries (no SwiftData)
    struct DepartureSnapshot: Sendable {
        let routeShortName: String
        let headsign: String
        let effectiveTime: Date
        let isRealtime: Bool
        let routeType: Int
        let isRail: Bool

        var minutesAway: Int {
            max(0, Int(effectiveTime.timeIntervalSinceNow / 60))
        }
    }

    static var placeholder: NextDepartureEntry {
        NextDepartureEntry(
            date: .now,
            departures: [
                DepartureSnapshot(routeShortName: "A", headsign: "Far Rockaway", effectiveTime: .now.addingTimeInterval(240), isRealtime: true, routeType: 1, isRail: true),
                DepartureSnapshot(routeShortName: "C", headsign: "Euclid Av", effectiveTime: .now.addingTimeInterval(480), isRealtime: false, routeType: 1, isRail: true),
                DepartureSnapshot(routeShortName: "M15", headsign: "East Houston St", effectiveTime: .now.addingTimeInterval(300), isRealtime: true, routeType: 3, isRail: false),
            ],
            stopName: "42 St-Port Authority",
            walkMinutes: 4,
            alertCount: 1,
            isLocationStale: false
        )
    }
}
