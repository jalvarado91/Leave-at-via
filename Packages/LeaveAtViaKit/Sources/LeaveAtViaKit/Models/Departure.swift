import Foundation
import SwiftData

@Model
public final class Departure {
    @Attribute(.unique) public var id: String
    public var stopID: String
    public var routeID: String
    public var routeShortName: String
    public var headsign: String
    public var scheduledTime: Date
    public var predictedTime: Date?
    public var isRealtime: Bool
    public var alertIDs: [String]
    public var routeType: Int    // GTFS route_type: 1=subway, 3=bus, etc.
    public var fetchedAt: Date

    public init(
        id: String,
        stopID: String,
        routeID: String,
        routeShortName: String,
        headsign: String,
        scheduledTime: Date,
        predictedTime: Date? = nil,
        isRealtime: Bool = false,
        alertIDs: [String] = [],
        routeType: Int = 3,
        fetchedAt: Date = .now
    ) {
        self.id = id
        self.stopID = stopID
        self.routeID = routeID
        self.routeShortName = routeShortName
        self.headsign = headsign
        self.scheduledTime = scheduledTime
        self.predictedTime = predictedTime
        self.isRealtime = isRealtime
        self.alertIDs = alertIDs
        self.routeType = routeType
        self.fetchedAt = fetchedAt
    }

    public var effectiveTime: Date { predictedTime ?? scheduledTime }
    public var isRail: Bool { routeType < 3 }
}
