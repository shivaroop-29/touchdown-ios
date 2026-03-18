import SwiftUI

// Animated aurora canvas — mirrors the web canvas aurora effect
struct AuroraBackground: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1/30)) { timeline in
            Canvas { ctx, size in
                // Dark base
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.night))

                let t = phase

                // Aurora blobs — soft radial gradients drifting across the canvas
                drawBlob(ctx: ctx, size: size,
                         cx: 0.2 + 0.1 * sin(t * 0.4),
                         cy: 0.3 + 0.1 * cos(t * 0.3),
                         r: 0.4,
                         color: Color(hex: "00f5a0").opacity(0.10))

                drawBlob(ctx: ctx, size: size,
                         cx: 0.7 + 0.08 * cos(t * 0.5),
                         cy: 0.4 + 0.12 * sin(t * 0.35),
                         r: 0.45,
                         color: Color(hex: "00c8e0").opacity(0.08))

                drawBlob(ctx: ctx, size: size,
                         cx: 0.5 + 0.12 * sin(t * 0.25),
                         cy: 0.15 + 0.08 * cos(t * 0.4),
                         r: 0.3,
                         color: Color(hex: "0070f3").opacity(0.06))

                drawBlob(ctx: ctx, size: size,
                         cx: 0.85 + 0.06 * sin(t * 0.6),
                         cy: 0.7  + 0.08 * cos(t * 0.45),
                         r: 0.35,
                         color: Color(hex: "00f5a0").opacity(0.05))
            }
            .onChange(of: timeline.date) { _, _ in
                phase += 0.016
            }
        }
        .ignoresSafeArea()
    }

    private func drawBlob(ctx: GraphicsContext, size: CGSize,
                          cx: CGFloat, cy: CGFloat, r: CGFloat, color: Color) {
        let centerX = size.width  * cx
        let centerY = size.height * cy
        let radius  = min(size.width, size.height) * r

        let rect = CGRect(x: centerX - radius, y: centerY - radius,
                          width: radius * 2, height: radius * 2)

        ctx.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [color, color.opacity(0)]),
                center: CGPoint(x: centerX, y: centerY),
                startRadius: 0,
                endRadius: radius
            )
        )
    }
}

// ── Shimmer loading effect ─────────────────────────────────────────────────────
struct ShimmerView: View {
    @State private var phase: CGFloat = -1

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.cardBg,
                            Color(white: 1, opacity: 0.10),
                            Theme.cardBg,
                        ],
                        startPoint: .init(x: phase, y: 0),
                        endPoint:   .init(x: phase + 0.5, y: 0)
                    )
                )
                .onAppear {
                    withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                        phase = 1.5
                    }
                }
        }
    }
}
