import Foundation
import SwiftData

public enum AlertSeverity: String, Codable, Sendable {
    case info, warning, critical
}

@Model
public final class ServiceAlert {
    @Attribute(.unique) public var id: String
    public var affectedRouteIDs: [String]
    public var affectedStopIDs: [String]
    public var headerText: String
    public var descriptionText: String
    public var severityRaw: String
    public var activePeriodStart: Date
    public var activePeriodEnd: Date?
    public var fetchedAt: Date

    public init(
        id: String,
        affectedRouteIDs: [String] = [],
        affectedStopIDs: [String] = [],
        headerText: String,
        descriptionText: String = "",
        severity: AlertSeverity = .info,
        activePeriodStart: Date = .now,
        activePeriodEnd: Date? = nil,
        fetchedAt: Date = .now
    ) {
        self.id = id
        self.affectedRouteIDs = affectedRouteIDs
        self.affectedStopIDs = affectedStopIDs
        self.headerText = headerText
        self.descriptionText = descriptionText
        self.severityRaw = severity.rawValue
        self.activePeriodStart = activePeriodStart
        self.activePeriodEnd = activePeriodEnd
        self.fetchedAt = fetchedAt
    }

    public var severity: AlertSeverity {
        AlertSeverity(rawValue: severityRaw) ?? .info
    }

    public var isActive: Bool {
        let now = Date.now
        guard now >= activePeriodStart else { return false }
        if let end = activePeriodEnd { return now <= end }
        return true
    }
}
