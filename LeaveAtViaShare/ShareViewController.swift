import UIKit
import SwiftUI
import LeaveAtViaKit

/// NSExtensionPrincipalClass — entry point for the share extension.
/// Receives shared content (image or text), presents SwiftUI ShareView.
final class ShareViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        Task { await presentShareView() }
    }

    private func presentShareView() async {
        let input = await extractInput()
        let container = try? makeSharedModelContainer()

        let shareView = ShareView(input: input, container: container) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }

        let hostingVC = UIHostingController(rootView: shareView)
        hostingVC.modalPresentationStyle = .pageSheet
        if let sheet = hostingVC.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(hostingVC, animated: true)
    }

    private func extractInput() async -> ShareInput {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            return ShareInput(image: nil, text: nil)
        }

        var image: UIImage?
        var text: String?

        for item in items {
            for provider in (item.attachments ?? []) {
                if provider.hasItemConformingToTypeIdentifier("public.image"), image == nil {
                    image = await loadImage(from: provider)
                }
                if provider.hasItemConformingToTypeIdentifier("public.plain-text"), text == nil {
                    text = await loadText(from: provider)
                }
            }
        }

        return ShareInput(image: image, text: text)
    }

    private func loadImage(from provider: NSItemProvider) async -> UIImage? {
        await withCheckedContinuation { cont in
            provider.loadItem(forTypeIdentifier: "public.image", options: nil) { item, _ in
                switch item {
                case let img as UIImage:    cont.resume(returning: img)
                case let url as URL:        cont.resume(returning: UIImage(contentsOfFile: url.path))
                case let data as Data:      cont.resume(returning: UIImage(data: data))
                default:                    cont.resume(returning: nil)
                }
            }
        }
    }

    private func loadText(from provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { cont in
            provider.loadItem(forTypeIdentifier: "public.plain-text", options: nil) { item, _ in
                cont.resume(returning: item as? String)
            }
        }
    }
}

struct ShareInput: Sendable {
    let image: UIImage?
    let text: String?
}
