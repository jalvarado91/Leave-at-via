import Foundation
import CoreLocation

public struct WalkTimeCalculator: Sendable {
    /// Average walking speed in meters/second (1.4 m/s ≈ 5 km/h)
    public var walkingSpeedMPS: Double

    public init(walkingSpeedMPS: Double = 1.4) {
        self.walkingSpeedMPS = walkingSpeedMPS
    }

    /// Straight-line walk time in seconds from userLocation to stop.
    /// Adds a 20% margin for actual path vs. straight line.
    public func walkSeconds(from userLocation: CLLocation, to stop: TransitStop) -> TimeInterval {
        let stopLocation = CLLocation(latitude: stop.latitude, longitude: stop.longitude)
        let distanceMeters = userLocation.distance(from: stopLocation)
        return (distanceMeters * 1.2) / walkingSpeedMPS
    }

    public func walkMinutes(from userLocation: CLLocation, to stop: TransitStop) -> Int {
        Int(ceil(walkSeconds(from: userLocation, to: stop) / 60))
    }

    /// The latest time you should leave to catch a departure, given walk time.
    public func leaveBy(for departure: Departure, walkSeconds: TimeInterval) -> Date {
        departure.effectiveTime.addingTimeInterval(-walkSeconds)
    }
}
