import Foundation

/// Lightweight App Group UserDefaults bridge for data that needs to flow
/// between the main app, widget extension, and share extension without
/// opening the full SwiftData store.
public enum AppGroupDefaults {
    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }

    // MARK: - Location

    public static func setLastLocation(lat: Double, lon: Double) {
        defaults?.set(lat, forKey: "lastLat")
        defaults?.set(lon, forKey: "lastLon")
        defaults?.set(Date.now.timeIntervalSince1970, forKey: "lastLocationTimestamp")
    }

    public static func lastLocation() -> (lat: Double, lon: Double, timestamp: Date)? {
        guard let d = defaults,
              d.object(forKey: "lastLat") != nil else { return nil }
        let lat = d.double(forKey: "lastLat")
        let lon = d.double(forKey: "lastLon")
        let ts  = d.double(forKey: "lastLocationTimestamp")
        return (lat, lon, Date(timeIntervalSince1970: ts))
    }

    public static var isLocationStale: Bool {
        guard let (_, _, timestamp) = lastLocation() else { return true }
        return Date.now.timeIntervalSince(timestamp) > 1800   // 30 min
    }

    // MARK: - Onboarding

    public static var hasCompletedOnboarding: Bool {
        get { defaults?.bool(forKey: "onboardingComplete") ?? false }
        set { defaults?.set(newValue, forKey: "onboardingComplete") }
    }

    // MARK: - Settings

    public static var walkingSpeedMPS: Double {
        get { defaults?.double(forKey: "walkingSpeedMPS").nonZero ?? 1.4 }
        set { defaults?.set(newValue, forKey: "walkingSpeedMPS") }
    }

    public static var bufferMinutes: Int {
        get { defaults?.integer(forKey: "bufferMinutes").nonZero ?? 10 }
        set { defaults?.set(newValue, forKey: "bufferMinutes") }
    }

    public static var preferredAgencyIDs: [String] {
        get { defaults?.stringArray(forKey: "preferredAgencyIDs") ?? [] }
        set { defaults?.set(newValue, forKey: "preferredAgencyIDs") }
    }
}

private extension Double {
    var nonZero: Double? { self == 0 ? nil : self }
}

private extension Int {
    var nonZero: Int? { self == 0 ? nil : self }
}
