import SwiftUI

/// Temporary scaffold view used by not-yet-built feature screens.
struct FeaturePlaceholder: View {
    let title: String

    var body: some View {
        ZStack {
            AppColors.bgBase.ignoresSafeArea()
            VStack(spacing: 6) {
                Text(title.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(AppColors.textLow)
                Text("Coming soon")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(AppColors.textHigh)
            }
        }
    }
}
