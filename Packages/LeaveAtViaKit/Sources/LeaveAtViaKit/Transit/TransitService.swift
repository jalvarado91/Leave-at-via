import Foundation
import SwiftData

/// Central actor that owns all active transit providers, merges their results,
/// and applies the rail-over-bus priority sort.
public actor TransitService {
    public static let shared = TransitService()

    private var providers: [any TransitProvider] = []

    private init() {}

    // MARK: - Provider Management

    public func setProviders(_ newProviders: [any TransitProvider]) {
        self.providers = newProviders
    }

    public func addProvider(_ provider: any TransitProvider) {
        providers.removeAll { $0.agencyID == provider.agencyID }
        providers.append(provider)
    }

    // MARK: - Public API

    public struct NearbyTransit: Sendable {
        public let stops: [TransitStop]
        public let departuresByStop: [String: [Departure]]   // keyed by stop.id
        public let alerts: [ServiceAlert]
        public let fetchedAt: Date
    }

    /// Fetches stops and departures near the given coordinates, merging across all providers.
    /// Results are sorted rail-first by next departure.
    public func fetchNearby(lat: Double, lon: Double, radiusMeters: Int = 500) async throws -> NearbyTransit {
        guard !providers.isEmpty else { throw TransitProviderError.unsupportedRegion }

        async let stopsResults = fetchAllStops(lat: lat, lon: lon, radiusMeters: radiusMeters)
        let stops = try await stopsResults

        // Fetch departures for all stops concurrently (capped to 8 closest)
        let closestStops = stops.prefix(8)
        var departuresByStop: [String: [Departure]] = [:]
        var allRouteIDs: Set<String> = []

        await withTaskGroup(of: (String, [Departure]).self) { group in
            for stop in closestStops {
                group.addTask { [weak self] in
                    guard let self else { return (stop.id, []) }
                    let deps = (try? await self.fetchDeparturesForStop(stop)) ?? []
                    return (stop.id, deps)
                }
            }
            for await (stopID, deps) in group {
                departuresByStop[stopID] = deps
                allRouteIDs.formUnion(deps.map(\.routeID))
            }
        }

        // Fetch alerts for all encountered routes
        let alerts = try await fetchAllAlerts(routeIDs: Array(allRouteIDs))

        return NearbyTransit(
            stops: stops,
            departuresByStop: departuresByStop,
            alerts: alerts,
            fetchedAt: .now
        )
    }

    /// Returns the top N departures across all nearby stops, rail-first.
    public func topDepartures(from transit: NearbyTransit, limit: Int = 5) -> [(stop: TransitStop, departure: Departure)] {
        var pairs: [(stop: TransitStop, departure: Departure)] = []
        for stop in transit.stops {
            guard let deps = transit.departuresByStop[stop.id] else { continue }
            for dep in deps { pairs.append((stop, dep)) }
        }

        return pairs
            .sorted { lhs, rhs in
                // Rail before bus
                if lhs.departure.isRail != rhs.departure.isRail {
                    return lhs.departure.isRail
                }
                // Then by route type ascending (1=subway < 2=rail < 3=bus)
                if lhs.departure.routeType != rhs.departure.routeType {
                    return lhs.departure.routeType < rhs.departure.routeType
                }
                // Then by soonest departure
                return lhs.departure.effectiveTime < rhs.departure.effectiveTime
            }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: - Private helpers

    private func fetchAllStops(lat: Double, lon: Double, radiusMeters: Int) async throws -> [TransitStop] {
        var all: [TransitStop] = []
        await withTaskGroup(of: [TransitStop].self) { group in
            for provider in providers {
                group.addTask {
                    (try? await provider.fetchNearbyStops(lat: lat, lon: lon, radiusMeters: radiusMeters)) ?? []
                }
            }
            for await stops in group { all.append(contentsOf: stops) }
        }
        // Deduplicate by id, then sort by distance
        var seen = Set<String>()
        let deduped = all.filter { seen.insert($0.id).inserted }
        return deduped.sorted {
            let d1 = haversineMeters(lat1: lat, lon1: lon, lat2: $0.latitude, lon2: $0.longitude)
            let d2 = haversineMeters(lat1: lat, lon1: lon, lat2: $1.latitude, lon2: $1.longitude)
            return d1 < d2
        }
    }

    private func fetchDeparturesForStop(_ stop: TransitStop) async throws -> [Departure] {
        // Find a provider that owns this stop's agency
        guard let provider = providers.first(where: { $0.agencyID == stop.agencyID })
                          ?? providers.first else { return [] }
        return try await provider.fetchDepartures(stopID: stop.id)
    }

    private func fetchAllAlerts(routeIDs: [String]) async throws -> [ServiceAlert] {
        var all: [ServiceAlert] = []
        await withTaskGroup(of: [ServiceAlert].self) { group in
            for provider in providers {
                group.addTask {
                    (try? await provider.fetchAlerts(routeIDs: routeIDs)) ?? []
                }
            }
            for await alerts in group { all.append(contentsOf: alerts) }
        }
        var seen = Set<String>()
        return all.filter { seen.insert($0.id).inserted }
    }

    private func haversineMeters(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let R = 6_371_000.0
        let φ1 = lat1 * .pi / 180
        let φ2 = lat2 * .pi / 180
        let Δφ = (lat2 - lat1) * .pi / 180
        let Δλ = (lon2 - lon1) * .pi / 180
        let a = sin(Δφ/2) * sin(Δφ/2) + cos(φ1) * cos(φ2) * sin(Δλ/2) * sin(Δλ/2)
        return R * 2 * atan2(sqrt(a), sqrt(1 - a))
    }
}
