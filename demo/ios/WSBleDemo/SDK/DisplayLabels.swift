import Foundation
import WSBleSDK

enum DisplayLabels {
    /// Strips NUL and ASCII control characters (e.g. firmware trailing `\0`) for safe UI & accessibility rendering.
    static func sanitizeText(_ value: String?) -> String? {
        guard let value else { return nil }
        let scalars = value.unicodeScalars.filter { scalar in
            let v = scalar.value
            return v >= 0x20 && v != 0x7F
        }
        let cleaned = String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    static func displayText(_ value: String?, fallback: String = "-") -> String {
        sanitizeText(value) ?? fallback
    }
    static func adapter(_ state: WSBleAdapterState) -> String {
        switch state {
        case .unknown: return "蓝牙状态未知"
        case .poweredOff: return "系统蓝牙已关闭"
        case .unauthorized: return "缺少蓝牙或定位权限"
        case .poweredOn: return "蓝牙已开启"
        }
    }

    static func phase(_ phase: WSSessionPhase) -> String {
        switch phase {
        case .idle: return "空闲"
        case .connecting: return "连接中"
        case .connected: return "已连接"
        case .authenticating: return "鉴权中"
        case .ready: return "已就绪"
        case .authRejected: return "鉴权被拒"
        case .reconnecting: return "重连中"
        case .disconnected: return "已断开"
        case .failed: return "连接失败"
        case .disposed: return "已销毁"
        }
    }

    static func vendor(_ vendor: WSVendor?) -> String {
        vendor?.rawValue.uppercased() ?? "未知协议族"
    }

    static func deviceType(_ type: WSDeviceType?) -> String {
        switch type {
        case .watch: return "手表"
        case .band: return "手环"
        case .screenlessBand: return "无屏手环"
        case .ring: return "戒指"
        case .glasses: return "眼镜"
        case .unknown, .none: return "未知形态"
        }
    }

    static func charging(_ state: WSChargingState?) -> String {
        switch state {
        case .charging: return "充电中"
        case .full: return "已充满"
        case .notCharging: return "未充电"
        case .unknown, .none: return "充电状态未知"
        }
    }

    static func metric(_ type: WSMetricType) -> String {
        switch type {
        case .heartRate: return "心率"
        case .spO2: return "血氧"
        case .bloodPressure: return "血压"
        case .bloodGlucose: return "血糖"
        case .temperature: return "体温"
        case .pressure: return "压力"
        case .hrv: return "HRV"
        case .ecg: return "心电"
        case .uricAcid: return "尿酸"
        case .bloodLipid: return "血脂"
        default: return type.rawValue
        }
    }

    static func language(_ language: WSLanguage) -> String {
        switch language {
        case .zhHans: return "简体中文"
        case .zhHant: return "繁体中文"
        case .en: return "英语"
        case .ja: return "日语"
        case .ko: return "韩语"
        default: return language.rawValue
        }
    }

    static func channel(_ channel: WSAppChannel) -> String {
        switch channel {
        case .phoneCall: return "来电"
        case .sms: return "短信"
        case .wechat: return "微信"
        case .qq: return "QQ"
        case .other: return "其他"
        default: return channel.rawValue
        }
    }

    static func sport(_ type: WSSportType) -> String {
        switch type {
        case .walking: return "散步"
        case .running: return "跑步"
        case .cycling: return "骑行"
        case .indoorRunning: return "室内跑步"
        case .indoorWalking: return "室内步行"
        default: return type.rawValue
        }
    }

    static func sportRun(_ state: WSSportRunState) -> String {
        switch state {
        case .idle: return "空闲"
        case .running: return "运动中"
        case .paused: return "已暂停"
        case .ended: return "已结束"
        }
    }

    static func timeSec(_ sec: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(sec))
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }

    static func clock(_ sec: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(sec))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}
