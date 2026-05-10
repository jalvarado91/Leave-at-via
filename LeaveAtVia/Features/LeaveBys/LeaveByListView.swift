import SwiftUI
import SwiftData
import LeaveAtViaKit

struct LeaveByListView: View {
    @Query(sort: \LeaveByEntry.eventTime) private var entries: [LeaveByEntry]
    @Environment(\.modelContext) private var context
    @State private var showingAddSheet = false

    private var grouped: [(String, [LeaveByEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: entries) { entry -> String in
            if calendar.isDateInToday(entry.eventTime) { return "Today" }
            if calendar.isDateInTomorrow(entry.eventTime) { return "Tomorrow" }
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter.string(from: entry.eventTime)
        }
        return grouped.sorted { lhs, rhs in
            if lhs.key == "Today" { return true }
            if rhs.key == "Today" { return false }
            if lhs.key == "Tomorrow" { return true }
            if rhs.key == "Tomorrow" { return false }
            return lhs.key < rhs.key
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView(
                        "No Leave Bys yet",
                        systemImage: "calendar.badge.plus",
                        description: Text("Share an event or location screenshot to create one.")
                    )
                } else {
                    List {
                        ForEach(grouped, id: \.0) { (section, sectionEntries) in
                            Section(section) {
                                ForEach(sectionEntries) { entry in
                                    NavigationLink {
                                        LeaveByDetailView(entry: entry)
                                    } label: {
                                        LeaveByRowView(entry: entry)
                                    }
                                }
                                .onDelete { offsets in deleteEntries(sectionEntries, at: offsets) }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Leave Bys")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAddSheet = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                ManualAddLeaveByView()
            }
        }
    }

    private func deleteEntries(_ section: [LeaveByEntry], at offsets: IndexSet) {
        for index in offsets {
            context.delete(section[index])
        }
        try? context.save()
    }
}
