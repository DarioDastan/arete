import RevenueCat
import SwiftUI

/// Hard paywall: 7-day free trial, then subscribe. Progress always saves
/// privately regardless. Account deletion + privacy stay reachable from here
/// (store requirement).
struct PaywallView: View {
    @Environment(AuthController.self) private var auth
    @Environment(SubscriptionController.self) private var subs

    @State private var selected: PlanSlot = .annual
    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var showDeleteAccount = false
    @State private var showPrivacy = false

    enum PlanSlot { case annual, monthly }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 10) {
                        Kicker(text: "Arete Pro", color: AppColors.accentSoft)
                        Text("Train with\nintent.")
                            .font(AppFont.editorial(40))
                            .foregroundStyle(AppColors.textHigh)
                            .displayTracking(40)
                            .lineSpacing(2)
                    }
                    .padding(.top, 20)
                    .appear(0)

                    benefits.appear(1)

                    plans.appear(2)

                    if let error = subs.lastError {
                        Text(error)
                            .font(AppFont.caption(13))
                            .foregroundStyle(AppColors.textMid)
                    }

                    disclosure.appear(3)

                    accountLinks.appear(4)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .background(AppColors.bgBase.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    PrimaryButton(title: ctaTitle, isLoading: isPurchasing, enabled: selectedPackage != nil) {
                        Task { await purchase() }
                    }
                    Button {
                        Task {
                            isRestoring = true
                            _ = await subs.restore()
                            isRestoring = false
                        }
                    } label: {
                        Text(isRestoring ? "Restoring…" : "Restore purchases")
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColors.textLow)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 6)
                .background(.ultraThinMaterial)
            }
            .task { await subs.refresh() }
        }
        .tint(AppColors.textHigh)
    }

    // MARK: - Packages

    private var annualPackage: Package? { subs.offering?.annual }
    private var monthlyPackage: Package? { subs.offering?.monthly }

    private var selectedPackage: Package? {
        selected == .annual ? annualPackage : monthlyPackage
    }

    private var ctaTitle: String {
        selectedPackage?.storeProduct.introductoryDiscount != nil
            ? "Start 7-day free trial"
            : "Subscribe"
    }

    /// "SAVE 33%" — annual vs 12 months of monthly, from live store prices.
    private var savePercent: Int? {
        guard let annual = annualPackage?.storeProduct.price,
              let monthly = monthlyPackage?.storeProduct.price,
              monthly > 0 else { return nil }
        let yearAtMonthly = monthly * 12
        let saving = (yearAtMonthly - annual) / yearAtMonthly
        let percent = Int((saving as NSDecimalNumber).doubleValue * 100)
        return percent > 0 ? percent : nil
    }

    // MARK: - Sections

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 14) {
            benefit("chart.line.uptrend.xyaxis", "Progressive overload tracking on every exercise")
            benefit("list.bullet.rectangle", "Unlimited workouts and session history")
            benefit("person.2", "Train with friends — feed, likes, comments")
            benefit("bell", "Workout reminders that keep the streak alive")
        }
    }

    private func benefit(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppColors.textHigh)
                .frame(width: 24)
            Text(text)
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textMid)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var plans: some View {
        if subs.offering == nil {
            VStack(spacing: 12) {
                SkeletonLine(width: 340, height: 74)
                SkeletonLine(width: 340, height: 74)
            }
        } else {
            VStack(spacing: 12) {
                if let annual = annualPackage {
                    planCard(.annual, package: annual, badge: savePercent.map { "Save \($0)%" },
                             cadence: "per year")
                }
                if let monthly = monthlyPackage {
                    planCard(.monthly, package: monthly, badge: nil, cadence: "per month")
                }
            }
        }
    }

    private func planCard(_ slot: PlanSlot, package: Package, badge: String?, cadence: String) -> some View {
        let isSelected = selected == slot
        return Button {
            withAnimation(AppMotion.press) { selected = slot }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "circle.inset.filled" : "circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(isSelected ? AppColors.textHigh : AppColors.textLow)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(slot == .annual ? "Annual" : "Monthly")
                            .font(AppFont.heading(16))
                            .foregroundStyle(AppColors.textHigh)
                        if let badge { StatBadge(text: badge, filled: true) }
                    }
                    Text("\(package.storeProduct.localizedPriceString) \(cadence)")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColors.textLow)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? AppColors.accent : AppColors.hairline,
                            lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var disclosure: some View {
        Text("7-day free trial, then \(priceLine). Auto-renews until cancelled. Cancel anytime in Settings › Apple ID › Subscriptions.")
            .font(AppFont.caption(12))
            .foregroundStyle(AppColors.textLow)
            .lineSpacing(3)
    }

    private var priceLine: String {
        guard let package = selectedPackage else { return "the shown price" }
        let cadence = selected == .annual ? "per year" : "per month"
        return "\(package.storeProduct.localizedPriceString) \(cadence)"
    }

    private var accountLinks: some View {
        HStack(spacing: 18) {
            Button("Sign out") { Task { await auth.signOut() } }
            Button("Delete account") { showDeleteAccount = true }
            Button("Privacy") { showPrivacy = true }
        }
        .font(AppFont.caption(12))
        .foregroundStyle(AppColors.textLow)
        .buttonStyle(.plain)
        .sheet(isPresented: $showDeleteAccount) {
            DeleteAccountSheet()
                .environment(auth)
        }
        .sheet(isPresented: $showPrivacy) {
            SafariView(url: privacyPolicyURL).ignoresSafeArea()
        }
    }

    private func purchase() async {
        guard let package = selectedPackage else { return }
        isPurchasing = true
        _ = await subs.purchase(package)
        isPurchasing = false
    }
}
