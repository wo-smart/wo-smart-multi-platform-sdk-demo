import Foundation
import WSBleSDK

/// CM 厂商戒指（M06 Pro / B25 / M10）能力位覆盖配置。
/// 仅在 vendor == .cm 且设备类型为 nil / .ring / .unknown 时按蓝牙名称精确匹配生效。
enum CmRingCapabilities {
    static func resolveOverride(
        vendor: WSVendor?,
        deviceType: WSDeviceType?,
        deviceName: String?
    ) -> WSDeviceCapabilities? {
        guard vendor == .cm else { return nil }
        if let deviceType, deviceType != .ring && deviceType != .unknown {
            return nil
        }
        guard let normalized = normalizeName(deviceName) else { return nil }
        if normalized == "m06 pro" || normalized.hasPrefix("m06 pro ")
            || normalized == "m10" || normalized.hasPrefix("m10 ") {
            return m06ProAndM10Capabilities
        }
        if normalized == "b25" || normalized.hasPrefix("b25 ") {
            return b25Capabilities
        }
        return nil
    }

    private static func normalizeName(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let collapsed = raw
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        return collapsed.isEmpty ? nil : collapsed
    }

    private static func rw(_ enabled: Bool) -> WSFeatureAccess {
        WSFeatureAccess(enabled: enabled, read: enabled, write: enabled)
    }

    private static func writeOnly(_ enabled: Bool) -> WSFeatureAccess {
        WSFeatureAccess(enabled: enabled, read: false, write: enabled)
    }

    private static let disabledMetric = WSHealthMetricCapability()

    private static let m06ProAndM10Capabilities = WSDeviceCapabilities(
        heartRate: WSHealthMetricCapability(
            enabled: true,
            measure: true,
            autoMeasure: rw(true),
            highAlert: writeOnly(true)
        ),
        spO2: WSHealthMetricCapability(
            enabled: true,
            measure: true,
            autoMeasure: rw(true)
        ),
        bloodPressure: WSHealthMetricCapability(
            enabled: true,
            measure: true
        ),
        temperature: disabledMetric,
        pressure: WSHealthMetricCapability(
            enabled: true,
            measure: true
        ),
        hrv: WSHealthMetricCapability(
            enabled: true,
            measure: false,
            autoMeasure: rw(true)
        ),
        bloodGlucose: disabledMetric,
        ecg: disabledMetric,
        uricAcid: disabledMetric,
        bloodFat: disabledMetric,
        step: true,
        sleep: true,
        allDayHeartRate: true,
        sport: true,
        controlDeviceSport: true,
        sedentaryReminder: writeOnly(true),
        alarm: rw(false),
        maxAlarms: 0,
        femaleHealth: rw(true),
        reset: true,
        notifications: false,
        findDevice: false,
        camera: true
    )

    private static let b25Capabilities = WSDeviceCapabilities(
        heartRate: WSHealthMetricCapability(
            enabled: true,
            measure: true,
            autoMeasure: rw(true),
            highAlert: writeOnly(true)
        ),
        spO2: WSHealthMetricCapability(
            enabled: true,
            measure: true,
            autoMeasure: rw(false)
        ),
        bloodPressure: disabledMetric,
        temperature: disabledMetric,
        pressure: WSHealthMetricCapability(
            enabled: true,
            measure: true
        ),
        hrv: WSHealthMetricCapability(
            enabled: true,
            measure: false,
            autoMeasure: rw(true)
        ),
        bloodGlucose: disabledMetric,
        ecg: disabledMetric,
        uricAcid: disabledMetric,
        bloodFat: disabledMetric,
        step: true,
        sleep: true,
        allDayHeartRate: true,
        sport: true,
        controlDeviceSport: true,
        sedentaryReminder: writeOnly(true),
        alarm: rw(true),
        maxAlarms: 3,
        femaleHealth: rw(true),
        reset: true,
        notifications: true,
        findDevice: true,
        camera: true
    )
}
