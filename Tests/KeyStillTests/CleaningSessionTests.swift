import Foundation
import Testing
@testable import KeyStill

@MainActor
private final class FakeFilter: InputFilter {
    var authorized = true
    var startError: Error?
    var starts: [TimeInterval] = []
    var stops = 0
    var press: (@MainActor () -> Void)?
    var interrupt: (@MainActor () -> Void)?

    func start(
        duration: TimeInterval,
        onPress: @escaping @MainActor () -> Void,
        onInterruption: @escaping @MainActor () -> Void
    ) throws {
        starts.append(duration)
        if let startError { throw startError }
        press = onPress
        interrupt = onInterruption
    }

    func stop() { stops += 1 }
}

@MainActor
struct CleaningSessionTests {
    private let filter: FakeFilter
    private let session: CleaningSession

    init() {
        let filter = FakeFilter()
        self.filter = filter
        session = CleaningSession(filter: filter, defaults: nil)
    }

    @Test(arguments: CleaningTime.allCases)
    func durationStaysFixedWhileBlocking(duration: CleaningTime) {
        #expect(session.duration == .full)
        session.choose(duration)
        session.start()
        session.choose(duration == .full ? .short : .full)
        session.start()
        #expect(session.phase == .blocking)
        #expect(session.duration == duration)
        #expect(session.secondsLeft == duration.rawValue)
        #expect(filter.starts == [TimeInterval(duration.rawValue)])
        session.shutdown()
        #expect(session.phase == .ready)
        #expect(filter.stops == 1)
    }

    @Test func grantingPermissionRequiresASeparateStart() async throws {
        defer { session.shutdown() }
        filter.authorized = false
        session.start()
        #expect(session.phase == .permission)
        #expect(filter.starts.isEmpty)

        // Allow the same permission watcher used by the menu bar to detect the change.
        filter.authorized = true
        let timeout = ContinuousClock.now + .seconds(5)
        while session.phase == .permission && ContinuousClock.now < timeout {
            try await Task.sleep(for: .milliseconds(50))
        }
        try #require(session.phase == .ready)
        #expect(filter.starts.isEmpty)
        session.start()
        #expect(filter.starts == [120])
    }

    @Test func aDelayedTickReleasesTheKeyboardAtExpiry() {
        session.choose(.short)
        session.start()
        let now = ContinuousClock.now
        #expect(session.countdown == "0:30")
        session.tick(at: now + .milliseconds(25_100))
        #expect(session.countdown == "0:05")
        #expect(filter.stops == 0)

        session.tick(at: now + .seconds(31))
        #expect(session.phase == .restored)
        #expect(session.secondsLeft == 0)
        #expect(filter.stops == 1)
        session.dismiss()
        #expect(session.phase == .ready)
    }

    @Test func earlyStopClearsFeedbackAndIgnoresLateEvents() {
        session.start()
        filter.press?()
        #expect(session.lastPress != nil)
        session.dismiss()
        #expect(session.blocking)
        session.finish()
        filter.press?()
        filter.interrupt?()
        session.tick(at: .now + .seconds(121))
        #expect(session.phase == .restored)
        #expect(session.lastPress == nil)
        #expect(session.secondsLeft == 0)
        #expect(filter.stops == 1)
        session.back()
    }

    @Test func failedStartReleasesTheFilterAndAllowsRetry() {
        let error = KeyboardFilter.Failure.unavailable
        filter.startError = error
        session.start()
        #expect(session.phase == .issue(error.localizedDescription))
        #expect(session.secondsLeft == 0)
        #expect(filter.stops == 1)

        filter.startError = nil
        session.back()
        session.start()
        #expect(session.blocking)
        session.shutdown()
    }

    @Test func interruptionEndsCleaningAndSurfacesAnIssue() {
        session.start()
        filter.press?()
        filter.interrupt?()
        #expect(filter.stops == 1)
        #expect(session.secondsLeft == 0)
        #expect(session.lastPress == nil)
        guard case .issue = session.phase else {
            Issue.record("An interrupted session should explain why cleaning stopped.")
            return
        }
        session.back()
        #expect(session.phase == .ready)
    }

    @Test func reopeningKeepsOnlyTheChosenTimer() throws {
        let name = "KeyStillTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(999, forKey: "seconds")
        let first = CleaningSession(filter: filter, defaults: defaults)
        #expect(first.duration == .full)
        first.choose(.short)
        first.start()
        first.choose(.minute)
        first.shutdown()

        let next = CleaningSession(filter: filter, defaults: defaults)
        #expect(next.duration == .short)
        #expect(next.phase == .ready)
        #expect(next.secondsLeft == 0)
        #expect(filter.starts == [30])
    }
}
