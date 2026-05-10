import SwiftUI
import LeaveAtViaKit

struct DepartureCardView: View {
    let stop: TransitStop
    let departure: Departure

    @State private var now = Date.now
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var minutesAway: Int {
        max(0, Int(departure.effectiveTime.timeIntervalSince(now) / 60))
    }

    private var walkCalculator: WalkTimeCalculator {
        WalkTimeCalculator(walkingSpeedMPS: AppGroupDefaults.walkingSpeedMPS)
    }

    var body: some View {
        HStack(spacing: 12) {
            routeBadge
            VStack(alignment: .leading, spacing: 2) {
                Text(departure.headsign)
                    .font(.subheadline).fontWeight(.medium)
                    .lineLimit(1)
                Text(stop.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                countdownBadge
                if departure.isRealtime {
                    Label("Live", systemImage: "dot.radiowaves.left.and.right")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .onReceive(timer) { now = $0 }
    }

    private var routeBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(routeColor)
                .frame(width: 40, height: 40)
            Text(departure.routeShortName)
                .font(.headline).fontWeight(.bold)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private var countdownBadge: some View {
        Text(minutesAway == 0 ? "Now" : "\(minutesAway) min")
            .font(.title3).fontWeight(.semibold)
            .foregroundStyle(minutesAway <= 2 ? .orange : .primary)
    }

    private var routeColor: Color {
        // MTA NYC line colors
        let colors: [String: Color] = [
            "1": Color(red: 0.93, green: 0.20, blue: 0.22),
            "2": Color(red: 0.93, green: 0.20, blue: 0.22),
            "3": Color(red: 0.93, green: 0.20, blue: 0.22),
            "4": Color(red: 0.03, green: 0.53, blue: 0.28),
            "5": Color(red: 0.03, green: 0.53, blue: 0.28),
            "6": Color(red: 0.03, green: 0.53, blue: 0.28),
            "7": Color(red: 0.71, green: 0.25, blue: 0.64),
            "A": Color(red: 0.11, green: 0.36, blue: 0.72),
            "C": Color(red: 0.11, green: 0.36, blue: 0.72),
            "E": Color(red: 0.11, green: 0.36, blue: 0.72),
            "B": Color(red: 0.96, green: 0.49, blue: 0.08),
            "D": Color(red: 0.96, green: 0.49, blue: 0.08),
            "F": Color(red: 0.96, green: 0.49, blue: 0.08),
            "M": Color(red: 0.96, green: 0.49, blue: 0.08),
            "G": Color(red: 0.42, green: 0.73, blue: 0.27),
            "J": Color(red: 0.60, green: 0.40, blue: 0.22),
            "Z": Color(red: 0.60, green: 0.40, blue: 0.22),
            "L": Color(red: 0.60, green: 0.60, blue: 0.60),
            "N": Color(red: 0.98, green: 0.80, blue: 0.07),
            "Q": Color(red: 0.98, green: 0.80, blue: 0.07),
            "R": Color(red: 0.98, green: 0.80, blue: 0.07),
            "W": Color(red: 0.98, green: 0.80, blue: 0.07),
            "S": Color(red: 0.50, green: 0.50, blue: 0.50),
            "SIR": Color(red: 0.11, green: 0.36, blue: 0.72),
        ]
        return colors[departure.routeShortName.uppercased()] ?? .gray
    }
}
