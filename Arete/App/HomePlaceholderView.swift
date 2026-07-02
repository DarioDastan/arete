import SwiftUI

/// Temporary landing screen for a fully onboarded user. The real main tab shell
/// (Home / Workouts / Progress / Feed / Profile) replaces this as features land.
struct HomePlaceholderView: View {
    @Environment(AuthController.self) private var auth

    @State private var draft: SessionDraft?
    @State private var pendingCount = 0
    @State private var resumingSession = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.bgBase.ignoresSafeArea()
                VStack(spacing: 12) {
                    Kicker(text: "Signed in")
                    Text("You're in.")
                        .font(AppFont.display(40))
                        .foregroundStyle(AppColors.textHigh)
                    Text("Auth flow complete. Workouts come next.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColors.textMid)
                        .multilineTextAlignment(.center)

                    if draft != nil { resumeCard }
                    if pendingCount > 0 { pendingBanner }

                    // Temporary entry points until the tab shell exists.
                    VStack(spacing: 12) {
                        if let uid = auth.currentUserId {
                            NavigationLink {
                                WorkoutsView(userId: uid)
                            } label: { pillLabel("My workouts") }
                            .buttonStyle(PressableButtonStyle())
                        }
                        NavigationLink {
                            ExerciseLibraryView(userId: auth.currentUserId)
                        } label: { pillLabel("Browse exercise library") }
                        .buttonStyle(PressableButtonStyle())
                    }
                    .padding(.top, 20)

                    Button("Sign out") { Task { await auth.signOut() } }
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColors.textLow)
                        .padding(.top, 4)
                }
                .padding(24)
            }
            .fullScreenCover(isPresented: $resumingSession, onDismiss: refresh) {
                if let draft {
                    ActiveSessionView(draft: draft) { refresh() }
                }
            }
        }
        .tint(AppColors.textHigh)
        .task { await load() }
    }

    // MARK: - Resume + sync

    private var resumeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: "Unfinished workout")
            Text(draft?.templateName ?? "Workout")
                .font(AppFont.heading(20))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
            HStack(spacing: 12) {
                Button {
                    resumingSession = true
                } label: {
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
        .padding(.top, 16)
    }

    private var pendingBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 13, weight: .semibold))
            Text("\(pendingCount) session\(pendingCount == 1 ? "" : "s") waiting to sync")
                .font(AppFont.body(13))
        }
        .foregroundStyle(AppColors.textLow)
        .padding(.top, 10)
    }

    private func load() async {
        refresh()
        if let uid = auth.currentUserId {
            let synced = await SessionService.flushOutbox(userId: uid)
            if synced > 0 { refresh() }
        }
    }

    private func refresh() {
        guard let uid = auth.currentUserId else { draft = nil; pendingCount = 0; return }
        draft = DraftStore.load(for: uid)
        pendingCount = OutboxStore.pending(for: uid).count
    }

    private func pillLabel(_ title: String) -> some View {
        Text(title)
            .font(AppFont.heading(15))
            .foregroundStyle(AppColors.textHigh)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .overlay(Capsule().stroke(AppColors.hairline, lineWidth: 1))
    }
}
