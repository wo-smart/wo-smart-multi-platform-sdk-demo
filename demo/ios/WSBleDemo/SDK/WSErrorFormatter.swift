import Foundation
import WSBleSDK

enum WSErrorFormatter {
    static func format(_ error: WSError) -> String {
        formatCode(error.code, rawMessage: error.message)
    }

    static func formatCode(_ code: WSErrorCode, rawMessage: String? = nil) -> String {
        let hint: String
        switch code {
        case .NOT_INITIALIZED:
            hint = "SDK 尚未初始化，请重新进入应用后再试。"
        case .CLIENT_DISPOSED:
            hint = "客户端已销毁，请重启应用。"
        case .SESSION_DISPOSED:
            hint = "设备会话已关闭，请重新扫描并连接。"
        case .SESSION_LIMIT_REACHED:
            hint = "已达到同时连接设备数上限，请先断开一台设备。"
        case .NOT_CONNECTED:
            hint = "设备尚未建立蓝牙连接，请先连接设备。"
        case .NOT_READY:
            hint = "设备已连接但尚未就绪，请检查鉴权状态或等待重连完成。"
        case .BLE_UNSUPPORTED:
            hint = "当前设备不支持低功耗蓝牙。"
        case .BLE_POWERED_OFF:
            hint = "系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。"
        case .BLE_UNAUTHORIZED:
            hint = "缺少蓝牙或定位权限，请在系统设置中授权后重试。"
        case .DEVICE_IN_USE:
            hint = "设备正被其他任务占用，请稍后重试。"
        case .CONNECT_TIMEOUT:
            hint = "连接超时，请靠近设备后重试。"
        case .CONNECT_CANCELLED:
            hint = "连接已取消。"
        case .GATT_SETUP_FAILED:
            hint = "设备蓝牙服务初始化失败，请重新连接。"
        case .TRANSPORT_DISCONNECTED:
            hint = "蓝牙链路已断开，请重新连接设备。"
        case .AUTH_REJECTED:
            hint = "设备鉴权被拒绝，请按提示完成绑定或输入密码。"
        case .BIND_CONFIRM_TIMEOUT:
            hint = "等待设备端确认绑定超时，请在设备上确认后重试。"
        case .CONFIRMATION_REQUIRED:
            hint = "该操作为高危操作，需要二次确认后才能执行。"
        case .INVALID_ARGUMENT:
            hint = "参数不合法，请检查输入后重试。"
        case .FEATURE_NOT_SUPPORTED:
            hint = "当前设备不支持该功能。"
        case .SDK_NOT_IMPLEMENTED:
            hint = "当前 SDK 版本尚未交付该能力。"
        case .QUEUE_FULL:
            hint = "指令队列已满，请稍后重试。"
        case .WRITE_FAILED:
            hint = "向设备写入失败，请靠近设备后重试。"
        case .L1_ACK_TIMEOUT:
            hint = "等待设备确认超时，请重试。"
        case .DEVICE_NACK_OR_BUSY:
            hint = "设备忙碌或拒绝执行（例如充电中、运动中），请稍后重试。"
        case .REPLY_TIMEOUT:
            hint = "等待设备应答超时，请重试。"
        case .PROTOCOL_DECODE_ERROR:
            hint = "设备应答解析失败，请重试或重新连接。"
        case .SYNC_BUSY:
            hint = "正在同步健康数据，请等待同步完成后再操作。"
        case .MEASURE_NOT_WORN:
            hint = "未检测到佩戴，请正确佩戴设备并贴合皮肤后重试。"
        case .MEASURE_CANCELLED_BY_DEVICE:
            hint = "设备已取消本次测量。"
        case .MEASURE_FAILED:
            hint = "本次测量失败，请保持静止并确认佩戴后重试。"
        case .MEASURE_TIMEOUT:
            hint = "测量超时，请重试。"
        case .STORAGE_IO_ERROR:
            hint = "本地健康数据读写失败，同步游标未推进。"
        case .COMMIT_HOOK_FAILED:
            hint = "落盘确认失败，同步游标未推进，请重试同步。"
        @unknown default:
            hint = "发生未识别的 SDK 错误，请重试或重新连接设备。"
        }
        let detail = rawMessage?.trimmingCharacters(in: .whitespacesAndNewlines)
        if detail == nil || detail?.isEmpty == true || detail == hint {
            return "[\(code.code) \(code.codeName)] \(hint)"
        }
        return "[\(code.code) \(code.codeName)] \(hint)（\(detail!)）"
    }

    static func formatObject(_ error: Error) -> String {
        if let wsError = error as? WSError {
            return format(wsError)
        }
        let message = error.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return message.isEmpty ? "发生未知错误" : message
    }
}
