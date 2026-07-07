import SwiftUI

/// Uppercase tracked "kicker" section label (Stitch: 11px/600, 0.15em, silver).
struct Kicker: View {
    let text: String
    var color: Color = AppColors.silver
    var body: some View {
        Text(text.uppercased())
            .font(AppFont.kicker)
            .tracking(1.6)
            .foregroundStyle(color)
    }
}

/// Small outlined/filled capsule with kicker-label type. Used for PR targets,
/// muscle chips, volume deltas, session badges.
struct StatBadge: View {
    let text: String
    var filled = false
    var body: some View {
        Text(text.uppercased())
            .font(AppFont.sora(10.5, .semibold))
            .tracking(1.2)
            .foregroundStyle(filled ? AppColors.onAccent : AppColors.textMid)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(filled ? AppColors.accent : Color.clear, in: Capsule())
            .overlay(Capsule().stroke(AppColors.border, lineWidth: filled ? 0 : 1))
    }
}

/// Graphite container. Level-1 elevation via tonal fill + optional hairline.
struct AreteCard<Content: View>: View {
    var padding: CGFloat = 18
    var fill: Color = AppColors.surface
    var bordered = true
    @ViewBuilder var content: Content
    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(fill, in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.hairline, lineWidth: bordered ? 1 : 0)
            )
    }
}

/// Ghost (outlined) button — 1px border, platinum text, press-scale.
struct GhostButton: View {
    let title: String
    var icon: String?
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 14, weight: .semibold)) }
                Text(title).font(AppFont.heading(14))
            }
            .foregroundStyle(AppColors.textHigh)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.border, lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// A 1px platinum-grey rule — the primary separator in the Space Black system.
struct HairlineRule: View {
    var body: some View {
        Rectangle().fill(AppColors.hairline).frame(height: 1)
    }
}

/// Editorial text range tabs (4W / 3M / 6M / All): active = platinum bold, idle
/// = silver. Used on the progress chart instead of a boxy segmented control.
struct RangeTabs: View {
    @Binding var selection: ProgressRange
    var body: some View {
        HStack(spacing: 20) {
            ForEach(ProgressRange.allCases) { range in
                Button {
                    withAnimation(AppMotion.press) { selection = range }
                } label: {
                    Text(range.rawValue.uppercased())
                        .font(AppFont.custom(12, selection == range ? .bold : .medium))
                        .tracking(1)
                        .foregroundStyle(selection == range ? AppColors.textHigh : AppColors.textLow)
                }
                .buttonStyle(.plain)
            }
        }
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
    var icon: String?
    var isLoading = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isLoading {
                    ProgressView().tint(AppColors.onAccent)
                } else {
                    HStack(spacing: 8) {
                        if let icon { Image(systemName: icon).font(.system(size: 15, weight: .semibold)) }
                        Text(title).font(AppFont.heading(16))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(AppColors.onAccent)
            .background(
                AppColors.accent.opacity(enabled ? 1 : 0.4),
                in: RoundedRectangle(cornerRadius: 10)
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
        // Claim the full proposed width: the frame we're placed in must match the
        // width the wrap points were computed against, or pixel rounding makes
        // placeSubviews wrap a chip that sizeThatFits didn't account for.
        return CGSize(width: proposal.width ?? totalWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX + 0.5, x > bounds.minX {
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
                .foregroundStyle(isSelected ? AppColors.onAccent : AppColors.textMid)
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
