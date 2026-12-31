package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSError
import com.wosmart.ble.sdk.generated.WSErrorCode

/**
 * 面向终端用户的双语错误码映射表：
 * 根据 [WSErrorCode] 输出通俗易懂的中英文提示，不暴露内部错误码编号、原始英文异常或 "SDK" 等开发术语。
 */
object WSErrorFormatter {
    data class LocalizedMessage(val zh: String, val en: String) {
        fun text(): String = DisplayLabels.t(zh, en)
    }

    val errorMessages: Map<WSErrorCode, LocalizedMessage> = mapOf(
        WSErrorCode.NOT_INITIALIZED to LocalizedMessage(
            "蓝牙服务尚未准备就绪，请稍后重试或重新打开应用。",
            "Bluetooth service is not ready yet. Please try again or reopen the app.",
        ),
        WSErrorCode.CLIENT_DISPOSED to LocalizedMessage(
            "蓝牙服务已停止，请重新打开应用。",
            "Bluetooth service has stopped. Please reopen the app.",
        ),
        WSErrorCode.SESSION_DISPOSED to LocalizedMessage(
            "设备连接已关闭，请重新扫描并连接。",
            "Device connection was closed. Please scan and reconnect.",
        ),
        WSErrorCode.SESSION_LIMIT_REACHED to LocalizedMessage(
            "已达到同时连接设备数量上限，请先断开一台设备。",
            "Maximum number of connected devices reached. Please disconnect one first.",
        ),
        WSErrorCode.NOT_CONNECTED to LocalizedMessage(
            "设备尚未连接，请先连接蓝牙设备。",
            "Device is not connected. Please connect your wearable first.",
        ),
        WSErrorCode.NOT_READY to LocalizedMessage(
            "设备正在准备中，请等待连接就绪后再试。",
            "Device is still getting ready. Please wait until it is connected.",
        ),
        WSErrorCode.BLE_UNSUPPORTED to LocalizedMessage(
            "当前手机不支持低功耗蓝牙。",
            "This device does not support Bluetooth Low Energy.",
        ),
        WSErrorCode.BLE_POWERED_OFF to LocalizedMessage(
            "系统蓝牙已关闭，请先开启蓝牙后再试。",
            "Bluetooth is turned off. Please turn on Bluetooth and try again.",
        ),
        WSErrorCode.BLE_UNAUTHORIZED to LocalizedMessage(
            "缺少蓝牙或位置权限，请在系统设置中开启授权后重试。",
            "Bluetooth permission is required. Please enable it in Settings.",
        ),
        WSErrorCode.DEVICE_IN_USE to LocalizedMessage(
            "设备正忙，请稍后重试。",
            "The device is currently busy. Please try again shortly.",
        ),
        WSErrorCode.CONNECT_TIMEOUT to LocalizedMessage(
            "连接超时，请靠近设备并确认电量充足后重试。",
            "Connection timed out. Keep the device close and try again.",
        ),
        WSErrorCode.CONNECT_CANCELLED to LocalizedMessage(
            "已取消连接。",
            "Connection cancelled.",
        ),
        WSErrorCode.GATT_SETUP_FAILED to LocalizedMessage(
            "设备蓝牙通信初始化失败，请重新连接。",
            "Failed to set up device communication. Please reconnect.",
        ),
        WSErrorCode.TRANSPORT_DISCONNECTED to LocalizedMessage(
            "设备蓝牙已断开，请重新连接后再试。",
            "Bluetooth disconnected. Please reconnect your device.",
        ),
        WSErrorCode.AUTH_REJECTED to LocalizedMessage(
            "设备配对验证未通过，请按提示确认绑定或检查连接密码。",
            "Device verification failed. Please confirm pairing or check the passcode.",
        ),
        WSErrorCode.BIND_CONFIRM_TIMEOUT to LocalizedMessage(
            "等待设备端确认超时，请在设备上点击确认后重试。",
            "Timed out waiting for confirmation on the device. Please try again.",
        ),
        WSErrorCode.CONFIRMATION_REQUIRED to LocalizedMessage(
            "该操作需要二次确认后才能执行。",
            "Please confirm this action before continuing.",
        ),
        WSErrorCode.INVALID_ARGUMENT to LocalizedMessage(
            "输入内容格式有误或超出范围，请检查后重试。",
            "Invalid input value. Please check and try again.",
        ),
        WSErrorCode.FEATURE_NOT_SUPPORTED to LocalizedMessage(
            "当前设备不支持此功能。",
            "This feature is not supported by the current device.",
        ),
        WSErrorCode.SDK_NOT_IMPLEMENTED to LocalizedMessage(
            "当前版本暂不支持此功能，敬请期待后续更新。",
            "This feature is not available in the current version yet.",
        ),
        WSErrorCode.QUEUE_FULL to LocalizedMessage(
            "操作过于频繁，请稍后再试。",
            "Too many requests at once. Please try again in a moment.",
        ),
        WSErrorCode.WRITE_FAILED to LocalizedMessage(
            "指令发送失败，请靠近设备后重试。",
            "Failed to send command to the device. Keep it close and retry.",
        ),
        WSErrorCode.L1_ACK_TIMEOUT to LocalizedMessage(
            "设备响应超时，请靠近设备后重试。",
            "Device did not respond in time. Please try again.",
        ),
        WSErrorCode.DEVICE_NACK_OR_BUSY to LocalizedMessage(
            "设备当前忙碌（如充电中或运动中），请稍后重试。",
            "Device is busy (e.g. charging or in a workout). Please try again later.",
        ),
        WSErrorCode.REPLY_TIMEOUT to LocalizedMessage(
            "等待设备回应超时，请重试。",
            "Timed out waiting for device response. Please try again.",
        ),
        WSErrorCode.PROTOCOL_DECODE_ERROR to LocalizedMessage(
            "设备数据读取异常，请重试或重新连接。",
            "Could not read device data properly. Please retry or reconnect.",
        ),
        WSErrorCode.SYNC_BUSY to LocalizedMessage(
            "正在同步健康数据，请等待同步完成后再操作。",
            "Health data is currently syncing. Please wait until it finishes.",
        ),
        WSErrorCode.MEASURE_NOT_WORN to LocalizedMessage(
            "未检测到佩戴，请正确佩戴并贴合皮肤后重试。",
            "Device not detected on skin. Please wear it snugly and try again.",
        ),
        WSErrorCode.MEASURE_CANCELLED_BY_DEVICE to LocalizedMessage(
            "设备已取消本次测量。",
            "Measurement was cancelled on the device.",
        ),
        WSErrorCode.MEASURE_FAILED to LocalizedMessage(
            "本次测量未能完成，请保持静止并确认佩戴后重试。",
            "Measurement failed. Keep still, check fit, and try again.",
        ),
        WSErrorCode.MEASURE_TIMEOUT to LocalizedMessage(
            "测量超时，请保持佩戴贴合后重试。",
            "Measurement timed out. Please check fit and try again.",
        ),
        WSErrorCode.STORAGE_IO_ERROR to LocalizedMessage(
            "本地健康数据保存失败，请检查手机存储空间后重试。",
            "Failed to save local health data. Check device storage and try again.",
        ),
        WSErrorCode.COMMIT_HOOK_FAILED to LocalizedMessage(
            "本地数据保存未完成，请重新同步。",
            "Local data could not be saved. Please sync again.",
        ),
    )

    fun format(error: WSError): String = format(error.code)

    fun format(code: WSErrorCode, rawMessage: String? = null): String {
        return errorMessages[code]?.text()
            ?: DisplayLabels.t("操作未能完成，请重试或重新连接设备。", "Action could not be completed. Please retry or reconnect.")
    }

    fun formatThrowable(throwable: Throwable): String {
        return if (throwable is WSError) {
            format(throwable)
        } else {
            DisplayLabels.t("操作未能完成，请稍后重试。", "Something went wrong. Please try again.")
        }
    }
}
