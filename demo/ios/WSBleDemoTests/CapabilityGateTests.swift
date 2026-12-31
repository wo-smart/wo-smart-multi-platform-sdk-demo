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

final class ScanDeviceFilterTests: XCTestCase {
    private let sampleDevices: [WSScanDevice] = [
        WSScanDevice(deviceId: "id-watch-1", mac: "AA:BB:CC:00:00:01", name: "FitWatch Pro", rssi: -52, vendor: .jw, deviceType: .watch),
        WSScanDevice(deviceId: "id-band-1", mac: "AA:BB:CC:00:00:02", name: "SmartBand 8", rssi: -60, vendor: .cv, deviceType: .band),
        WSScanDevice(deviceId: "id-ring-1", mac: "AA:BB:CC:00:00:03", name: "R02_Ring", rssi: -58, vendor: .cm, deviceType: .ring),
        WSScanDevice(deviceId: "id-sband-1", mac: "AA:BB:CC:00:00:04", name: "H10_Band", rssi: -65, vendor: .cs, deviceType: .screenlessBand),
        WSScanDevice(deviceId: "id-unnamed", mac: "AA:BB:CC:00:00:05", name: nil, rssi: -70, vendor: .jw, deviceType: .watch),
    ]

    func testDefaultHidesUnnamedDevices() {
        let filter = ScanDeviceFilter()
        let result = filter.apply(to: sampleDevices)
        XCTAssertEqual(result.map(\.deviceId), ["id-watch-1", "id-band-1", "id-ring-1", "id-sband-1"])
    }

    func testTypeFilterMatchesWatchAndBand() {
        var filter = ScanDeviceFilter()
        filter.typeFilter = .watch
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-watch-1", "id-band-1"])

        filter.typeFilter = .ring
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-ring-1"])

        filter.typeFilter = .screenlessBand
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-sband-1"])
    }

    func testNameAndMacFilterIsCaseInsensitive() {
        var filter = ScanDeviceFilter()
        filter.nameQuery = "ring"
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-ring-1"])

        filter.nameQuery = "00:00:04"
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-sband-1"])

        filter.hideUnnamed = false
        filter.nameQuery = "00:00:05"
        XCTAssertEqual(filter.apply(to: sampleDevices).map(\.deviceId), ["id-unnamed"])
    }
}
