import XCTest
import WSBleSDK
@testable import WSBleDemo

final class PortraitRefreshGuardTests: XCTestCase {
    func testOnlyRefreshesWhenEnteringReadyFromNonReady() {
        let guarder = PortraitRefreshGuard()
        guarder.seed(sessionKey: "s1", phase: .connecting)
        XCTAssertFalse(guarder.onPhaseChanged(sessionKey: "s1", phase: .authenticating))
        XCTAssertTrue(guarder.onPhaseChanged(sessionKey: "s1", phase: .ready))
        XCTAssertFalse(guarder.onPhaseChanged(sessionKey: "s1", phase: .ready))
    }

    func testBeginRefreshPreventsReentryAndHonorsLoadedKey() {
        let guarder = PortraitRefreshGuard()
        XCTAssertTrue(guarder.beginRefresh(sessionKey: "s1", force: false))
        XCTAssertFalse(guarder.beginRefresh(sessionKey: "s1", force: true))
        guarder.finishRefresh(sessionKey: "s1", success: true)
        XCTAssertTrue(guarder.portraitLoadedKeys.contains("s1"))
        XCTAssertFalse(guarder.beginRefresh(sessionKey: "s1", force: false))
        XCTAssertTrue(guarder.beginRefresh(sessionKey: "s1", force: true))
        guarder.finishRefresh(sessionKey: "s1", success: true)
    }

    func testLeavingReadyClearsLoadedKey() {
        let guarder = PortraitRefreshGuard()
        guarder.seed(sessionKey: "s1", phase: .ready)
        XCTAssertTrue(guarder.beginRefresh(sessionKey: "s1", force: false))
        guarder.finishRefresh(sessionKey: "s1", success: true)
        XCTAssertFalse(guarder.onPhaseChanged(sessionKey: "s1", phase: .disconnected))
        XCTAssertFalse(guarder.portraitLoadedKeys.contains("s1"))
        XCTAssertTrue(guarder.onPhaseChanged(sessionKey: "s1", phase: .ready))
        XCTAssertTrue(guarder.beginRefresh(sessionKey: "s1", force: false))
    }
}
