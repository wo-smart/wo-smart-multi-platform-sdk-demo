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

    @MainActor
    func testStableScanOrderPreservesPositionWhileUpdatingRssi() {
        func dev(_ id: String, rssi: Int) -> WSScanDevice {
            WSScanDevice(deviceId: id, mac: id, name: id, rssi: rssi, vendor: .jw, deviceType: .watch)
        }
        let initial = DemoController.mergeStableScanDevices(existing: [], incoming: [dev("A", rssi: -70), dev("B", rssi: -50)])
        XCTAssertEqual(initial.map(\.deviceId), ["B", "A"])
        let updated = DemoController.mergeStableScanDevices(existing: initial, incoming: [dev("A", rssi: -40), dev("B", rssi: -85), dev("C", rssi: -30)])
        XCTAssertEqual(updated.map(\.deviceId), ["B", "A", "C"])
        XCTAssertEqual(updated[0].rssi, -85)
        XCTAssertEqual(updated[1].rssi, -40)
        XCTAssertEqual(updated[2].rssi, -30)
    }

    func testSanitizeDisplayTextStripsNullAndControlBytes() {
        XCTAssertEqual(DisplayLabels.sanitizeText("ET572\0\0"), "ET572")
        XCTAssertEqual(DisplayLabels.displayText(" 0.18.6.0\0\u{0007} "), "0.18.6.0")
        XCTAssertEqual(DisplayLabels.displayText("\0  \u{0001}"), "-")
    }
}
