import Foundation

/// RevenueCat configuration. While the key is EMPTY, billing is disabled and
/// the paywall is bypassed — the app stays fully usable during development.
/// Paste the real `appl_` public SDK key once App Store Connect + RevenueCat
/// are wired up.
enum SubscriptionConfig {
    static let revenueCatAPIKey = "appl_OehWEKItIUROXgtBLgFrxDifFCY"
    static let entitlementId = "pro"

    static var isEnabled: Bool { !revenueCatAPIKey.isEmpty }
}
