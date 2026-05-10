import Foundation
import CoreLocation

public struct AgencyInfo: Codable, Sendable {
    public let id: String
    public let name: String
    public let obaBaseURL: String?
    public let gtfsrtTripUpdatesURL: String?
    public let gtfsrtAlertsURL: String?
    public let coverageBounds: CoverageBounds?
    public let requiresAPIKey: Bool

    public struct CoverageBounds: Codable, Sendable {
        public let minLat: Double
        public let maxLat: Double
        public let minLon: Double
        public let maxLon: Double

        public func contains(lat: Double, lon: Double) -> Bool {
            lat >= minLat && lat <= maxLat && lon >= minLon && lon <= maxLon
        }
    }
}

public actor AgencyRegistry {
    public static let shared = AgencyRegistry()

    private var agencies: [AgencyInfo] = []
    private var loaded = false

    private init() {}

    public func loadIfNeeded() async throws {
        guard !loaded else { return }
        guard let url = Bundle.module.url(forResource: "agencies", withExtension: "json",
                                          subdirectory: "Transit/Resources") else {
            throw TransitProviderError.parseError("agencies.json not found in bundle")
        }
        let data = try Data(contentsOf: url)
        agencies = try JSONDecoder().decode([AgencyInfo].self, from: data)
        loaded = true
    }

    public func agenciesNear(lat: Double, lon: Double) async throws -> [AgencyInfo] {
        try await loadIfNeeded()
        return agencies.filter { agency in
            guard let bounds = agency.coverageBounds else { return false }
            return bounds.contains(lat: lat, lon: lon)
        }
    }
}
