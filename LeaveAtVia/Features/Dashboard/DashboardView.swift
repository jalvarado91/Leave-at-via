import SwiftUI
import SwiftData
import LeaveAtViaKit

struct DashboardView: View {
    @StateObject private var vm = DashboardViewModel()
    @Query(
        filter: #Predicate<LeaveByEntry> { entry in
            entry.eventTime > Date.distantPast   // all entries; filtered in-view
        },
        sort: \LeaveByEntry.leaveByTime
    )
    private var allLeaveBys: [LeaveByEntry]

    private var todayLeaveBys: [LeaveByEntry] {
        allLeaveBys.filter { Calendar.current.isDateInToday($0.eventTime) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !vm.alerts.isEmpty {
                        alertsSection
                    }
                    departuresSection
                    if !todayLeaveBys.isEmpty {
                        leaveBysTodaySection
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }
            .navigationTitle("Now")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if vm.isLoading {
                        ProgressView()
                    } else {
                        Button { vm.refresh() } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .overlay {
                if vm.isLoading && vm.topDepartures.isEmpty {
                    ProgressView("Finding transit nearby…")
                }
            }
        }
        .onAppear { vm.onAppear() }
        .onDisappear { vm.onDisappear() }
    }

    // MARK: - Sections

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Service Alerts", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)

            ForEach(vm.alerts.prefix(3), id: \.id) { alert in
                AlertBannerView(alert: alert)
            }
        }
    }

    private var departuresSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Nearby Departures", systemImage: "tram.fill")
                    .font(.headline)
                Spacer()
                if vm.isLocationStale {
                    Label("Location unavailable", systemImage: "location.slash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if vm.topDepartures.isEmpty && !vm.isLoading {
                ContentUnavailableView(
                    "No departures found",
                    systemImage: "tram",
                    description: Text("Check your location or transit data.")
                )
            } else {
                ForEach(Array(vm.topDepartures.enumerated()), id: \.offset) { _, pair in
                    DepartureCardView(stop: pair.stop, departure: pair.departure)
                }
            }

            if let error = vm.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    private var leaveBysTodaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Today's Leave Bys", systemImage: "calendar.badge.clock")
                .font(.headline)

            ForEach(todayLeaveBys) { entry in
                LeaveByRowView(entry: entry)
            }
        }
    }
}
