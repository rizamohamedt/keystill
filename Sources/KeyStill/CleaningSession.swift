import AppKit
import Observation

@MainActor
protocol InputFilter: AnyObject {
    var authorized: Bool { get }
    func start(
        duration: TimeInterval,
        onPress: @escaping @MainActor () -> Void,
        onInterruption: @escaping @MainActor () -> Void
    ) throws
    func stop()
}

extension KeyboardFilter: InputFilter {
    var authorized: Bool { Self.hasAccess }
}

enum CleaningTime: Int, CaseIterable {
    case short = 30, minute = 60, full = 120

    var label: String {
        switch self {
        case .short: "30s"
        case .minute: "1m"
        case .full: "2m"
        }
    }

    var spoken: String {
        switch self {
        case .short: "30 seconds"
        case .minute: "1 minute"
        case .full: "2 minutes"
        }
    }
}

@MainActor @Observable
final class CleaningSession {
    enum Phase: Equatable {
        case ready, permission, blocking, restored
        case issue(String)
    }

    private(set) var phase = Phase.ready
    private(set) var duration: CleaningTime
    private(set) var secondsLeft = 0
    private(set) var lastPress: ContinuousClock.Instant?
    var visible = false
    var hovering = false
    var onChange: () -> Void = {}
    var onDismiss: () -> Void = {}
    var announce: (String) -> Void = { _ in }

    @ObservationIgnored private let filter: InputFilter
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var deadline: ContinuousClock.Instant?
    @ObservationIgnored private var askedForAccess = false

    init(filter: InputFilter = KeyboardFilter(), defaults: UserDefaults? = .standard) {
        self.filter = filter
        self.defaults = defaults
        duration = CleaningTime(rawValue: defaults?.integer(forKey: "seconds") ?? 0) ?? .full
    }

    var blocking: Bool { phase == .blocking }

    var countdown: String {
        String(format: "%d:%02d", secondsLeft / 60, secondsLeft % 60)
    }

    func choose(_ value: CleaningTime) {
        guard !blocking else { return }
        duration = value
        defaults?.set(value.rawValue, forKey: "seconds")
    }

    func start() {
        guard phase == .ready else { return }
        guard filter.authorized else {
            transition(to: .permission)
            watchPermission()
            return
        }
        let seconds = duration.rawValue
        let end = ContinuousClock.now.advanced(by: .seconds(seconds))
        do {
            try filter.start(duration: TimeInterval(seconds), onPress: { [weak self] in
                guard let self, self.blocking else { return }
                self.lastPress = .now
            }, onInterruption: { [weak self] in self?.interrupt() })
        } catch {
            filter.stop()
            transition(to: .issue(error.localizedDescription))
            return
        }
        deadline = end
        secondsLeft = seconds
        transition(to: .blocking)
        announce("Keyboard blocked for \(duration.spoken). Use the pointer to stop early.")
        // Each repaint and the final unlock use the original monotonic deadline.
        timer = Task { [weak self] in
            for remaining in (0..<seconds).reversed() {
                let tick = end.advanced(by: .seconds(-remaining))
                do { try await Task.sleep(until: tick, clock: .continuous) }
                catch { return }
                guard let self, !Task.isCancelled, self.blocking else { return }
                self.tick(at: .now)
            }
        }
    }

    func tick(at now: ContinuousClock.Instant) {
        guard blocking, let deadline else { return }
        guard now < deadline else { finish(); return }
        let parts = now.duration(to: deadline).components
        let remaining = Int(parts.seconds) + (parts.attoseconds > 0 ? 1 : 0)
        guard secondsLeft != remaining else { return }
        secondsLeft = remaining
        onChange()
        if remaining == 5 { announce("Five seconds left.") }
    }

    func finish() {
        guard blocking else { return }
        releaseKeyboard()
        transition(to: .restored)
        announce("Keyboard restored.")
        timer = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            self.dismiss()
        }
    }

    func interrupt() {
        guard blocking else { return }
        releaseKeyboard()
        transition(to: .issue("macOS interrupted cleaning. Your keyboard is active again."))
        announce("Cleaning interrupted. Keyboard restored.")
    }

    func dismiss() {
        guard !blocking else { return }
        onDismiss()
        transition(to: .ready)
    }

    func back() {
        guard !blocking else { return }
        transition(to: .ready)
    }

    func shutdown() {
        releaseKeyboard()
        transition(to: .ready)
    }

    func openSettings() {
        if !askedForAccess {
            askedForAccess = true
            KeyboardFilter.requestAccess()
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private func watchPermission() {
        timer = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(800)) } catch { return }
                guard let self, self.phase == .permission else { return }
                if self.filter.authorized {
                    // Consent by itself never starts blocking input.
                    self.transition(to: .ready)
                    self.announce("KeyStill is ready. Choose Start to clean your keyboard.")
                    return
                }
            }
        }
    }

    private func releaseKeyboard() {
        filter.stop()
        secondsLeft = 0
        deadline = nil
        lastPress = nil
    }

    private func transition(to newPhase: Phase) {
        timer?.cancel()
        timer = nil
        phase = newPhase
        onChange()
    }
}
