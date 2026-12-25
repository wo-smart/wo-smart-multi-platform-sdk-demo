package com.wosmart.ble.demo.sdk

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.wosmart.ble.sdk.generated.WSAppChannel
import com.wosmart.ble.sdk.generated.WSAuthAction
import com.wosmart.ble.sdk.generated.WSBleAdapterState
import com.wosmart.ble.sdk.generated.WSChargingState
import com.wosmart.ble.sdk.generated.WSDeviceType
import com.wosmart.ble.sdk.generated.WSLanguage
import com.wosmart.ble.sdk.generated.WSMetricType
import com.wosmart.ble.sdk.generated.WSSessionPhase
import com.wosmart.ble.sdk.generated.WSSportRunState
import com.wosmart.ble.sdk.generated.WSSportType
import com.wosmart.ble.sdk.generated.WSVendor
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object DisplayLabels {
    private val dateTime = SimpleDateFormat("MM-dd HH:mm:ss", Locale.CHINA)
    private val controlCharRegex = Regex("[\\u0000-\\u001F\\u007F]")

    var isEnglish: Boolean by mutableStateOf(false)

    fun t(zh: String, en: String): String = if (isEnglish) en else zh

    /** Strips NUL and ASCII control bytes (e.g. firmware trailing `\0`) for safe UI & accessibility rendering. */
    fun sanitizeText(value: String?): String? {
        if (value == null) return null
        val cleaned = value.replace(controlCharRegex, "").trim()
        return cleaned.ifEmpty { null }
    }

    fun displayText(value: String?, fallback: String = "-"): String = sanitizeText(value) ?: fallback

    fun adapter(state: WSBleAdapterState): String = when (state) {
        WSBleAdapterState.unknown -> t("蓝牙状态未知", "Bluetooth Unknown")
        WSBleAdapterState.poweredOff -> t("系统蓝牙已关闭", "Bluetooth Off")
        WSBleAdapterState.unauthorized -> t("缺少蓝牙或定位权限", "Permission Required")
        WSBleAdapterState.poweredOn -> t("蓝牙已开启", "Bluetooth On")
    }

    fun phase(phase: WSSessionPhase): String = when (phase) {
        WSSessionPhase.idle -> t("空闲", "Idle")
        WSSessionPhase.connecting -> t("连接中", "Connecting")
        WSSessionPhase.connected -> t("已连接", "Connected")
        WSSessionPhase.authenticating -> t("鉴权中", "Authenticating")
        WSSessionPhase.ready -> t("已就绪", "Ready")
        WSSessionPhase.authRejected -> t("鉴权被拒", "Auth Rejected")
        WSSessionPhase.reconnecting -> t("重连中", "Reconnecting")
        WSSessionPhase.disconnected -> t("已断开", "Disconnected")
        WSSessionPhase.failed -> t("连接失败", "Failed")
        WSSessionPhase.disposed -> t("已销毁", "Disposed")
    }

    fun vendor(vendor: WSVendor?): String = vendor?.name?.uppercase(Locale.US) ?: t("未知协议族", "Unknown")

    fun deviceType(type: WSDeviceType?): String = when (type) {
        WSDeviceType.watch -> t("手表", "Watch")
        WSDeviceType.band -> t("手环", "Band")
        WSDeviceType.screenlessBand -> t("无屏手环", "Screenless Band")
        WSDeviceType.ring -> t("戒指", "Ring")
        WSDeviceType.glasses -> t("眼镜", "Glasses")
        WSDeviceType.unknown, null -> t("未知形态", "Wearable")
    }

    fun charging(state: WSChargingState?): String = when (state) {
        WSChargingState.charging -> t("充电中", "Charging")
        WSChargingState.full -> t("已充满", "Full")
        WSChargingState.notCharging -> t("未充电", "Not Charging")
        WSChargingState.unknown, null -> t("充电状态未知", "Unknown")
    }

    fun authAction(action: WSAuthAction): String = when (action) {
        WSAuthAction.none -> t("无需额外操作", "None")
        WSAuthAction.confirmForceBind -> t("需要确认强制绑定", "Confirm Force Bind")
        WSAuthAction.inputPassword -> t("需要输入设备密码", "Input Password")
        WSAuthAction.confirmOnDevice -> t("需要在设备上确认绑定", "Confirm on Device")
    }

    fun metric(type: WSMetricType): String = when (type) {
        WSMetricType.heartRate -> t("心率", "Heart Rate")
        WSMetricType.spO2 -> t("血氧", "SpO2")
        WSMetricType.bloodPressure -> t("血压", "Blood Pressure")
        WSMetricType.bloodGlucose -> t("血糖", "Glucose")
        WSMetricType.temperature -> t("体温", "Temp")
        WSMetricType.pressure -> t("压力", "Stress")
        WSMetricType.hrv -> "HRV"
        WSMetricType.ecg -> t("心电", "ECG")
        WSMetricType.uricAcid -> t("尿酸", "Uric Acid")
        WSMetricType.bloodLipid -> t("血脂", "Blood Lipid")
        else -> type.name
    }

    fun language(language: WSLanguage): String = when (language) {
        WSLanguage.zhHans -> t("简体中文", "Chinese (Simplified)")
        WSLanguage.zhHant -> t("繁体中文", "Chinese (Traditional)")
        WSLanguage.en -> t("英语", "English")
        WSLanguage.ja -> t("日语", "Japanese")
        WSLanguage.ko -> t("韩语", "Korean")
        else -> language.name
    }

    fun channel(channel: WSAppChannel): String = when (channel) {
        WSAppChannel.phoneCall -> t("来电", "Phone Call")
        WSAppChannel.sms -> t("短信", "SMS")
        WSAppChannel.wechat -> t("微信", "WeChat")
        WSAppChannel.qq -> "QQ"
        WSAppChannel.other -> t("其他", "Other")
        else -> channel.name
    }

    fun sport(type: WSSportType): String =
        SportNames.resolve(type.code, isEnglish)
            ?: type.name.replace(Regex("([a-z])([A-Z])"), "$1 $2").replaceFirstChar { it.uppercase() }

    fun sportRun(state: WSSportRunState): String = when (state) {
        WSSportRunState.idle -> t("空闲", "Idle")
        WSSportRunState.running -> t("运动中", "Running")
        WSSportRunState.paused -> t("已暂停", "Paused")
        WSSportRunState.ended -> t("已结束", "Ended")
    }

    fun timeSec(sec: Long): String = dateTime.format(Date(sec * 1000))
}
