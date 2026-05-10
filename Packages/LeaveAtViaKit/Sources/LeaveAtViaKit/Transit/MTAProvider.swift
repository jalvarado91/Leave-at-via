import Foundation

/// Fetches real-time departure data from MTA GTFS-RT feeds.
/// The MTA publishes separate protobuf feeds per line group; this provider
/// accepts one feed URL and parses it for the stops you request.
public final class MTAProvider: TransitProvider, @unchecked Sendable {
    public let agencyID: String
    public let agencyName: String

    private let tripUpdatesURL: URL
    private let alertsURL: URL?
    private let session: URLSession

    // Static stop → route mapping loaded from GTFS static data (bundled subset)
    // In a full implementation, this would be expanded or replaced by a full GTFS static parse.
    private static let subwayStopData = SubwayStopDatabase.shared

    public init(agencyInfo: AgencyInfo) throws {
        guard let tripURLString = agencyInfo.gtfsrtTripUpdatesURL,
              let tripURL = URL(string: tripURLString) else {
            throw TransitProviderError.parseError("Invalid GTFS-RT URL for \(agencyInfo.name)")
        }
        self.agencyID = agencyInfo.id
        self.agencyName = agencyInfo.name
        self.tripUpdatesURL = tripURL
        self.alertsURL = agencyInfo.gtfsrtAlertsURL.flatMap(URL.init)

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 20
        self.session = URLSession(configuration: config)
    }

    // MARK: - TransitProvider

    public func fetchNearbyStops(lat: Double, lon: Double, radiusMeters: Int) async throws -> [TransitStop] {
        Self.subwayStopData.stopsNear(lat: lat, lon: lon, radiusMeters: radiusMeters, agencyID: agencyID)
    }

    public func fetchDepartures(stopID: String) async throws -> [Departure] {
        let data = try await fetchFeed(url: tripUpdatesURL)
        let feed = try TransitRealtime_FeedMessage(serializedBytes: data)
        return parseDepartures(from: feed, stopID: stopID)
    }

    public func fetchAlerts(routeIDs: [String]) async throws -> [ServiceAlert] {
        guard let url = alertsURL else { return [] }
        let data = try await fetchFeed(url: url)
        let feed = try TransitRealtime_FeedMessage(serializedBytes: data)
        return parseAlerts(from: feed, routeIDs: routeIDs)
    }

    // MARK: - Private

