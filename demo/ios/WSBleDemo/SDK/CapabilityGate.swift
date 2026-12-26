import Foundation
import WSBleSDK

enum FeatureAccessLevel: Equatable {
    case unsupported
    case readOnly
    case writeOnly
    case readWrite
}

enum CapabilityGate {
    static func level(_ access: WSFeatureAccess?) -> FeatureAccessLevel {
        guard let access, access.enabled else { return .unsupported }
        if access.read && access.write { return .readWrite }
        if access.read { return .readOnly }
        if access.write { return .writeOnly }
        return .unsupported
    }

    static func canShow(_ access: WSFeatureAccess?) -> Bool {
        level(access) != .unsupported
    }

    static func canRead(_ access: WSFeatureAccess?) -> Bool {
        let current = level(access)
        return current == .readOnly || current == .readWrite
    }

    static func canWrite(_ access: WSFeatureAccess?) -> Bool {
        let current = level(access)
        return current == .writeOnly || current == .readWrite
    }

    static func label(_ access: WSFeatureAccess?) -> String {
        switch level(access) {
        case .unsupported: return DisplayLabels.t("不支持", "Unsupported")
        case .readOnly: return DisplayLabels.t("只读", "Read-only")
        case .writeOnly: return DisplayLabels.t("只写", "Write-only")
        case .readWrite: return DisplayLabels.t("可读写", "Read/Write")
        }
    }

    static func metric(_ capabilities: WSDeviceCapabilities?, type: WSMetricType) -> WSHealthMetricCapability? {
        guard let capabilities else { return nil }
        switch type {
        case .heartRate: return capabilities.heartRate
        case .spO2: return capabilities.spO2
        case .bloodPressure: return capabilities.bloodPressure
        case .temperature: return capabilities.temperature
        case .pressure: return capabilities.pressure
        case .hrv: return capabilities.hrv
        case .bloodGlucose: return capabilities.bloodGlucose
        case .ecg: return capabilities.ecg
        case .uricAcid: return capabilities.uricAcid
        case .bloodLipid: return capabilities.bloodFat
        default: return nil
        }
    }

    static func canSpotMeasure(_ capabilities: WSDeviceCapabilities?, type: WSMetricType) -> Bool {
        guard let item = metric(capabilities, type: type) else { return false }
        return item.enabled && item.measure
    }

    static func canAutoMeasure(_ capabilities: WSDeviceCapabilities?, type: WSMetricType) -> Bool {
        guard let item = metric(capabilities, type: type) else { return false }
        return item.enabled && canShow(item.autoMeasure)
    }
}
