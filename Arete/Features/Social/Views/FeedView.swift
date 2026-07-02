import SwiftUI

/// Placeholder. Real: friends (request → accept), feed (own + friends, own
/// labelled "You", posts explicit), likes, comments w/ previews, session
/// detail, friend profiles/search, moderation (block/report).
struct FeedView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: "Community")
                Text("Social")
                    .font(AppFont.display(34))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(34)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            Spacer()
            VStack(spacing: 12) {
                Image(systemName: "person.2")
                    .font(.system(size: 34, weight: .regular))
                    .foregroundStyle(AppColors.textLow)
                Text("Coming soon")
                    .font(AppFont.heading(20))
                    .foregroundStyle(AppColors.textHigh)
                Text("Friends, a shared feed, and progress\ncomparisons are on the way.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
    }
}
