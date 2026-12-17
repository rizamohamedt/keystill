import SwiftUI

/// A movable key with a stationary base and a spring-loaded glass face.
/// The filter supplies the same pulse for every key, never the key's identity.
struct Keycap: View {
    let session: CleaningSession
    @Environment(\.accessibilityReduceMotion) private var still
    private let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)

    var body: some View {
        ZStack {
            shape.fill(LinearGradient(
                colors: [Color(red: 0.14, green: 0.44, blue: 0.98),
                         Color(red: 0.1, green: 0.18, blue: 0.72), .blue],
                startPoint: .leading, endPoint: .trailing))
                .frame(width: 48, height: 48).offset(y: 3)
                .shadow(color: .indigo.opacity(0.33), radius: 3, y: 3)
            face.keyframeAnimator(initialValue: 0.0, trigger: session.lastPress) { [still] view, depth in
                view.offset(y: -2 + (still ? 0 : depth * 4.5))
            } keyframes: { _ in
                CubicKeyframe(1, duration: 0.055)
                SpringKeyframe(0, duration: 0.24, spring: .snappy)
            }
        }
        .frame(width: 52, height: 54)
        .rotationEffect(.degrees(still || session.blocking ? 0 : session.hovering ? -3 : -7))
        .accessibilityHidden(true)
    }

    private var face: some View {
        ZStack {
            shape.fill(LinearGradient(
                colors: [Color(red: 0.35, green: 0.83, blue: 1), .blue,
                         Color(red: 0.18, green: 0.23, blue: 0.97)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.fill(RadialGradient(colors: [.white.opacity(0.54), .clear],
                                      center: session.hovering ? .topTrailing : .topLeading,
                                      startRadius: 0, endRadius: 31))
            shape.strokeBorder(LinearGradient(
                colors: [.white.opacity(0.86), .white.opacity(0.25), .cyan.opacity(0.9)],
                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            symbol
                .foregroundStyle(LinearGradient(colors: [.white, Color(red: 0.81, green: 0.94, blue: 1)],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: .indigo.opacity(0.5), radius: 1, y: 1)
        }
        .frame(width: 48, height: 47)
    }

    @ViewBuilder private var symbol: some View {
        switch session.phase {
        case .ready:
            Text("K").font(.system(size: 29, weight: .black, design: .rounded))
        case .blocking:
            Image(systemName: "lock.fill").font(.system(size: 22, weight: .semibold))
        case .restored:
            Image(systemName: "checkmark").font(.system(size: 23, weight: .bold))
        case .permission:
            Image(systemName: "accessibility").font(.system(size: 24, weight: .semibold))
        case .issue:
            Image(systemName: "exclamationmark").font(.system(size: 23, weight: .heavy))
        }
    }
}
