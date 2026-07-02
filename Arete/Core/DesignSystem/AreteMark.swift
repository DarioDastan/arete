import SwiftUI

/// The Arete brand mark: a sharp mitred summit over a baseline (an "arête" is
/// a mountain ridge). Same geometry as the app icon, drawn as a vector so it
/// stays crisp at any size. Design box is normalized to a unit square.
struct AreteMark: View {
    var color: Color = AppColors.textHigh

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                SummitShape()
                    .stroke(color, style: StrokeStyle(lineWidth: s * 0.115, lineCap: .butt, lineJoin: .miter, miterLimit: 10))
                BaselineShape()
                    .stroke(color, style: StrokeStyle(lineWidth: s * 0.0625, lineCap: .butt))
            }
            .frame(width: s, height: s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    /// The peak: apex top-center, legs to the lower corners of the design box.
    private struct SummitShape: Shape {
        func path(in rect: CGRect) -> Path {
            // Icon geometry (1024 canvas, y-down): (330,676) -> (512,222) -> (694,676)
            var p = Path()
            p.move(to: point(330, 676, rect))
            p.addLine(to: point(512, 222, rect))
            p.addLine(to: point(694, 676, rect))
            return p
        }
    }

    private struct BaselineShape: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: point(296, 798, rect))
            p.addLine(to: point(728, 798, rect))
            return p
        }
    }
}

/// Map 1024-canvas icon coordinates into the given rect.
private func point(_ x: CGFloat, _ y: CGFloat, _ rect: CGRect) -> CGPoint {
    CGPoint(x: rect.minX + x / 1024 * rect.width,
            y: rect.minY + y / 1024 * rect.height)
}
