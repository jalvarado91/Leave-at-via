import SwiftUI
import LeaveAtViaKit

struct AlertBannerView: View {
    let alert: ServiceAlert
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: iconName)
                    .foregroundStyle(alertColor)
                Text(alert.headerText)
                    .font(.subheadline).fontWeight(.medium)
                    .lineLimit(expanded ? nil : 2)
                Spacer()
                Button {
                    withAnimation { expanded.toggle() }
                } label: {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
            }

            if expanded && !alert.descriptionText.isEmpty {
                Text(alert.descriptionText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !alert.affectedRouteIDs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(alert.affectedRouteIDs.prefix(8), id: \.self) { routeID in
                            Text(routeID)
                                .font(.caption2).fontWeight(.bold)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(alertColor.opacity(0.15), in: Capsule())
                                .foregroundStyle(alertColor)
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(alertColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(alertColor.opacity(0.3), lineWidth: 1))
    }

    private var alertColor: Color {
        switch alert.severity {
        case .critical: return .red
        case .warning: return .orange
        case .info: return .blue
        }
    }

    private var iconName: String {
        switch alert.severity {
        case .critical: return "xmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }
}
