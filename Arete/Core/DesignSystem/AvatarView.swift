import SwiftUI

/// Circular avatar: remote image when set, otherwise an initials monogram on
/// graphite. Monochrome by design — no colored fallbacks.
struct AvatarView: View {
    let username: String
    let urlString: String?
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            Circle().fill(AppColors.surfaceHigh)
            monogram
            if let urlString, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(AppColors.hairline, lineWidth: 1))
    }

    private var monogram: some View {
        Text(String(username.prefix(1)).uppercased())
            .font(AppFont.heading(size * 0.42))
            .foregroundStyle(AppColors.textMid)
    }
}

extension Date {
    /// Compact relative timestamp for feed rows ("2h", "3d", "now").
    var feedTimeAgo: String {
        let seconds = Int(-timeIntervalSinceNow)
        if seconds < 60 { return "now" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h" }
        let days = hours / 24
        if days < 7 { return "\(days)d" }
        return "\(days / 7)w"
    }
}
