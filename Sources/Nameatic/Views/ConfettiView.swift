import SwiftUI

/// A one-shot confetti burst that rains colorful paper down over whatever it
/// overlays. It fires once when it appears, then sits idle and draws nothing —
/// so mount it (or re-mount it) whenever you want a fresh burst.
struct ConfettiView: View {
    @State private var particles: [Particle] = []
    @State private var startTime: Date?

    /// How long a burst lives before the view goes idle again.
    private static let lifetime: TimeInterval = 3.0
    /// Downward acceleration, in points per second squared. Gentle enough
    /// that the paper drifts across the window over a couple of seconds
    /// rather than dropping straight out the bottom.
    private static let gravity: Double = 280

    var body: some View {
        Group {
            if startTime != nil {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        draw(in: context, size: size, now: timeline.date)
                    }
                }
            } else {
                // Idle: no TimelineView means no per-frame redraws.
                Color.clear
            }
        }
        .allowsHitTesting(false)
        .onAppear { fire() }
    }

    private func fire() {
        particles = (0..<150).map { _ in Particle.random() }
        let launchedAt = Date.now
        startTime = launchedAt
        // Go idle once the burst has run its course — unless a newer burst
        // started in the meantime and took over `startTime`.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.lifetime) {
            if startTime == launchedAt {
                startTime = nil
                particles = []
            }
        }
    }

    private func draw(in context: GraphicsContext, size: CGSize, now: Date) {
        guard let startTime else { return }
        let t = now.timeIntervalSince(startTime)
        let progress = min(1, t / Self.lifetime)

        for p in particles {
            let x = p.startX * size.width
                + p.vx * t
                + sin(t * p.swayFreq + p.phase) * p.swayAmp
            let y = -24 + p.vy * t + 0.5 * Self.gravity * t * t
            if y > size.height + 40 { continue }

            // Hold full opacity, then fade out over the final quarter.
            let fade = progress < 0.75 ? 1.0 : max(0, 1 - (progress - 0.75) / 0.25)

            var layer = context
            layer.opacity = fade
            layer.translateBy(x: x, y: y)
            layer.rotate(by: .radians(p.spin * t + p.phase))
            // A little horizontal squash that flips with the spin fakes the
            // paper turning edge-on as it tumbles.
            let flutter = abs(cos(t * p.spin * 1.3 + p.phase))
            layer.scaleBy(x: 0.35 + 0.65 * flutter, y: 1)

            let rect = CGRect(x: -p.w / 2, y: -p.h / 2, width: p.w, height: p.h)
            layer.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(p.color))
        }
    }
}

private struct Particle {
    var startX: Double      // 0...1 fraction of the width
    var vx: Double          // horizontal drift, points/sec
    var vy: Double          // initial downward speed, points/sec
    var w: Double
    var h: Double
    var spin: Double        // radians/sec
    var phase: Double
    var swayAmp: Double     // side-to-side sway, points
    var swayFreq: Double
    var color: Color

    static func random() -> Particle {
        Particle(
            startX: .random(in: 0...1),
            vx: .random(in: -130...130),
            vy: .random(in: 20...120),
            w: .random(in: 6...11),
            h: .random(in: 9...16),
            spin: .random(in: -6...6),
            phase: .random(in: 0...(2 * .pi)),
            swayAmp: .random(in: 8...28),
            swayFreq: .random(in: 1.5...3.5),
            color: palette.randomElement()!
        )
    }

    static let palette: [Color] = [
        Color(red: 0.98, green: 0.36, blue: 0.40),
        Color(red: 0.99, green: 0.74, blue: 0.22),
        Color(red: 0.36, green: 0.80, blue: 0.47),
        Color(red: 0.26, green: 0.62, blue: 0.99),
        Color(red: 0.67, green: 0.44, blue: 0.96),
        Color(red: 0.99, green: 0.52, blue: 0.80),
    ]
}
