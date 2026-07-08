import SwiftUI
import SafariServices

/// Canonical web location of the privacy policy — the single source of truth,
/// kept in sync on arete-4-gym.com rather than duplicated in-app.
let privacyPolicyURL = URL(string: "https://arete-4-gym.com/privacy")!

/// An in-app Safari sheet so the user stays inside Arete while viewing web content.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(AppColors.accentVivid)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
