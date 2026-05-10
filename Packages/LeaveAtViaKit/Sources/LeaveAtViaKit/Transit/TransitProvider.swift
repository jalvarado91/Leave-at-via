import Foundation

/// Implemented by each transit agency/data-source adapter.
/// All methods are called from background async contexts — conformers must be Sendable.
public protocol TransitProvider: Sendable {
    var agencyID: String { get }
    var agencyName: String { get }

    func fetchNearbyStops(lat: Double, lon: Double, radiusMeters: Int) async throws -> [TransitStop]
    func fetchDepartures(stopID: String) async throws -> [Departure]
    func fetchAlerts(routeIDs: [String]) async throws -> [ServiceAlert]
}

public enum TransitProviderError: Error, LocalizedError {
    case networkError(underlying: Error)
    case parseError(String)
    case unsupportedRegion
    case rateLimited

    public var errorDescription: String? {
        switch self {
        case .networkError(let e): return "Network error: \(e.localizedDescription)"
        case .parseError(let msg): return "Parse error: \(msg)"
        case .unsupportedRegion: return "No transit data available for this region."
        case .rateLimited: return "Transit API rate limit exceeded. Try again shortly."
        }
    }
}
