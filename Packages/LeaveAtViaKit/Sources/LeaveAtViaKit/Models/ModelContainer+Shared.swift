import Foundation
import SwiftData

public let appGroupIdentifier = "group.com.leaveatvia.app"

public func makeSharedModelContainer() throws -> ModelContainer {
    let schema = Schema([
        TransitStop.self,
        Departure.self,
        ServiceAlert.self,
        LeaveByEntry.self,
    ])

    let storeURL: URL
    if let groupURL = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: appGroupIdentifier
    ) {
        storeURL = groupURL.appending(path: "LeaveAtVia.sqlite")
    } else {
        // Fallback for unit tests / previews where App Group isn't configured
        storeURL = URL.applicationSupportDirectory.appending(path: "LeaveAtVia.sqlite")
    }

    let config = ModelConfiguration(schema: schema, url: storeURL)
    return try ModelContainer(for: schema, configurations: [config])
}
