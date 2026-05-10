import Foundation
import SwiftData

@Model
public final class LeaveByEntry {
    @Attribute(.unique) public var id: UUID
    public var destinationLabel: String
    public var destinationRaw: String
    public var eventTime: Date
    public var leaveByTime: Date
    public var routeSummary: String
    public var bufferMinutes: Int
    public var screenshotData: Data?
    public var createdAt: Date

    public init(
        id: UUID = .init(),
        destinationLabel: String,
        destinationRaw: String = "",
        eventTime: Date,
        leaveByTime: Date,
        routeSummary: String = "",
        bufferMinutes: Int = 10,
        screenshotData: Data? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.destinationLabel = destinationLabel
        self.destinationRaw = destinationRaw
        self.eventTime = eventTime
        self.leaveByTime = leaveByTime
        self.routeSummary = routeSummary
        self.bufferMinutes = bufferMinutes
        self.screenshotData = screenshotData
        self.createdAt = createdAt
    }

    public var isToday: Bool {
        Calendar.current.isDateInToday(eventTime)
    }

    public var minutesUntilLeave: Int {
        Int(leaveByTime.timeIntervalSinceNow / 60)
    }

    public var isOverdue: Bool {
        leaveByTime < .now
    }
}
