import SwiftUI

struct Controls: View {
    let session: CleaningSession
    var move: () -> Void = {}
    var snap: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme
    @Namespace private var glass
    @State private var dragging = false

    private var motion: Animation? {
        reduceMotion ? nil : .spring(duration: 0.36, bounce: 0.14)
    }

    var body: some View {
        capsule
            .overlay(alignment: .topLeading) {
                if !session.blocking && !dragging {
                    close.offset(x: -6, y: -6)
                        .opacity(session.hovering ? 1 : 0)
                        .allowsHitTesting(session.hovering)
                }
            }
            .fixedSize().padding(13)
            .animation(motion, value: session.hovering)
            .animation(motion, value: session.phase)
            .animation(motion, value: session.duration)
            .onExitCommand { if !session.blocking { session.dismiss() } }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var close: some View {
        Button(action: session.dismiss) {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .bold)).frame(width: 22, height: 22)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .modifier(CloseSurface())
        .accessibilityLabel("Hide KeyStill")
        .help("Hide KeyStill")
    }

    @ViewBuilder private var capsule: some View {
        let shape = RoundedRectangle(cornerRadius: 27, style: .continuous)
        if opaque {
            content.background(Color(nsColor: .windowBackgroundColor), in: shape)
                .overlay(shape.stroke(.secondary, lineWidth: 1))
        } else if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: 0) {
                content.glassEffect(.regular.tint(scheme == .dark ? .black.opacity(0.52) : nil), in: shape)
                    .glassEffectID("controls", in: glass)
            }
        } else {
            content.background(.regularMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.32), lineWidth: 0.75))
        }
    }

    private var content: some View {
        HStack(spacing: 15) {
            Keycap(session: session)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 3, coordinateSpace: .global)
                    .onChanged { _ in dragging = true; move() }
                    .onEnded { _ in dragging = false; snap() })
                .help("Drag to the top left, center, or right.")
            switch session.phase {
            case .ready, .blocking:
                VStack(alignment: .leading, spacing: 6) {
                    Text(session.blocking ? "Keyboard paused" : "Clean keyboard")
                        .font(.system(size: 15, weight: .semibold))
                    if session.blocking { countdown } else { duration }
                }
                .frame(width: 133, alignment: .leading)
                if session.blocking {
                    action("Stop", run: session.finish)
                        .accessibilityLabel("Stop cleaning")
                        .help("Restore keyboard now")
                } else {
                    action("Start", run: session.start)
                        .accessibilityLabel("Start cleaning for \(session.duration.spoken)")
                        .help("Your mouse stays active. Avoid the power and Touch ID keys.")
                }
            case .restored:
                Text("Keyboard restored")
                    .font(.system(size: 15, weight: .semibold))
                    .padding(.trailing, 8)
            case .permission:
                detail(title: "Allow keyboard blocking",
                       message: "Turn on KeyStill in Accessibility settings. Your mouse and trackpad stay active.",
                       action: "Open Settings", run: session.openSettings)
            case .issue(let message):
                detail(title: "Keyboard active", message: message, action: "Got it", run: session.back)
            }
        }
        .fixedSize()
        .padding(.vertical, 12).padding(.leading, 16).padding(.trailing, 17)
    }

    private var duration: some View {
        HStack(spacing: 1) {
            ForEach(CleaningTime.allCases, id: \.self) { time in
                let selected = session.duration == time
                Button {
                    session.choose(time)
                } label: {
                    Text(time.label)
                        .font(.system(size: 12, weight: selected ? .bold : .medium))
                        .foregroundStyle(selected || contrast == .increased ? .primary : .secondary)
                        .frame(width: 40, height: 23)
                        .contentShape(Capsule())
                        .background {
                            if selected {
                                Capsule()
                                    .fill(scheme == .dark ? .white.opacity(0.23) : .white.opacity(0.94))
                                    .shadow(color: .black.opacity(0.12), radius: 1, y: 0.5)
                                    .matchedGeometryEffect(id: "duration", in: glass)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(time.spoken)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .help("Block keys for \(time.spoken)")
            }
        }
        .padding(2)
        .background(.primary.opacity(0.09), in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Cleaning duration")
    }

    private var countdown: some View {
        HStack(spacing: 9) {
            Text(session.countdown)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: session.secondsLeft)
                .accessibilityLabel("\(session.secondsLeft) seconds left")
            GeometryReader { proxy in
                let fraction = CGFloat(session.secondsLeft) / CGFloat(session.duration.rawValue)
                Capsule().fill(.primary.opacity(0.12))
                    .overlay(alignment: .leading) {
                        Capsule().fill(.blue.gradient)
                            .frame(width: proxy.size.width * fraction)
                            .animation(reduceMotion ? nil : .linear(duration: 0.8), value: fraction)
                    }
            }.frame(width: 78, height: 5).accessibilityHidden(true)
        }.frame(height: 27)
    }

    @ViewBuilder private func action(_ title: String, run: @escaping () -> Void) -> some View {
        let button = Button(action: run) {
            Text(title).font(.system(size: 14, weight: .semibold)).frame(minWidth: 43, minHeight: 24)
        }.controlSize(.large)
        if #available(macOS 26.0, *) {
            let tint = session.blocking ? Color.indigo : Color(red: 0.01, green: 0.36, blue: 0.94)
            // Retain contrast when a different app owns the key window.
            button.buttonStyle(.glassProminent)
                .tint(tint)
                .environment(\.controlActiveState, .key)
                .background(tint.gradient, in: Capsule())
        } else {
            button.buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
        }
    }

    private func detail(title: String, message: String, action label: String, run: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 15, weight: .semibold))
            Text(message).foregroundStyle(.secondary).font(.system(size: 13))
                .fixedSize(horizontal: false, vertical: true)
            if session.phase == .permission {
                Text("Avoid the power and Touch ID keys.")
                    .font(.system(size: 12, weight: .medium))
            }
            HStack(spacing: 15) {
                action(label, run: run)
                if session.phase == .permission {
                    Button("Back", action: session.back).buttonStyle(.plain)
                }
            }.padding(.top, 4)
        }
        .frame(width: 220, alignment: .leading)
        .padding(.vertical, 6)
    }
}

private struct CloseSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: Circle())
        } else {
            content.background(.regularMaterial, in: Circle())
        }
    }
}
