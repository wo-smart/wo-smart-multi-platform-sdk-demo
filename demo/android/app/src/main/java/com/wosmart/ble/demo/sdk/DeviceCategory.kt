package com.wosmart.ble.demo.sdk

import androidx.annotation.DrawableRes
import com.wosmart.ble.demo.R
import com.wosmart.ble.sdk.generated.WSDeviceType

/**
 * Demo V2 4 大独立设备品类（与 spec/DEMO_SPEC.md 对齐，无通用兜底卡片）。
 */
enum class DeviceCategory(
    @DrawableRes val imageRes: Int,
    val emoji: String,
) {
    Watch(R.drawable.ic_device_cat_watch, "⌚"),
    Ring(R.drawable.ic_device_cat_ring, "💍"),
    ScreenlessBand(R.drawable.ic_device_cat_screenless_band, "〰️"),
    Glasses(R.drawable.ic_device_cat_glasses, "🕶️");

    fun title(): String = when (this) {
        Watch -> DisplayLabels.t("智能手表", "Smart Watch")
        Ring -> DisplayLabels.t("智能戒指", "Smart Ring")
        ScreenlessBand -> DisplayLabels.t("无屏手环", "Screenless Band")
        Glasses -> DisplayLabels.t("智能眼镜", "Smart Glasses")
    }

    fun shortTitle(): String = when (this) {
        Watch -> DisplayLabels.t("手表", "Watch")
        Ring -> DisplayLabels.t("戒指", "Ring")
        ScreenlessBand -> DisplayLabels.t("手环", "Band")
        Glasses -> DisplayLabels.t("眼镜", "Glasses")
    }

    fun subtitle(): String = when (this) {
        Watch -> DisplayLabels.t("手表与带屏手环 · 支持同品类多设备", "Watch & Band · Multi-device")
        Ring -> DisplayLabels.t("无感睡眠与 HRV 监测", "Sleep & HRV")
        ScreenlessBand -> DisplayLabels.t("24h 连续体能追踪", "24h Tracking")
        Glasses -> DisplayLabels.t("音频 / AI 语音流 / UV 传感", "Audio / AI Voice / UV")
    }

    companion object {
        fun fromDeviceType(type: WSDeviceType?): DeviceCategory = when (type) {
            WSDeviceType.ring -> Ring
            WSDeviceType.screenlessBand -> ScreenlessBand
            WSDeviceType.glasses -> Glasses
            WSDeviceType.watch, WSDeviceType.band, WSDeviceType.unknown, null -> Watch
        }
    }
}
