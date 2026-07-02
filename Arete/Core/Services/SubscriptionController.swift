import Foundation
import Observation
import RevenueCat

/// App-level subscription state. `hasAccess` gates MainShell behind the
/// paywall; it is always true while billing is disabled (no SDK key).
@MainActor
@Observable
final class SubscriptionController {
    private(set) var hasAccess = !SubscriptionConfig.isEnabled
    private(set) var isResolved = !SubscriptionConfig.isEnabled
    private(set) var offering: Offering?
    var lastError: String?

    private var configured = false

    /// Configure the SDK and bind purchases to the Supabase user id.
    func bind(userId: UUID) async {
        guard SubscriptionConfig.isEnabled else { return }
        if !configured {
            Purchases.configure(withAPIKey: SubscriptionConfig.revenueCatAPIKey,
                                appUserID: userId.uuidString)
            configured = true
        } else {
            _ = try? await Purchases.shared.logIn(userId.uuidString)
        }
        await refresh()
    }

    func refresh() async {
        guard SubscriptionConfig.isEnabled, configured else { return }
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(info)
        } catch {
            lastError = "Couldn't reach the store."
        }
        isResolved = true
        offering = try? await Purchases.shared.offerings().current
    }

    func purchase(_ package: Package) async -> Bool {
        do {
            let result = try await Purchases.shared.purchase(package: package)
            apply(result.customerInfo)
            return hasAccess
        } catch {
            let cancelled = (error as? RevenueCat.ErrorCode) == .purchaseCancelledError
            if !cancelled { lastError = "Purchase didn't go through. Try again." }
            return false
        }
    }

    func restore() async -> Bool {
        do {
            let info = try await Purchases.shared.restorePurchases()
            apply(info)
            if !hasAccess { lastError = "No active subscription found." }
            return hasAccess
        } catch {
            lastError = "Couldn't restore purchases."
            return false
        }
    }

    func reset() {
        guard SubscriptionConfig.isEnabled, configured else { return }
        Task { _ = try? await Purchases.shared.logOut() }
        hasAccess = false
        isResolved = false
    }

    private func apply(_ info: CustomerInfo) {
        hasAccess = info.entitlements.active[SubscriptionConfig.entitlementId] != nil
    }
}
