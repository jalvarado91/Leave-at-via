import SwiftUI
import LeaveAtViaKit

struct LeaveByRowView: View {
    let entry: LeaveByEntry
    @State private var now = Date.now
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.destinationLabel)
                    .font(.subheadline).fontWeight(.semibold)
                    .lineLimit(1)
                Spacer()
                countdownBadge
            }

            HStack(spacing: 4) {
                Image(systemName: "arrow.right.circle")
                    .font(.caption2)
                Text(entry.routeSummary.isEmpty ? "Route TBD" : entry.routeSummary)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)

            Text("Leave by \(DateParsingHelpers.leaveByLabel(for: entry.leaveByTime))")
                .font(.caption)
                .foregroundStyle(entry.isOverdue ? .red : .secondary)
        }
        .padding(.vertical, 2)
        .onReceive(timer) { now = $0 }
    }

    private var countdownBadge: some View {
        let minutes = entry.minutesUntilLeave
        return Group {
            if entry.isOverdue {
                Label("Overdue", systemImage: "exclamationmark.circle.fill")
                    .font(.caption).fontWeight(.medium)
                    .foregroundStyle(.red)
            } else if minutes <= 15 {
                Text("Leave in \(minutes)m")
                    .font(.caption).fontWeight(.semibold)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.orange.opacity(0.15), in: Capsule())
                    .foregroundStyle(.orange)
            } else {
                Text(DateParsingHelpers.leaveByLabel(for: entry.leaveByTime))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
