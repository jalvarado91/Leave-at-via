import SwiftUI
import SwiftData
import LeaveAtViaKit
import WidgetKit

@main
struct LeaveAtViaApp: App {
    @StateObject private var locationService = LocationService.shared
    private let container: ModelContainer

    init() {
        do {
            container = try makeSharedModelContainer()
        } catch {
            fatalError("Failed to create SwiftData container: \(error)")
        }
        Task { await configureTransitProviders() }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(locationService)
                .modelContainer(container)
        }
    }

    private func configureTransitProviders() async {
        let registry = AgencyRegistry.shared
        guard let (lat, lon, _) = AppGroupDefaults.lastLocation() else {
            // Use a NYC default until we have a real location
            await configureNYCProviders()
            return
        }
        guard let agencies = try? await registry.agenciesNear(lat: lat, lon: lon) else { return }
        var providers: [any TransitProvider] = []
        for agency in agencies {
            if let _ = agency.gtfsrtTripUpdatesURL, let provider = try? MTAProvider(agencyInfo: agency) {
                providers.append(provider)
            } else if let _ = agency.obaBaseURL, let provider = try? OBAProvider(agencyInfo: agency) {
                providers.append(provider)
            }
        }
        if providers.isEmpty { await configureNYCProviders() }
        else { await TransitService.shared.setProviders(providers) }
    }

    private func configureNYCProviders() async {
        let registry = AgencyRegistry.shared
        guard let agencies = try? await registry.agenciesNear(lat: 40.7128, lon: -74.0060) else { return }
        let providers: [any TransitProvider] = agencies.compactMap { agency in
            try? MTAProvider(agencyInfo: agency)
        }
        await TransitService.shared.setProviders(providers)
    }
}

struct RootView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some View {
        if onboardingComplete {
            MainTabView()
        } else {
            OnboardingFlow()
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Now", systemImage: "tram.fill") }

            LeaveByListView()
                .tabItem { Label("Leave Bys", systemImage: "calendar.badge.clock") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}
