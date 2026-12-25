package com.wosmart.ble.demo.sdk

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

    /** Strips NUL and ASCII control bytes (e.g. firmware trailing `\0`) for safe UI & accessibility rendering. */
    fun sanitizeText(value: String?): String? {
        if (value == null) return null
        val cleaned = value.replace(controlCharRegex, "").trim()
        return cleaned.ifEmpty { null }
    }

    fun displayText(value: String?, fallback: String = "-"): String = sanitizeText(value) ?: fallback

    fun adapter(state: WSBleAdapterState): String = when (state) {
        WSBleAdapterState.unknown -> "蓝牙状态未知"
        WSBleAdapterState.poweredOff -> "系统蓝牙已关闭"
        WSBleAdapterState.unauthorized -> "缺少蓝牙或定位权限"
        WSBleAdapterState.poweredOn -> "蓝牙已开启"
    }

    fun phase(phase: WSSessionPhase): String = when (phase) {
        WSSessionPhase.idle -> "空闲"
        WSSessionPhase.connecting -> "连接中"
        WSSessionPhase.connected -> "已连接"
        WSSessionPhase.authenticating -> "鉴权中"
        WSSessionPhase.ready -> "已就绪"
        WSSessionPhase.authRejected -> "鉴权被拒"
        WSSessionPhase.reconnecting -> "重连中"
        WSSessionPhase.disconnected -> "已断开"
        WSSessionPhase.failed -> "连接失败"
        WSSessionPhase.disposed -> "已销毁"
    }

    fun vendor(vendor: WSVendor?): String = vendor?.name?.uppercase(Locale.US) ?: "未知协议族"

    fun deviceType(type: WSDeviceType?): String = when (type) {
        WSDeviceType.watch -> "手表"
        WSDeviceType.band -> "手环"
        WSDeviceType.screenlessBand -> "无屏手环"
        WSDeviceType.ring -> "戒指"
        WSDeviceType.glasses -> "眼镜"
        WSDeviceType.unknown, null -> "未知形态"
    }

    fun charging(state: WSChargingState?): String = when (state) {
        WSChargingState.charging -> "充电中"
        WSChargingState.full -> "已充满"
        WSChargingState.notCharging -> "未充电"
        WSChargingState.unknown, null -> "充电状态未知"
    }

    fun authAction(action: WSAuthAction): String = when (action) {
        WSAuthAction.none -> "无需额外操作"
        WSAuthAction.confirmForceBind -> "需要确认强制绑定"
        WSAuthAction.inputPassword -> "需要输入设备密码"
        WSAuthAction.confirmOnDevice -> "需要在设备上确认绑定"
    }

    fun metric(type: WSMetricType): String = when (type) {
        WSMetricType.heartRate -> "心率"
        WSMetricType.spO2 -> "血氧"
        WSMetricType.bloodPressure -> "血压"
        WSMetricType.bloodGlucose -> "血糖"
        WSMetricType.temperature -> "体温"
        WSMetricType.pressure -> "压力"
        WSMetricType.hrv -> "HRV"
        WSMetricType.ecg -> "心电"
        WSMetricType.uricAcid -> "尿酸"
        WSMetricType.bloodLipid -> "血脂"
        else -> type.name
    }

    fun language(language: WSLanguage): String = when (language) {
        WSLanguage.zhHans -> "简体中文"
        WSLanguage.zhHant -> "繁体中文"
        WSLanguage.en -> "英语"
        WSLanguage.ja -> "日语"
        WSLanguage.ko -> "韩语"
        else -> language.name
    }

    fun channel(channel: WSAppChannel): String = when (channel) {
        WSAppChannel.phoneCall -> "来电"
        WSAppChannel.sms -> "短信"
        WSAppChannel.wechat -> "微信"
        WSAppChannel.qq -> "QQ"
        WSAppChannel.other -> "其他"
        else -> channel.name
    }

    fun sport(type: WSSportType): String = when (type) {
        WSSportType.walking -> "散步"
        WSSportType.running -> "跑步"
        WSSportType.cycling -> "骑行"
        WSSportType.indoorRunning -> "室内跑步"
        WSSportType.indoorWalking -> "室内步行"
        else -> type.name
    }

    fun sportRun(state: WSSportRunState): String = when (state) {
        WSSportRunState.idle -> "空闲"
        WSSportRunState.running -> "运动中"
        WSSportRunState.paused -> "已暂停"
        WSSportRunState.ended -> "已结束"
    }

    fun timeSec(sec: Long): String = dateTime.format(Date(sec * 1000))
}
