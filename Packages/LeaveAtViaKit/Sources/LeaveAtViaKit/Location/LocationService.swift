import Foundation
import CoreLocation

public enum LocationAuthStatus: Sendable {
    case notDetermined, denied, restricted, authorized
}

/// Main-actor-bound wrapper around CLLocationManager.
/// Writes the latest location to AppGroupDefaults so the widget can read it.
@MainActor
public final class LocationService: NSObject, ObservableObject {
    public static let shared = LocationService()

    @Published public var currentLocation: CLLocation?
    @Published public var authStatus: LocationAuthStatus = .notDetermined
    @Published public var locationError: Error?

    private let manager = CLLocationManager()

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50   // update every 50 m
        authStatus = mapAuthStatus(manager.authorizationStatus)
    }

    public func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    public func startUpdating() {
        manager.startUpdatingLocation()
    }

    public func stopUpdating() {
        manager.stopUpdatingLocation()
    }

    private func mapAuthStatus(_ status: CLAuthorizationStatus) -> LocationAuthStatus {
        switch status {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        case .restricted: return .restricted
        case .authorizedWhenInUse, .authorizedAlways: return .authorized
        @unknown default: return .notDetermined
        }
    }
}

extension LocationService: CLLocationManagerDelegate {
    public nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let mapped = mapAuth(manager.authorizationStatus)
        Task { @MainActor in self.authStatus = mapped }
    }

    public nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = loc
            self.locationError = nil
            AppGroupDefaults.setLastLocation(lat: loc.coordinate.latitude,
                                             lon: loc.coordinate.longitude)
        }
    }

    public nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.locationError = error }
    }

    private nonisolated func mapAuth(_ status: CLAuthorizationStatus) -> LocationAuthStatus {
        switch status {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        case .restricted: return .restricted
        case .authorizedWhenInUse, .authorizedAlways: return .authorized
        @unknown default: return .notDetermined
        }
    }
}
