import SwiftUI

/// Home dashboard: resume an unfinished workout, see pending-sync status, and
/// jump into training. Draft + outbox flushing live here since it's the landing
/// screen on launch.
struct HomeTabView: View {
    let userId: UUID
    @Binding var selectedTab: Int

    @State private var draft: SessionDraft?
    @State private var pendingCount = 0
    @State private var resumingSession = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Kicker(text: "Arete")
                    Text("Ready to\ntrain?")
                        .font(AppFont.display(44))
                        .foregroundStyle(AppColors.textHigh)
                        .lineSpacing(-4)
                }
                .padding(.top, 8)

                if draft != nil { resumeCard }
                if pendingCount > 0 { pendingBanner }

                PrimaryButton(title: "Start a workout") { selectedTab = 1 }

                NavigationLink {
                    ExerciseLibraryView(userId: userId)
                } label: { pill("Browse exercise library") }
                .buttonStyle(PressableButtonStyle())

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
        .fullScreenCover(isPresented: $resumingSession, onDismiss: refresh) {
            if let draft {
                ActiveSessionView(draft: draft) { refresh() }
            }
        }
        .task { await load() }
    }

    // MARK: - Resume + sync

    private var resumeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "Unfinished workout")
            Text(draft?.templateName ?? "Workout")
                .font(AppFont.heading(20))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
            HStack(spacing: 12) {
                Button { resumingSession = true } label: {
                    Text("Resume")
                        .font(AppFont.heading(15))
                        .foregroundStyle(AppColors.bgBase)
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(AppColors.textHigh, in: Capsule())
                }
                .buttonStyle(PressableButtonStyle())

                Button {
                    DraftStore.clear()
                    draft = nil
                } label: {
                    Text("Discard")
                        .font(AppFont.heading(15))
                        .foregroundStyle(AppColors.textMid)
                        .padding(.horizontal, 20).padding(.vertical, 11)
                        .overlay(Capsule().stroke(AppColors.hairline, lineWidth: 1))
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.hairline, lineWidth: 1))
    }

    private var pendingBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 13, weight: .semibold))
            Text("\(pendingCount) session\(pendingCount == 1 ? "" : "s") waiting to sync")
                .font(AppFont.body(13))
        }
        .foregroundStyle(AppColors.textLow)
    }

    private func load() async {
        refresh()
        let synced = await SessionService.flushOutbox(userId: userId)
        if synced > 0 { refresh() }
    }

    private func refresh() {
        draft = DraftStore.load(for: userId)
        pendingCount = OutboxStore.pending(for: userId).count
    }

    private func pill(_ title: String) -> some View {
        Text(title)
            .font(AppFont.heading(15))
            .foregroundStyle(AppColors.textHigh)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }
}
