import Foundation
import WSBleSDK

/// Demo V2 3 大独立设备品类（与 spec/DEMO_SPEC.md 对齐，无通用兜底卡片）。
enum DeviceCategory: String, CaseIterable, Identifiable {
    case watch
    case ring
    case screenlessBand

    var id: String { rawValue }

    var imageName: String {
        switch self {
        case .watch: return "ic_device_cat_watch"
        case .ring: return "ic_device_cat_ring"
        case .screenlessBand: return "ic_device_cat_screenless_band"
        }
    }

    var singleImageName: String {
        switch self {
        case .watch: return "ic_device_single_watch"
        case .ring: return "ic_device_single_ring"
        case .screenlessBand: return "ic_device_single_screenless_band"
        }
    }

    var emoji: String {
        switch self {
        case .watch: return "⌚"
        case .ring: return "💍"
        case .screenlessBand: return "〰️"
        }
    }

    var title: String {
        switch self {
        case .watch: return DisplayLabels.t("智能手表", "Smart Watch")
        case .ring: return DisplayLabels.t("智能戒指", "Smart Ring")
        case .screenlessBand: return DisplayLabels.t("无屏手环", "Screenless Band")
        }
    }

    var shortTitle: String {
        switch self {
        case .watch: return DisplayLabels.t("手表", "Watch")
        case .ring: return DisplayLabels.t("戒指", "Ring")
        case .screenlessBand: return DisplayLabels.t("手环", "Band")
        }
    }

    var subtitle: String {
        switch self {
        case .watch: return DisplayLabels.t("手表与带屏手环 · 支持同品类多设备", "Watch & Band · Multi-device")
        case .ring: return DisplayLabels.t("无感睡眠与 HRV 监测", "Sleep & HRV")
        case .screenlessBand: return DisplayLabels.t("24h 连续体能追踪", "24h Tracking")
        }
    }

    static func fromDeviceType(_ type: WSDeviceType?) -> DeviceCategory {
        switch type {
        case .ring: return .ring
        case .screenlessBand: return .screenlessBand
        case .watch, .band, .glasses, .unknown, .none: return .watch
        @unknown default: return .watch
        }
    }
}
