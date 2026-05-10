import SwiftUI
import SwiftData
import LeaveAtViaKit

struct LeaveByDetailView: View {
    @Bindable var entry: LeaveByEntry
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Destination") {
                TextField("Where are you going?", text: $entry.destinationLabel)
                    .onChange(of: entry.eventTime) { recalculate() }
            }

            Section("Event Time") {
                DatePicker("Event date & time", selection: $entry.eventTime, displayedComponents: [.date, .hourAndMinute])
                    .onChange(of: entry.eventTime) { recalculate() }
            }

            Section("Route") {
                TextField("Via…", text: $entry.routeSummary)
            }

            Section("Buffer") {
                Stepper("\(entry.bufferMinutes) min buffer", value: $entry.bufferMinutes, in: 0...30, step: 5)
                    .onChange(of: entry.bufferMinutes) { recalculate() }
            }

            Section("Calculated Leave By") {
                HStack {
                    Image(systemName: "clock.arrow.circlepath")
                    Text(DateParsingHelpers.leaveByLabel(for: entry.leaveByTime))
                        .fontWeight(.semibold)
                }
            }

            if let data = entry.screenshotData, let image = UIImage(data: data) {
                Section("Source Screenshot") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(8)
                }
            }
        }
        .navigationTitle(entry.destinationLabel.isEmpty ? "Leave By" : entry.destinationLabel)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") { save() }
            }
        }
    }

    private func recalculate() {
        let travelSeconds: TimeInterval = 30 * 60   // 30 min MVP estimate
        entry.leaveByTime = entry.eventTime
            .addingTimeInterval(-travelSeconds)
            .addingTimeInterval(-TimeInterval(entry.bufferMinutes * 60))
    }

    private func save() {
        try? context.save()
        dismiss()
    }
}

struct ManualAddLeaveByView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var destination = ""
    @State private var eventTime = Date.now.addingTimeInterval(3600)
    @State private var routeSummary = ""
    @State private var bufferMinutes = AppGroupDefaults.bufferMinutes

    var body: some View {
        NavigationStack {
            Form {
                Section("Destination") {
                    TextField("Where are you going?", text: $destination)
                }
                Section("Event Time") {
                    DatePicker("Date & time", selection: $eventTime, displayedComponents: [.date, .hourAndMinute])
                }
                Section("Route") {
                    TextField("Via… (optional)", text: $routeSummary)
                }
                Section("Buffer") {
                    Stepper("\(bufferMinutes) min buffer", value: $bufferMinutes, in: 0...30, step: 5)
                }
            }
            .navigationTitle("New Leave By")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addEntry() }.disabled(destination.isEmpty)
                }
            }
        }
    }

    private func addEntry() {
        let travelSeconds: TimeInterval = 30 * 60
        let leaveBy = eventTime
            .addingTimeInterval(-travelSeconds)
            .addingTimeInterval(-TimeInterval(bufferMinutes * 60))
        let entry = LeaveByEntry(
            destinationLabel: destination,
            eventTime: eventTime,
            leaveByTime: leaveBy,
            routeSummary: routeSummary,
            bufferMinutes: bufferMinutes
        )
        context.insert(entry)
        try? context.save()
        dismiss()
    }
}
