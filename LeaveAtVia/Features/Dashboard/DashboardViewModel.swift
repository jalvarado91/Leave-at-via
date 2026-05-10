import Foundation
import Combine
import CoreLocation
import LeaveAtViaKit

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var topDepartures: [(stop: TransitStop, departure: Departure)] = []
    @Published var alerts: [ServiceAlert] = []
    @Published var isLoading = false
    @Published var error: String?
    @Published var lastRefreshed: Date?
    @Published var isLocationStale = false

    private let transitService = TransitService.shared
    private let locationService = LocationService.shared
    private var refreshTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?

    func onAppear() {
        locationService.startUpdating()
        startAutoRefresh()
    }

    func onDisappear() {
        timerTask?.cancel()
        timerTask = nil
    }

    func refresh() {
        refreshTask?.cancel()
        refreshTask = Task { await fetchNearby() }
    }

    // MARK: - Private

    private func startAutoRefresh() {
        timerTask?.cancel()
        timerTask = Task {
            await fetchNearby()
            // Refresh every 30 seconds while visible
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                guard !Task.isCancelled else { break }
                await fetchNearby()
            }
        }
    }

    private func fetchNearby() async {
        let location: (lat: Double, lon: Double)
        if let loc = locationService.currentLocation {
            location = (loc.coordinate.latitude, loc.coordinate.longitude)
            isLocationStale = false
        } else if let stored = AppGroupDefaults.lastLocation(), !AppGroupDefaults.isLocationStale {
            location = (stored.lat, stored.lon)
            isLocationStale = false
        } else {
            // Default to Midtown Manhattan if no location yet
            location = (40.7549, -73.9840)
            isLocationStale = true
        }

        isLoading = topDepartures.isEmpty
        error = nil

        do {
            let transit = try await transitService.fetchNearby(
                lat: location.lat,
                lon: location.lon,
                radiusMeters: 600
            )
            topDepartures = transitService.topDepartures(from: transit, limit: 6)
            alerts = transit.alerts.filter(\.isActive)
            lastRefreshed = .now
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }
}
