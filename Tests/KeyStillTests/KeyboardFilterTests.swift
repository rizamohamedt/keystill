import AppKit
import IOKit.hidsystem
import Testing
@testable import KeyStill

/// Exercise the production decisions without installing a tap or requesting access.
@MainActor
struct KeyboardFilterTests {
    private let start = ContinuousClock.now

    private func makeSession() -> KeyboardFilter.Session {
        .init(deadline: start + .seconds(120), onPress: {}, onInterruption: {})
    }

    @Test func keyboardEventsAreSuppressedOnlyBeforeTheDeadline() {
        let session = makeSession()
        let end = start + .seconds(120)
        for type in [CGEventType.keyDown, .keyUp, .flagsChanged] {
            #expect(KeyboardFilter.Session.mask & (1 << type.rawValue) != 0)
            #expect(session.suppresses(type, now: start))
            #expect(session.suppresses(type, now: end - .nanoseconds(1)))
            #expect(!session.suppresses(type, now: end))
            #expect(!session.suppresses(type, now: end + .seconds(1)))
        }
    }

    @Test func pointerEventsStayOutsideTheMask() {
        let session = makeSession()
        for type in [CGEventType.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
                     .otherMouseDown, .otherMouseUp, .mouseMoved, .leftMouseDragged, .scrollWheel] {
            #expect(KeyboardFilter.Session.mask & (1 << type.rawValue) == 0)
            #expect(!session.suppresses(type, now: start))
        }
    }

    @Test func onlyMediaControlsAreFilteredAmongSystemEvents() throws {
        let session = makeSession()
        let system = try #require(CGEventType(rawValue: UInt32(NSEvent.EventType.systemDefined.rawValue)))
        #expect(KeyboardFilter.Session.mask & (1 << system.rawValue) != 0)
        #expect(session.suppresses(system, systemSubtype: Int16(NX_SUBTYPE_AUX_CONTROL_BUTTONS), now: start))
        for subtype in [NX_SUBTYPE_AUX_MOUSE_BUTTONS, NX_SUBTYPE_ACCESSIBILITY, NX_SUBTYPE_SLEEP_EVENT] {
            #expect(!session.suppresses(system, systemSubtype: Int16(subtype), now: start))
        }
        #expect(!session.suppresses(system, now: start))
    }

    @Test func disabledTapsImmediatelyStopSuppressing() {
        for reason in [CGEventType.tapDisabledByTimeout, .tapDisabledByUserInput] {
            let session = makeSession()
            #expect(session.suppresses(.keyDown, now: start))
            #expect(!session.suppresses(reason, now: start))
            #expect(!session.suppresses(.keyDown, now: start))
            #expect(!session.suppresses(.flagsChanged, now: start))
        }
    }

    @Test func aBurstOfKeysProducesOnePulsePerTenthOfASecond() async {
        var pulses = 0
        let policy = KeyboardFilter.Session(
            deadline: start + .seconds(30), onPress: { pulses += 1 }, onInterruption: {}
        )
        for ms in [0, 1, 15, 87, 99, 100, 101] {
            #expect(policy.suppresses(.keyDown, now: start + .milliseconds(ms)))
        }
        #expect(policy.suppresses(.keyUp, now: start + .milliseconds(210)))
        #expect(!policy.suppresses(.keyDown, now: start + .seconds(30)))
        let limit = ContinuousClock.now + .seconds(2)
        while pulses < 2 && ContinuousClock.now < limit { await Task.yield() }
        #expect(pulses == 2)
    }
}
