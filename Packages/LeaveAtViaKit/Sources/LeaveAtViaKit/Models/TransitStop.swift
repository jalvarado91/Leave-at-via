import Foundation
import SwiftData

@Model
public final class TransitStop {
    @Attribute(.unique) public var id: String
    public var name: String
    public var latitude: Double
    public var longitude: Double
    public var agencyID: String
    public var routeTypes: [Int]
    public var lastSeen: Date

    public init(
        id: String,
        name: String,
        latitude: Double,
        longitude: Double,
        agencyID: String,
        routeTypes: [Int],
        lastSeen: Date = .now
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.agencyID = agencyID
        self.routeTypes = routeTypes
        self.lastSeen = lastSeen
    }

    // GTFS route_type values
    public var primaryRouteType: Int { routeTypes.min() ?? 3 }
    public var isRail: Bool { primaryRouteType < 3 }
}
