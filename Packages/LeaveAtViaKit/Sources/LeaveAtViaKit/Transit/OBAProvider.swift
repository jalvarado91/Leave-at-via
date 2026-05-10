import Foundation

/// OneBusAway REST API provider — covers many US cities with a unified JSON API.
public final class OBAProvider: TransitProvider, @unchecked Sendable {
    public let agencyID: String
    public let agencyName: String

    private let baseURL: URL
    private let apiKey: String
    private let session: URLSession

    public init(agencyInfo: AgencyInfo, apiKey: String = "org.onebusaway.iphone") throws {
        guard let obaURLString = agencyInfo.obaBaseURL,
              let obaURL = URL(string: obaURLString) else {
            throw TransitProviderError.parseError("No OBA base URL for \(agencyInfo.name)")
        }
        self.agencyID = agencyInfo.id
        self.agencyName = agencyInfo.name
        self.baseURL = obaURL
        self.apiKey = apiKey

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)
    }

    // MARK: - TransitProvider

    public func fetchNearbyStops(lat: Double, lon: Double, radiusMeters: Int) async throws -> [TransitStop] {
        var components = URLComponents(url: baseURL.appending(path: "/api/where/stops-for-location.json"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "lat", value: String(lat)),
            URLQueryItem(name: "lon", value: String(lon)),
            URLQueryItem(name: "radius", value: String(radiusMeters)),
        ]
        let data = try await fetch(components.url!)
        return try parseStops(from: data)
    }

    public func fetchDepartures(stopID: String) async throws -> [Departure] {
        var components = URLComponents(url: baseURL.appending(path: "/api/where/arrivals-and-departures-for-stop/\(stopID).json"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "minutesBefore", value: "0"),
            URLQueryItem(name: "minutesAfter", value: "60"),
        ]
        let data = try await fetch(components.url!)
        return try parseDepartures(from: data, stopID: stopID)
    }

    public func fetchAlerts(routeIDs: [String]) async throws -> [ServiceAlert] {
        // OBA surfaces alerts inline in arrivals-and-departures; return empty here
        // and parse alerts per-stop in fetchDepartures in a full implementation.
        return []
    }

    // MARK: - Private

    private func fetch(_ url: URL) async throws -> Data {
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

    private func parseStops(from data: Data) throws -> [TransitStop] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["data"] as? [String: Any],
              let references = dataObj["references"] as? [String: Any],
              let stopsArray = references["stops"] as? [[String: Any]] else {
            throw TransitProviderError.parseError("Unexpected OBA stops response shape")
        }

        return stopsArray.compactMap { stop -> TransitStop? in
            guard let id = stop["id"] as? String,
                  let name = stop["name"] as? String,
                  let lat = stop["lat"] as? Double,
                  let lon = stop["lon"] as? Double else { return nil }
            let routeType = (stop["routeIds"] as? [String]) != nil ? [3] : [3] // default bus; refined below
            return TransitStop(
                id: id,
                name: name,
                latitude: lat,
                longitude: lon,
                agencyID: agencyID,
                routeTypes: routeType
            )
        }
    }

    private func parseDepartures(from data: Data, stopID: String) throws -> [Departure] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["data"] as? [String: Any],
              let entry = dataObj["entry"] as? [String: Any],
              let arrivalsAndDepartures = entry["arrivalsAndDepartures"] as? [[String: Any]] else {
            throw TransitProviderError.parseError("Unexpected OBA departures response shape")
        }

        let now = Date.now
        return arrivalsAndDepartures.compactMap { ad -> Departure? in
            guard let routeID = ad["routeId"] as? String,
                  let headsign = ad["tripHeadsign"] as? String,
                  let scheduledMs = ad["scheduledDepartureTime"] as? Int64 else { return nil }

            let scheduledTime = Date(timeIntervalSince1970: TimeInterval(scheduledMs) / 1000)
            guard scheduledTime > now else { return nil }

            let predictedMs = ad["predictedDepartureTime"] as? Int64 ?? 0
            let predictedTime: Date? = predictedMs > 0
                ? Date(timeIntervalSince1970: TimeInterval(predictedMs) / 1000)
                : nil
            let isRealtime = (ad["predicted"] as? Bool) ?? false
            let routeShortName = (ad["routeShortName"] as? String) ?? routeID

            return Departure(
                id: "\(routeID)-\(stopID)-\(scheduledMs)",
                stopID: stopID,
                routeID: routeID,
                routeShortName: routeShortName,
                headsign: headsign,
                scheduledTime: scheduledTime,
                predictedTime: predictedTime,
                isRealtime: isRealtime,
                routeType: 3   // OBA default; route type refined from static data in production
            )
        }.sorted { $0.effectiveTime < $1.effectiveTime }
    }
}
