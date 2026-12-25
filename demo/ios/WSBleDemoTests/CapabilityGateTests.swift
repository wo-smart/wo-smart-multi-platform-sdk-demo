import XCTest
import WSBleSDK
@testable import WSBleDemo

final class CapabilityGateTests: XCTestCase {
    func testUnsupportedWhenDisabled() {
        let access = WSFeatureAccess(enabled: false, read: true, write: true)
        XCTAssertEqual(CapabilityGate.level(access), .unsupported)
        XCTAssertFalse(CapabilityGate.canRead(access))
        XCTAssertFalse(CapabilityGate.canWrite(access))
        XCTAssertEqual(CapabilityGate.label(access), "不支持")
    }

    func testWriteOnlyHidesRead() {
        let access = WSFeatureAccess(enabled: true, read: false, write: true)
        XCTAssertEqual(CapabilityGate.level(access), .writeOnly)
        XCTAssertFalse(CapabilityGate.canRead(access))
        XCTAssertTrue(CapabilityGate.canWrite(access))
        XCTAssertEqual(CapabilityGate.label(access), "只写")
    }

    func testReadOnlyHidesWrite() {
        let access = WSFeatureAccess(enabled: true, read: true, write: false)
        XCTAssertEqual(CapabilityGate.level(access), .readOnly)
        XCTAssertTrue(CapabilityGate.canRead(access))
        XCTAssertFalse(CapabilityGate.canWrite(access))
    }

    func testSpotMeasureRequiresEnabledAndMeasure() {
        let metric = WSHealthMetricCapability(
            enabled: true,
            measure: true,
            autoMeasure: WSFeatureAccess(enabled: true, read: true, write: true)
        )
        let caps = WSDeviceCapabilities(
            heartRate: metric,
            spO2: WSHealthMetricCapability(),
            bloodPressure: WSHealthMetricCapability(),
            temperature: WSHealthMetricCapability(),
            pressure: WSHealthMetricCapability(),
            hrv: WSHealthMetricCapability(),
            bloodGlucose: WSHealthMetricCapability(),
            ecg: WSHealthMetricCapability(),
            uricAcid: WSHealthMetricCapability(),
            bloodFat: WSHealthMetricCapability()
        )
        XCTAssertTrue(CapabilityGate.canSpotMeasure(caps, type: .heartRate))
        XCTAssertFalse(CapabilityGate.canSpotMeasure(caps, type: .spO2))
        XCTAssertTrue(CapabilityGate.canShow(metric.autoMeasure))
    }
}
