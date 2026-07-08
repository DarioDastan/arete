import PhotosUI
import SwiftUI

/// Shown after finishing: total volume, the exercises that improved vs last
/// time, and an optional share step (photo + post to feed). Private by default.
struct PostSessionSummaryView: View {
    @Environment(AuthController.self) private var auth

    let summary: SessionSummary
    let onDone: () -> Void

    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var isPosting = false
    @State private var posted = false
    @State private var postError: String?

    private var unit: WeightUnit { UnitStore.shared.unit }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Kicker(text: "Session complete", color: AppColors.accentSoft)
                    Text(summary.templateName)
                        .font(AppFont.editorial(34))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(34)
                }
                .appear(0)

                if summary.wasSavedOffline { offlineBanner.appear(1) }

                volumeBlock.appear(1)

                improvementsBlock.appear(2)

                if summary.sessionId != nil { shareBlock.appear(3) }

                Spacer(minLength: 0)
            }
            .padding(24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader(summary.templateName)
        .navigationBarBackButtonHidden(true)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: posted ? "Done" : "Keep private", action: onDone)
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
        }
        .onChange(of: photoItem) {
            Task {
                guard let item = photoItem,
                      let raw = try? await item.loadTransferable(type: Data.self) else { return }
                // Feed photos render at ~230pt; 1200px covers 3x displays.
                photoData = ImageCompressor.jpegData(from: raw, maxDimension: 1200, quality: 0.75, maxBytes: 600_000)
            }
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
                .font(AppFont.sora(46, .heavy))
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
                                .font(AppFont.stat(15))
                                .foregroundStyle(AppColors.accentSoft)
                                .monospacedDigit()
                        }
                        .padding(.vertical, 13)
                    }
                }
            }
        }
    }

    // MARK: - Share

    @ViewBuilder
    private var shareBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            Kicker(text: "Share")
            if posted {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppColors.textHigh)
                    Text("Posted to your feed.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColors.textMid)
                }
                .padding(.vertical, 4)
            } else {
                photoRow

                PrimaryButton(title: "Post to feed",
                              icon: "arrow.up.circle",
                              isLoading: isPosting) {
                    Task { await post() }
                }

                if let postError {
                    Text(postError)
                        .font(AppFont.caption(12))
                        .foregroundStyle(AppColors.textLow)
                }

                Text("Only friends see your posts. Progress is saved either way.")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
        }
    }

    @ViewBuilder
    private var photoRow: some View {
        if let photoData, let image = UIImage(data: photoData) {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
                Button {
                    self.photoData = nil
                    photoItem = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppColors.textHigh)
                        .frame(width: 30, height: 30)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .padding(8)
            }
        } else {
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 10) {
                    Image(systemName: "camera")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Add a photo")
                        .font(AppFont.heading(14))
                    Spacer(minLength: 0)
                    Text("Optional")
                        .font(AppFont.caption(12))
                        .foregroundStyle(AppColors.textLow)
                }
                .foregroundStyle(AppColors.textMid)
                .padding(16)
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.hairline, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                )
            }
            .buttonStyle(PressableButtonStyle())
        }
    }

    private func post() async {
        guard let sessionId = summary.sessionId, let userId = auth.currentUserId else { return }
        isPosting = true
        defer { isPosting = false }
        do {
            if let photoData {
                try await SocialService.uploadSessionPhoto(photoData, sessionId: sessionId, userId: userId)
            }
            try await SocialService.shareSession(id: sessionId)
            postError = nil
            posted = true
        } catch {
            #if DEBUG
            print("Post to feed failed:", error)
            #endif
            postError = "Couldn't post right now. Check your connection and try again."
        }
    }
}