    private func fetchFeed(url: URL) async throws -> Data {
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse else {
                throw TransitProviderError.parseError("Non-HTTP response")
            }
            if http.statusCode == 429 { throw TransitProviderError.rateLimited }
            guard (200..<300).contains(http.statusCode) else {
                throw TransitProviderError.parseError("HTTP \(http.statusCode)")
            }
            return data
        } catch let e as TransitProviderError {
            throw e
        } catch {
            throw TransitProviderError.networkError(underlying: error)
        }
    }

    private func parseDepartures(from feed: TransitRealtime_FeedMessage, stopID: String) -> [Departure] {
        var results: [Departure] = []
        let now = Date.now

        for entity in feed.entity {
            guard entity.hasTripUpdate else { continue }
            let tripUpdate = entity.tripUpdate
            let trip = tripUpdate.trip
            let routeID = trip.routeID

            for stopTimeUpdate in tripUpdate.stopTimeUpdate {
                guard stopTimeUpdate.stopID == stopID else { continue }

                let scheduledTime: Date
                let predictedTime: Date?

                if stopTimeUpdate.hasDeparture {
                    scheduledTime = Date(timeIntervalSince1970: TimeInterval(stopTimeUpdate.departure.time))
                    let delay = stopTimeUpdate.departure.delay
                    predictedTime = delay != 0
                        ? Date(timeIntervalSince1970: TimeInterval(stopTimeUpdate.departure.time + Int64(delay)))
                        : nil
                } else if stopTimeUpdate.hasArrival {
                    scheduledTime = Date(timeIntervalSince1970: TimeInterval(stopTimeUpdate.arrival.time))
                    predictedTime = nil
                } else {
                    continue
                }

                // Skip departures in the past
                guard (predictedTime ?? scheduledTime) > now else { continue }

                let departure = Departure(
                    id: "\(entity.id)-\(stopID)-\(scheduledTime.timeIntervalSince1970)",
                    stopID: stopID,
                    routeID: routeID,
                    routeShortName: routeID,  // MTA route_id = short name (e.g. "1", "A")
                    headsign: trip.tripID,    // replaced with GTFS static headsign in production
                    scheduledTime: scheduledTime,
                    predictedTime: predictedTime,
                    isRealtime: stopTimeUpdate.scheduleRelationship != .scheduled,
                    routeType: 1              // NYC Subway is route_type 1 (metro)
                )
                results.append(departure)
            }
        }

        return results.sorted { $0.effectiveTime < $1.effectiveTime }
    }

    private func parseAlerts(from feed: TransitRealtime_FeedMessage, routeIDs: [String]) -> [ServiceAlert] {
        var results: [ServiceAlert] = []
        let routeSet = Set(routeIDs)

        for entity in feed.entity {
            guard entity.hasAlert else { continue }
            let alert = entity.alert

            let affectedRoutes = alert.informedEntity.compactMap(\.routeID).filter { !$0.isEmpty }
            let affectedStops  = alert.informedEntity.compactMap(\.stopID).filter { !$0.isEmpty }

            // Only include if it affects one of the requested routes
            guard !routeSet.isDisjoint(with: affectedRoutes) || routeIDs.isEmpty else { continue }

            let header = alert.headerText.translation.first?.text ?? ""
            let description = alert.descriptionText.translation.first?.text ?? ""

            let severity: AlertSeverity
            switch alert.effect {
            case .noService, .reducedService: severity = .critical
            case .significantDelays, .detour: severity = .warning
            default: severity = .info
            }

            let start = alert.activePeriod.first.map { Date(timeIntervalSince1970: TimeInterval($0.start)) } ?? .now
            let end   = alert.activePeriod.first.flatMap { p in
                p.end > 0 ? Date(timeIntervalSince1970: TimeInterval(p.end)) : nil
            }

            results.append(ServiceAlert(
                id: entity.id,
                affectedRouteIDs: affectedRoutes,
                affectedStopIDs: affectedStops,
                headerText: header,
                descriptionText: description,
                severity: severity,
                activePeriodStart: start,
                activePeriodEnd: end
            ))
        }

        return results
    }
}

// MARK: - Bundled subway stop lookup (replaces GTFS static parse in MVP)

/// Provides a small in-memory database of NYC subway stops for nearby-stop queries.
/// In a production build, this would be generated from the MTA's GTFS static stops.txt.
final class SubwayStopDatabase: @unchecked Sendable {
    static let shared = SubwayStopDatabase()

    struct StopRecord {
        let id: String
        let name: String
        let lat: Double
        let lon: Double
        let routeTypes: [Int]
    }

    // Loaded lazily from a bundled CSV/JSON; empty until loaded
    private var stops: [StopRecord] = []

    private init() {
        // Load bundled stop records (simplified subset for MVP)
        // A full implementation loads MTA's stops.txt from the bundle
        stops = Self.hardcodedStops
    }

