import AppKit
@preconcurrency import ApplicationServices
import Carbon.HIToolbox
import IOKit.hidsystem

/// All callbacks and changes to the tap run on the main run loop.
@MainActor
final class KeyboardFilter {
    static var hasAccess: Bool { AXIsProcessTrusted() }

    static func requestAccess() {
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
    }

    enum Failure: LocalizedError {
        case invalidDuration, needsAccess, secureInput, unavailable

        var errorDescription: String? {
            switch self {
            case .invalidDuration: "Choose a cleaning time of up to two minutes."
            case .needsAccess: "Allow Accessibility access in System Settings."
            case .secureInput: "Secure Input is active. Leave any password field and try again."
            case .unavailable: "Couldn’t pause the keyboard. Check Accessibility access and try again."
            }
        }
    }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var session: Session?
    private var watchdog: Task<Void, Never>?

    func start(
        duration: TimeInterval,
        onPress: @escaping @MainActor () -> Void = {},
        onInterruption: @escaping @MainActor () -> Void
    ) throws {
        guard duration > 0, duration <= 120 else { throw Failure.invalidDuration }
        guard Self.hasAccess else { throw Failure.needsAccess }
        guard !IsSecureEventInputEnabled() else { throw Failure.secureInput }
        stop()

        let deadline = ContinuousClock.now.advanced(by: .seconds(duration))
        let session = Session(deadline: deadline, onPress: onPress) { [weak self] in
            self?.stop()
            onInterruption()
        }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: Session.mask, callback: keyboardCallback,
            userInfo: Unmanaged.passUnretained(session).toOpaque()
        ) else { throw Failure.unavailable }
        guard let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else {
            CFMachPortInvalidate(tap)
            throw Failure.unavailable
        }

        self.session = session
        self.tap = tap
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        guard CGEvent.tapIsEnabled(tap: tap) else {
            stop()
            throw Failure.unavailable
        }

        // Protected fields and tap invalidation can interrupt filtering silently.
        watchdog = Task { [weak self] in
            while true {
                let nextCheck = min(deadline, ContinuousClock.now + .seconds(1))
                try? await Task.sleep(until: nextCheck, clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                if ContinuousClock.now >= deadline {
                    self.stop()
                    return
                }
                guard let tap = self.tap, CFMachPortIsValid(tap), CGEvent.tapIsEnabled(tap: tap),
                      !IsSecureEventInputEnabled(), Self.hasAccess else {
                    self.stop()
                    onInterruption()
                    return
                }
            }
        }
    }

    func stop() {
        watchdog?.cancel()
        watchdog = nil
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
        // The C callback borrows this object only while the source is installed.
        session = nil
    }

    isolated deinit { stop() }

    @MainActor
    final class Session {
        static let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
            | (1 << NSEvent.EventType.systemDefined.rawValue)

        private let deadline: ContinuousClock.Instant
        private let onPress: @MainActor () -> Void
        private let onInterruption: @MainActor () -> Void
        private var nextPulse: ContinuousClock.Instant?
        private var interrupted = false

        init(
            deadline: ContinuousClock.Instant,
            onPress: @escaping @MainActor () -> Void,
            onInterruption: @escaping @MainActor () -> Void
        ) {
            self.deadline = deadline
            self.onPress = onPress
            self.onInterruption = onInterruption
        }

        func suppresses(
            _ type: CGEventType, systemSubtype: Int16? = nil, now: ContinuousClock.Instant = .now
        ) -> Bool {
            // The deadline applies even if the UI timer or cleanup task is delayed.
            guard !interrupted, now < deadline else { return false }
            switch type {
            case .tapDisabledByTimeout, .tapDisabledByUserInput:
                interrupted = true
                Task { [weak self] in self?.onInterruption() }
                return false
            case .keyDown:
                // Queue visual feedback off the synchronous tap callback.
                if let nextPulse, now < nextPulse { return true }
                nextPulse = now.advanced(by: .milliseconds(100))
                Task { [weak self] in self?.onPress() }
                return true
            case .keyUp, .flagsChanged:
                return true
            default:
                // System-defined events include mouse buttons. Only suppress auxiliary controls.
                return type.rawValue == NSEvent.EventType.systemDefined.rawValue
                    && systemSubtype == Int16(NX_SUBTYPE_AUX_CONTROL_BUTTONS)
            }
        }
    }
}

private func keyboardCallback(
    _ proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, context: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let context else { return .passUnretained(event) }
    let session = Unmanaged<KeyboardFilter.Session>.fromOpaque(context).takeUnretainedValue()
    let subtype = type.rawValue == NSEvent.EventType.systemDefined.rawValue
        ? NSEvent(cgEvent: event)?.subtype.rawValue : nil
    let suppress = MainActor.assumeIsolated {
        session.suppresses(type, systemSubtype: subtype)
    }
    return suppress ? nil : .passUnretained(event)
}
