import SwiftUI

#if canImport(SafariServices) && canImport(UIKit)
import SafariServices
import UIKit

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        configuration.barCollapsingEnabled = true

        let controller = SFSafariViewController(url: url, configuration: configuration)
        controller.preferredBarTintColor = UIColor.black
        controller.preferredControlTintColor = UIColor.white
        controller.dismissButtonStyle = .done
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
#else
struct SafariView: View {
    let url: URL

    var body: some View {
        VStack(spacing: 12) {
            Text("In-App Browser")
                .font(.headline)
                .foregroundStyle(ClutchTheme.primaryText)
            Text(url.absoluteString)
                .font(.caption)
                .foregroundStyle(ClutchTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ClutchTheme.background)
    }
}
#endif