    func stopsNear(lat: Double, lon: Double, radiusMeters: Int, agencyID: String) -> [TransitStop] {
        let radiusDegrees = Double(radiusMeters) / 111_000.0

        return stops
            .filter { abs($0.lat - lat) <= radiusDegrees && abs($0.lon - lon) <= radiusDegrees }
            .filter { haversineMeters(lat1: lat, lon1: lon, lat2: $0.lat, lon2: $0.lon) <= Double(radiusMeters) }
            .map { record in
                TransitStop(
                    id: record.id,
                    name: record.name,
                    latitude: record.lat,
                    longitude: record.lon,
                    agencyID: agencyID,
                    routeTypes: record.routeTypes
                )
            }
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

    // A representative subset of NYC subway stops.
    // Generated from MTA GTFS stops.txt — expand for full coverage.
    private static let hardcodedStops: [StopRecord] = [
        StopRecord(id: "101", name: "Van Cortlandt Park-242 St", lat: 40.889248, lon: -73.898583, routeTypes: [1]),
        StopRecord(id: "120", name: "Times Sq-42 St", lat: 40.755983, lon: -73.986229, routeTypes: [1]),
        StopRecord(id: "127", name: "Times Sq-42 St (1/2/3)", lat: 40.754672, lon: -73.987495, routeTypes: [1]),
        StopRecord(id: "132", name: "Fulton St", lat: 40.709416, lon: -74.007779, routeTypes: [1]),
        StopRecord(id: "201", name: "Wakefield-241 St", lat: 40.903125, lon: -73.850550, routeTypes: [1]),
        StopRecord(id: "A02", name: "Inwood-207 St", lat: 40.868072, lon: -73.919899, routeTypes: [1]),
        StopRecord(id: "A27", name: "42 St-Port Authority", lat: 40.757308, lon: -74.000840, routeTypes: [1]),
        StopRecord(id: "A32", name: "34 St-Penn Station", lat: 40.752287, lon: -73.993391, routeTypes: [1]),
        StopRecord(id: "A36", name: "Fulton St (A/C/E)", lat: 40.710374, lon: -74.009509, routeTypes: [1]),
        StopRecord(id: "D01", name: "Norwood-205 St", lat: 40.874811, lon: -73.878855, routeTypes: [1]),
        StopRecord(id: "D21", name: "47-50 Sts-Rockefeller Ctr", lat: 40.758663, lon: -73.981329, routeTypes: [1]),
        StopRecord(id: "L01", name: "8 Av", lat: 40.739549, lon: -74.002116, routeTypes: [1]),
        StopRecord(id: "L06", name: "14 St-Union Sq", lat: 40.734789, lon: -73.990488, routeTypes: [1]),
        StopRecord(id: "L17", name: "Canarsie-Rockaway Pkwy", lat: 40.646654, lon: -73.901890, routeTypes: [1]),
        StopRecord(id: "R01", name: "Astoria-Ditmars Blvd", lat: 40.775036, lon: -73.912034, routeTypes: [1]),
        StopRecord(id: "R16", name: "Times Sq-42 St (N/Q/R/W)", lat: 40.754672, lon: -73.987495, routeTypes: [1]),
        StopRecord(id: "R23", name: "14 St-Union Sq (N/Q/R/W)", lat: 40.735736, lon: -73.990964, routeTypes: [1]),
        StopRecord(id: "R31", name: "Jay St-MetroTech", lat: 40.692404, lon: -73.985984, routeTypes: [1]),
        StopRecord(id: "F12", name: "47-50 Sts-Rockefeller Ctr (B/D/F/M)", lat: 40.758663, lon: -73.981329, routeTypes: [1]),
        StopRecord(id: "F14", name: "42 St-Bryant Park", lat: 40.754222, lon: -73.984569, routeTypes: [1]),
        StopRecord(id: "F24", name: "14 St (F/M)", lat: 40.738228, lon: -74.000664, routeTypes: [1]),
        StopRecord(id: "G22", name: "Court Sq", lat: 40.746554, lon: -73.943832, routeTypes: [1]),
        StopRecord(id: "J12", name: "Fulton St (J/Z)", lat: 40.710197, lon: -74.000495, routeTypes: [1]),
        StopRecord(id: "701", name: "34 St-Hudson Yards (7)", lat: 40.755983, lon: -74.001966, routeTypes: [1]),
        StopRecord(id: "702", name: "Times Sq-42 St (7)", lat: 40.755477, lon: -73.987691, routeTypes: [1]),
    ]
}
