import XCTest
import WSBleSDK
@testable import WSBleDemo

final class CmRingCapabilitiesTests: XCTestCase {
    func testM06ProCapabilities() throws {
        let caps = try XCTUnwrap(
            CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: "M06 Pro")
        )
        XCTAssertTrue(caps.heartRate.enabled)
        XCTAssertTrue(caps.heartRate.measure)
        XCTAssertEqual(CapabilityGate.level(caps.heartRate.autoMeasure), .readWrite)
        XCTAssertEqual(CapabilityGate.level(caps.heartRate.highAlert), .writeOnly)

        XCTAssertTrue(caps.spO2.enabled)
        XCTAssertTrue(caps.spO2.measure)
        XCTAssertEqual(CapabilityGate.level(caps.spO2.autoMeasure), .readWrite)

        XCTAssertTrue(caps.bloodPressure.enabled)
        XCTAssertTrue(caps.bloodPressure.measure)

        XCTAssertTrue(caps.pressure.enabled)
        XCTAssertTrue(caps.pressure.measure)

        XCTAssertTrue(caps.hrv.enabled)
        XCTAssertFalse(caps.hrv.measure)
        XCTAssertEqual(CapabilityGate.level(caps.hrv.autoMeasure), .readWrite)

        XCTAssertFalse(caps.temperature.enabled)
        XCTAssertFalse(caps.bloodGlucose.enabled)
        XCTAssertFalse(caps.ecg.enabled)
        XCTAssertFalse(caps.uricAcid.enabled)
        XCTAssertFalse(caps.bloodFat.enabled)

        XCTAssertTrue(caps.step)
        XCTAssertTrue(caps.sleep)
        XCTAssertTrue(caps.allDayHeartRate)
        XCTAssertTrue(caps.sport)
        XCTAssertTrue(caps.controlDeviceSport)
        XCTAssertEqual(CapabilityGate.level(caps.sedentaryReminder), .writeOnly)
        XCTAssertEqual(CapabilityGate.level(caps.alarm), .unsupported)
        XCTAssertEqual(caps.maxAlarms, 0)
        XCTAssertEqual(CapabilityGate.level(caps.femaleHealth), .readWrite)
        XCTAssertTrue(caps.reset)
        XCTAssertFalse(caps.notifications)
        XCTAssertFalse(caps.findDevice)
        XCTAssertTrue(caps.camera)
    }

    func testM10CapabilitiesAndNameNormalization() throws {
        let m10 = try XCTUnwrap(
            CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .unknown, deviceName: "  m10_1234  ")
        )
        XCTAssertTrue(m10.bloodPressure.enabled)
        XCTAssertFalse(m10.alarm.enabled)
        XCTAssertEqual(m10.maxAlarms, 0)
        XCTAssertFalse(m10.findDevice)
        XCTAssertFalse(m10.notifications)
        XCTAssertTrue(m10.camera)

        let m06Variant = CmRingCapabilities.resolveOverride(
            vendor: .cm,
            deviceType: nil,
            deviceName: "  M06__Pro   ABCD "
        )
        XCTAssertNotNil(m06Variant)
        XCTAssertTrue(m06Variant?.bloodPressure.measure == true)
    }

    func testB25Capabilities() throws {
        let caps = try XCTUnwrap(
            CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: "B25_9A")
        )
        XCTAssertTrue(caps.heartRate.enabled)
        XCTAssertTrue(caps.heartRate.measure)
        XCTAssertEqual(CapabilityGate.level(caps.heartRate.autoMeasure), .readWrite)
        XCTAssertEqual(CapabilityGate.level(caps.heartRate.highAlert), .writeOnly)

        XCTAssertTrue(caps.spO2.enabled)
        XCTAssertTrue(caps.spO2.measure)
        XCTAssertEqual(CapabilityGate.level(caps.spO2.autoMeasure), .unsupported)

        XCTAssertFalse(caps.bloodPressure.enabled)
        XCTAssertFalse(caps.bloodPressure.measure)

        XCTAssertTrue(caps.pressure.enabled)
        XCTAssertTrue(caps.pressure.measure)

        XCTAssertTrue(caps.hrv.enabled)
        XCTAssertFalse(caps.hrv.measure)
        XCTAssertEqual(CapabilityGate.level(caps.hrv.autoMeasure), .readWrite)

        XCTAssertFalse(caps.temperature.enabled)
        XCTAssertFalse(caps.bloodGlucose.enabled)
        XCTAssertFalse(caps.ecg.enabled)
        XCTAssertFalse(caps.uricAcid.enabled)
        XCTAssertFalse(caps.bloodFat.enabled)

        XCTAssertTrue(caps.step)
        XCTAssertTrue(caps.sleep)
        XCTAssertTrue(caps.allDayHeartRate)
        XCTAssertTrue(caps.sport)
        XCTAssertTrue(caps.controlDeviceSport)
        XCTAssertEqual(CapabilityGate.level(caps.sedentaryReminder), .writeOnly)
        XCTAssertEqual(CapabilityGate.level(caps.alarm), .readWrite)
        XCTAssertEqual(caps.maxAlarms, 3)
        XCTAssertEqual(CapabilityGate.level(caps.femaleHealth), .readWrite)
        XCTAssertTrue(caps.reset)
        XCTAssertTrue(caps.notifications)
        XCTAssertTrue(caps.findDevice)
        XCTAssertTrue(caps.camera)
    }

    func testNonCmOrWatchDevicesReturnNil() {
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .jw, deviceType: .ring, deviceName: "M06 Pro"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cv, deviceType: .ring, deviceName: "B25"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: nil, deviceType: .ring, deviceName: "M10"))

        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .watch, deviceName: "M06 Pro"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .band, deviceName: "B25"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .screenlessBand, deviceName: "M10"))

        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: "M06"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: "B250"))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: "   "))
        XCTAssertNil(CmRingCapabilities.resolveOverride(vendor: .cm, deviceType: .ring, deviceName: nil))
    }
}
