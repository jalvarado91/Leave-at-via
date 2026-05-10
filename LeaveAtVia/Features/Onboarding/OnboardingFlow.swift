import SwiftUI
import LeaveAtViaKit

struct OnboardingFlow: View {
    @EnvironmentObject private var locationService: LocationService
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var step = 0
    @State private var discoveredAgencies: [AgencyInfo] = []
    @State private var isDiscovering = false
    @State private var showAPIKeyStep = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $step) {
                    welcomeStep.tag(0)
                    locationStep.tag(1)
                    agencyStep.tag(2)
                    if showAPIKeyStep { apiKeyStep.tag(3) }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
            }
        }
    }

    // MARK: - Steps

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "tram.fill")
                .font(.system(size: 80))
                .foregroundStyle(.blue)
            Text("Leave at via")
                .font(.largeTitle).fontWeight(.bold)
            Text("Know exactly when to leave to catch your next train or bus.")
                .font(.headline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button("Get Started") { withAnimation { step = 1 } }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer()
        }
        .padding()
    }

    private var locationStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "location.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)
            Text("Find Transit Nearby")
                .font(.title).fontWeight(.bold)
            Text("Leave at via uses your location to show upcoming departures from stops within walking distance.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button("Allow Location Access") {
                locationService.requestPermission()
                locationService.startUpdating()
                Task { await discoverAgencies() }
                withAnimation { step = 2 }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Button("Not now") { withAnimation { step = 2 } }
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
    }

    private var agencyStep: some View {
        VStack(spacing: 24) {
            Spacer()
            if isDiscovering {
                ProgressView("Finding your transit…")
            } else if discoveredAgencies.isEmpty {
                Image(systemName: "tram.circle")
                    .font(.system(size: 60)).foregroundStyle(.secondary)
                Text("No agencies found")
                    .font(.title2).fontWeight(.semibold)
                Text("We'll still try to show NYC transit data by default.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60)).foregroundStyle(.green)
                Text("Found your transit!")
                    .font(.title2).fontWeight(.bold)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(discoveredAgencies, id: \.id) { agency in
                        Label(agency.name, systemImage: "tram")
                            .font(.subheadline)
                    }
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
            Spacer()
            Button("Continue") {
                showAPIKeyStep = true
                withAnimation { step = 3 }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isDiscovering)
            Spacer()
        }
        .padding()
    }

    private var apiKeyStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "cpu")
                .font(.system(size: 60)).foregroundStyle(.purple)
            Text("Smarter Event Import")
                .font(.title).fontWeight(.bold)
            Text("Add a Claude API key to extract event details from screenshots more accurately. This is optional — on-device parsing works without it.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button("Set up later in Settings") {
                finish()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Button("Skip") { finish() }
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
    }

    // MARK: - Helpers

    private func discoverAgencies() async {
        isDiscovering = true
        let location = locationService.currentLocation
        let lat = location?.coordinate.latitude ?? 40.7128
        let lon = location?.coordinate.longitude ?? -74.0060
        discoveredAgencies = (try? await AgencyRegistry.shared.agenciesNear(lat: lat, lon: lon)) ?? []
        isDiscovering = false
    }

    private func finish() {
        onboardingComplete = true
    }
}
