import SwiftUI

/// Shown after finishing: total volume + the exercises that improved vs last time.
struct PostSessionSummaryView: View {
    let summary: SessionSummary
    let onDone: () -> Void

    private var unit: WeightUnit { UnitStore.shared.unit }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Kicker(text: "Session complete")
                    Text(summary.templateName)
                        .font(AppFont.display(34))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(34)
                }
                .appear(0)

                if summary.wasSavedOffline { offlineBanner.appear(1) }

                volumeBlock.appear(1)

                improvementsBlock.appear(2)

                Spacer(minLength: 0)
            }
            .padding(24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Done", action: onDone)
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
        }
    }

    private var offlineBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppColors.textMid)
            Text("Saved offline. This session will sync when you're back online.")
                .font(AppFont.body(13))
                .foregroundStyle(AppColors.textMid)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }

    private var volumeBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Kicker(text: "Total volume")
            Text(WeightUnits.formatVolume(summary.totalVolumeKg, unit: unit))
                .font(AppFont.display(48))
                .foregroundStyle(AppColors.textHigh)
                .monospacedDigit()
            Text("\(summary.exerciseCount) exercises · \(summary.setCount) sets")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
        }
    }

    @ViewBuilder
    private var improvementsBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            Kicker(text: "Progress")
            if summary.improvements.isEmpty {
                Text("No new records this time — showing up is the win. Keep at it.")
                    .font(AppFont.body(15))
                    .foregroundStyle(AppColors.textMid)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(summary.improvements.enumerated()), id: \.offset) { i, item in
                        if i > 0 {
                            Rectangle().fill(AppColors.hairline).frame(height: 1)
                        }
                        HStack {
                            Text(item.name)
                                .font(AppFont.heading(16))
                                .foregroundStyle(AppColors.textHigh)
                                .lineLimit(1)
                            Spacer(minLength: 12)
                            Text(item.detail)
                                .font(AppFont.heading(15))
                                .foregroundStyle(AppColors.textHigh)
                                .monospacedDigit()
                        }
                        .padding(.vertical, 13)
                    }
                }
            }
        }
    }
}
