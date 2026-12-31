import Foundation
import WSBleSDK

/// 面向终端用户的双语错误码映射表：
/// 根据 `WSErrorCode` 输出通俗易懂的中英文提示，不暴露内部错误码编号、英文原始异常或 "SDK" 等开发术语。
enum WSErrorFormatter {
    struct LocalizedMessage: Equatable {
        let zh: String
        let en: String

        var text: String {
            DisplayLabels.isEnglish ? en : zh
        }
    }

    /// 全部 33 个错误码的中英文用户提示对照表（与 docs/{zh,en}/ios/04-enums-and-errors.md 保持一一对应）。
    static let errorMessages: [WSErrorCode: LocalizedMessage] = [
        .NOT_INITIALIZED: LocalizedMessage(
            zh: "蓝牙服务尚未准备就绪，请稍后重试或重新打开应用。",
            en: "Bluetooth service is not ready yet. Please try again or reopen the app."
        ),
        .CLIENT_DISPOSED: LocalizedMessage(
            zh: "蓝牙服务已停止，请重新打开应用。",
            en: "Bluetooth service has stopped. Please reopen the app."
        ),
        .SESSION_DISPOSED: LocalizedMessage(
            zh: "设备连接已关闭，请重新扫描并连接。",
            en: "Device connection was closed. Please scan and reconnect."
        ),
        .SESSION_LIMIT_REACHED: LocalizedMessage(
            zh: "已达到同时连接设备数量上限，请先断开一台设备。",
            en: "Maximum number of connected devices reached. Please disconnect one first."
        ),
        .NOT_CONNECTED: LocalizedMessage(
            zh: "设备尚未连接，请先连接蓝牙设备。",
            en: "Device is not connected. Please connect your wearable first."
        ),
        .NOT_READY: LocalizedMessage(
            zh: "设备正在准备中，请等待连接就绪后再试。",
            en: "Device is still getting ready. Please wait until it is connected."
        ),
        .BLE_UNSUPPORTED: LocalizedMessage(
            zh: "当前手机不支持低功耗蓝牙。",
            en: "This phone does not support Bluetooth Low Energy."
        ),
        .BLE_POWERED_OFF: LocalizedMessage(
            zh: "系统蓝牙已关闭，请先开启蓝牙后再试。",
            en: "Bluetooth is turned off. Please turn on Bluetooth and try again."
        ),
        .BLE_UNAUTHORIZED: LocalizedMessage(
            zh: "缺少蓝牙权限，请在系统设置中开启授权后重试。",
            en: "Bluetooth permission is required. Please enable it in Settings."
        ),
        .DEVICE_IN_USE: LocalizedMessage(
            zh: "设备正忙，请稍后重试。",
            en: "The device is currently busy. Please try again shortly."
        ),
        .CONNECT_TIMEOUT: LocalizedMessage(
            zh: "连接超时，请靠近设备并确认电量充足后重试。",
            en: "Connection timed out. Keep the device close and try again."
        ),
        .CONNECT_CANCELLED: LocalizedMessage(
            zh: "已取消连接。",
            en: "Connection cancelled."
        ),
        .GATT_SETUP_FAILED: LocalizedMessage(
            zh: "设备蓝牙通信初始化失败，请重新连接。",
            en: "Failed to set up device communication. Please reconnect."
        ),
        .TRANSPORT_DISCONNECTED: LocalizedMessage(
            zh: "设备蓝牙已断开，请重新连接后再试。",
            en: "Bluetooth disconnected. Please reconnect your device."
        ),
        .AUTH_REJECTED: LocalizedMessage(
            zh: "设备配对验证未通过，请按提示确认绑定或检查连接密码。",
            en: "Device verification failed. Please confirm pairing or check the passcode."
        ),
        .BIND_CONFIRM_TIMEOUT: LocalizedMessage(
            zh: "等待设备端确认超时，请在设备上点击确认后重试。",
            en: "Timed out waiting for confirmation on the device. Please try again."
        ),
        .CONFIRMATION_REQUIRED: LocalizedMessage(
            zh: "该操作需要二次确认后才能执行。",
            en: "Please confirm this action before continuing."
        ),
        .INVALID_ARGUMENT: LocalizedMessage(
            zh: "输入内容格式有误或超出范围，请检查后重试。",
            en: "Invalid input value. Please check and try again."
        ),
        .FEATURE_NOT_SUPPORTED: LocalizedMessage(
            zh: "当前设备不支持此功能。",
            en: "This feature is not supported by the current device."
        ),
        .SDK_NOT_IMPLEMENTED: LocalizedMessage(
            zh: "当前版本暂不支持此功能，敬请期待后续更新。",
            en: "This feature is not available in the current version yet."
        ),
        .QUEUE_FULL: LocalizedMessage(
            zh: "操作过于频繁，请稍后再试。",
            en: "Too many requests at once. Please try again in a moment."
        ),
        .WRITE_FAILED: LocalizedMessage(
            zh: "指令发送失败，请靠近设备后重试。",
            en: "Failed to send command to the device. Keep it close and retry."
        ),
        .L1_ACK_TIMEOUT: LocalizedMessage(
            zh: "设备响应超时，请靠近设备后重试。",
            en: "Device did not respond in time. Please try again."
        ),
        .DEVICE_NACK_OR_BUSY: LocalizedMessage(
            zh: "设备当前忙碌（如充电中或运动中），请稍后重试。",
            en: "Device is busy (e.g. charging or in a workout). Please try again later."
        ),
        .REPLY_TIMEOUT: LocalizedMessage(
            zh: "等待设备回应超时，请重试。",
            en: "Timed out waiting for device response. Please try again."
        ),
        .PROTOCOL_DECODE_ERROR: LocalizedMessage(
            zh: "设备数据读取异常，请重试或重新连接。",
            en: "Could not read device data properly. Please retry or reconnect."
        ),
        .SYNC_BUSY: LocalizedMessage(
            zh: "正在同步健康数据，请等待同步完成后再操作。",
            en: "Health data is currently syncing. Please wait until it finishes."
        ),
        .MEASURE_NOT_WORN: LocalizedMessage(
            zh: "未检测到佩戴，请正确佩戴并贴合皮肤后重试。",
            en: "Device not detected on skin. Please wear it snugly and try again."
        ),
        .MEASURE_CANCELLED_BY_DEVICE: LocalizedMessage(
            zh: "设备已取消本次测量。",
            en: "Measurement was cancelled on the device."
        ),
        .MEASURE_FAILED: LocalizedMessage(
            zh: "本次测量未能完成，请保持静止并确认佩戴后重试。",
            en: "Measurement failed. Keep still, check fit, and try again."
        ),
        .MEASURE_TIMEOUT: LocalizedMessage(
            zh: "测量超时，请保持佩戴贴合后重试。",
            en: "Measurement timed out. Please check fit and try again."
        ),
        .STORAGE_IO_ERROR: LocalizedMessage(
            zh: "本地健康数据保存失败，请检查手机存储空间后重试。",
            en: "Failed to save local health data. Check device storage and try again."
        ),
        .COMMIT_HOOK_FAILED: LocalizedMessage(
            zh: "本地数据保存未完成，请重新同步。",
            en: "Local data could not be saved. Please sync again."
        ),
    ]

    static func format(_ error: WSError) -> String {
        formatCode(error.code)
    }

    static func formatCode(_ code: WSErrorCode, rawMessage: String? = nil) -> String {
        if let localized = errorMessages[code] {
            return localized.text
        }
        return DisplayLabels.t(
            "操作未能完成，请重试或重新连接设备。",
            "Action could not be completed. Please retry or reconnect."
        )
    }

    static func formatObject(_ error: Error) -> String {
        if let wsError = error as? WSError {
            return format(wsError)
        }
        return DisplayLabels.t(
            "操作未能完成，请稍后重试。",
            "Something went wrong. Please try again."
        )
    }
}
