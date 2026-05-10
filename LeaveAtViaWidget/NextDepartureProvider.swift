import WidgetKit
import AppIntents
import CoreLocation
import LeaveAtViaKit

// MARK: - App Intent for widget configuration

struct ConfigureStopIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Configure Stop"
    static var description = IntentDescription("Choose which stop to display.")

    // Future: let user pin a specific stop. MVP: uses nearest stop.
    @Parameter(title: "Stop radius (m)", default: 500)
    var radiusMeters: Int
}

// MARK: - Timeline Provider

struct NextDepartureProvider: AppIntentTimelineProvider {
    typealias Entry = NextDepartureEntry
    typealias Intent = ConfigureStopIntent

    func placeholder(in context: Context) -> NextDepartureEntry {
        .placeholder
    }

    func snapshot(for configuration: ConfigureStopIntent, in context: Context) async -> NextDepartureEntry {
        await fetchEntry(radius: configuration.radiusMeters) ?? .placeholder
    }

    func timeline(for configuration: ConfigureStopIntent, in context: Context) async -> Timeline<NextDepartureEntry> {
        let entry = await fetchEntry(radius: configuration.radiusMeters) ?? .placeholder

        // Build a timeline entry for each departure's "leave now" window
        var entries: [NextDepartureEntry] = [entry]

        for dep in entry.departures.prefix(3) {
            let leaveNowDate = dep.effectiveTime.addingTimeInterval(-TimeInterval(entry.walkMinutes) * 60)
            if leaveNowDate > .now {
                // Create a "leave now!" entry at the exact leave-by moment
                let urgentEntry = NextDepartureEntry(
                    date: leaveNowDate,
                    departures: entry.departures,
                    stopName: entry.stopName,
                    walkMinutes: entry.walkMinutes,
                    alertCount: entry.alertCount,
                    isLocationStale: entry.isLocationStale
                )
                entries.append(urgentEntry)
            }
        }

        // Reload after the last departure plus 2 minutes
        let lastDeparture = entry.departures.map(\.effectiveTime).max() ?? .now
        let reloadDate = lastDeparture.addingTimeInterval(120)

        return Timeline(entries: entries.sorted { $0.date < $1.date }, policy: .after(reloadDate))
    }

    // MARK: - Private

    private func fetchEntry(radius: Int) async -> NextDepartureEntry? {
        // Use iOS 17 CLLocationUpdate for widget-native location (no background mode needed)
        let (lat, lon) = await resolveLocation()

        // Initialize providers from agency registry
        await setupProviders(lat: lat, lon: lon)

        guard let transit = try? await TransitService.shared.fetchNearby(lat: lat, lon: lon, radiusMeters: radius) else {
            return nil
        }

        let topPairs = await TransitService.shared.topDepartures(from: transit, limit: 5)
        let nearestStop = topPairs.first?.stop

        let walkCalc = WalkTimeCalculator(walkingSpeedMPS: AppGroupDefaults.walkingSpeedMPS)
        let walkMinutes: Int = {
            guard let stop = nearestStop,
                  !AppGroupDefaults.isLocationStale else { return 5 }
            // In the widget context we use the stored location for walk time
            let loc = CLLocation(latitude: lat, longitude: lon)
            return walkCalc.walkMinutes(from: loc, to: stop)
        }()

        let snapshots = topPairs.map { pair in
            NextDepartureEntry.DepartureSnapshot(
                routeShortName: pair.departure.routeShortName,
                headsign: pair.departure.headsign,
                effectiveTime: pair.departure.effectiveTime,
                isRealtime: pair.departure.isRealtime,
                routeType: pair.departure.routeType,
                isRail: pair.departure.isRail
            )
        }

        return NextDepartureEntry(
            date: .now,
            departures: snapshots,
            stopName: nearestStop?.name ?? "Nearby",
            walkMinutes: walkMinutes,
            alertCount: transit.alerts.filter(\.isActive).count,
            isLocationStale: AppGroupDefaults.isLocationStale
        )
    }

    private func resolveLocation() async -> (Double, Double) {
        // Try CLLocationUpdate (iOS 17 widget-native)
        if let update = try? await CLLocationUpdate.liveUpdates().first(where: { _ in true }),
           let loc = update.location {
            AppGroupDefaults.setLastLocation(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude)
            return (loc.coordinate.latitude, loc.coordinate.longitude)
        }
        // Fallback to App Group stored location
        if let stored = AppGroupDefaults.lastLocation() {
            return (stored.lat, stored.lon)
        }
        // Default: Midtown Manhattan
        return (40.7549, -73.9840)
    }

    private func setupProviders(lat: Double, lon: Double) async {
        guard let agencies = try? await AgencyRegistry.shared.agenciesNear(lat: lat, lon: lon),
              !agencies.isEmpty else {
            // NYC default
            let defaultAgency = AgencyInfo(
                id: "MTA_NYCT",
                name: "MTA New York City Transit",
                obaBaseURL: nil,
                gtfsrtTripUpdatesURL: "https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs",
                gtfsrtAlertsURL: "https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs-alerts",
                coverageBounds: nil,
                requiresAPIKey: false
            )
            if let provider = try? MTAProvider(agencyInfo: defaultAgency) {
                await TransitService.shared.setProviders([provider])
            }
            return
        }
        let providers: [any TransitProvider] = agencies.compactMap { agency in
            if agency.gtfsrtTripUpdatesURL != nil { return try? MTAProvider(agencyInfo: agency) }
            if agency.obaBaseURL != nil { return try? OBAProvider(agencyInfo: agency) }
            return nil
        }
        await TransitService.shared.setProviders(providers)
    }
}
