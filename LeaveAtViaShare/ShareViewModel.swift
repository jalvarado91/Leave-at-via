import Foundation
import SwiftUI
import SwiftData
import WidgetKit
import LeaveAtViaKit

@MainActor
final class ShareViewModel: ObservableObject {
    @Published var destination = ""
    @Published var eventTime = Date.now.addingTimeInterval(3600)
    @Published var routeSummary = ""
    @Published var bufferMinutes: Int
    @Published var isExtracting = false
    @Published var extractionSource: ExtractionResult.ExtractionSource?
    @Published var extractionError: String?
    @Published var isSaved = false

    private let pipeline = ExtractionPipeline()
    private let input: ShareInput
    private let container: ModelContainer?

    init(input: ShareInput, container: ModelContainer?) {
        self.input = input
        self.container = container
        self.bufferMinutes = AppGroupDefaults.bufferMinutes
    }

    var leaveByTime: Date {
        let travelSeconds: TimeInterval = 30 * 60   // MVP estimate
        return eventTime
            .addingTimeInterval(-travelSeconds)
            .addingTimeInterval(-TimeInterval(bufferMinutes * 60))
    }

    func runExtraction() {
        Task { await extract() }
    }

    func save() {
        guard let context = container.map({ ModelContext($0) }) else { return }

        // Thumbnail screenshot data (max 200 KB)
        let screenshotData = input.image.flatMap { img -> Data? in
            img.preparingThumbnail(of: CGSize(width: 300, height: 400))?
               .jpegData(compressionQuality: 0.7)
        }

        let entry = LeaveByEntry(
            destinationLabel: destination,
            destinationRaw: destination,
            eventTime: eventTime,
            leaveByTime: leaveByTime,
            routeSummary: routeSummary,
            bufferMinutes: bufferMinutes,
            screenshotData: screenshotData
        )
        context.insert(entry)
        try? context.save()

        // Tell WidgetKit to reload so the new entry can appear in the large widget
        WidgetCenter.shared.reloadAllTimelines()
        isSaved = true
    }

    // MARK: - Private

    private func extract() async {
        isExtracting = true
        extractionError = nil

        let result: ExtractionResult
        if let image = input.image {
            result = await pipeline.extract(from: image)
        } else if let text = input.text {
            result = await pipeline.extract(fromText: text)
        } else {
            isExtracting = false
            return
        }

        destination = result.destinationLabel
        if let date = result.eventDate { eventTime = date }
        extractionSource = result.source
        isExtracting = false

        // Geocode asynchronously to get coordinates (stored for future routing)
        if !destination.isEmpty {
            _ = await pipeline.geocode(destination: destination)
        }
    }
}
