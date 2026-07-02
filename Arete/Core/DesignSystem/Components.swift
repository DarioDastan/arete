import SwiftUI

/// Uppercase tracked "kicker" section label.
struct Kicker: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(AppFont.kicker)
            .tracking(1.5)
            .foregroundStyle(AppColors.textLow)
    }
}

/// Standard text/secure field in the Space Black style.
struct AreteField: View {
    let placeholder: String
    @Binding var text: String
    var secure = false
    var keyboard: UIKeyboardType = .default
    var content: UITextContentType?

    var body: some View {
        Group {
            if secure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .textContentType(content)
        .font(AppFont.body(16))
        .foregroundStyle(AppColors.textHigh)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.hairline, lineWidth: 1)
        )
    }
}

/// Solid platinum primary button with iOS-like press feedback.
struct PrimaryButton: View {
    let title: String
    var isLoading = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isLoading {
                    ProgressView().tint(AppColors.bgBase)
                } else {
                    Text(title).font(AppFont.heading(16))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(AppColors.bgBase)
            .background(
                AppColors.accent.opacity(enabled ? 1 : 0.4),
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!enabled || isLoading)
    }
}

/// Wrapping flow layout (for chip grids that wrap onto multiple lines).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidth: CGFloat = 0, rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0, totalWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth, rowWidth > 0 {
                totalHeight += rowHeight + spacing
                totalWidth = max(totalWidth, rowWidth - spacing)
                rowWidth = 0; rowHeight = 0
            }
            rowWidth += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalHeight += rowHeight
        totalWidth = max(totalWidth, rowWidth - spacing)
        return CGSize(width: min(totalWidth, maxWidth), height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Pill filter chip. Selected = platinum fill / ink text; idle = surface + hairline.
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.body(14))
                .foregroundStyle(isSelected ? AppColors.bgBase : AppColors.textMid)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(
                    isSelected ? AppColors.accent : AppColors.surface,
                    in: Capsule()
                )
                .overlay(
                    Capsule().stroke(AppColors.hairline, lineWidth: isSelected ? 0 : 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }
}

struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? AppMotion.pressScale : 1)
            .animation(AppMotion.press, value: configuration.isPressed)
    }
}
