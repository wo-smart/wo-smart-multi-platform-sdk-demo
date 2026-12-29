package com.wosmart.ble.demo.sdk

import androidx.annotation.DrawableRes
import com.wosmart.ble.demo.R
import com.wosmart.ble.sdk.generated.WSDeviceType

/**
 * Demo V2 3 大独立设备品类（与 spec/DEMO_SPEC.md 对齐，无通用兜底卡片）。
 */
enum class DeviceCategory(
    @DrawableRes val imageRes: Int,
    @DrawableRes val singleImageRes: Int,
    val emoji: String,
) {
    Watch(R.drawable.ic_device_cat_watch, R.drawable.ic_device_single_watch, "⌚"),
    Ring(R.drawable.ic_device_cat_ring, R.drawable.ic_device_single_ring, "💍"),
    ScreenlessBand(R.drawable.ic_device_cat_screenless_band, R.drawable.ic_device_single_screenless_band, "〰️");

    fun title(): String = when (this) {
        Watch -> DisplayLabels.t("智能手表", "Smart Watch")
        Ring -> DisplayLabels.t("智能戒指", "Smart Ring")
        ScreenlessBand -> DisplayLabels.t("无屏手环", "Screenless Band")
    }

    fun shortTitle(): String = when (this) {
        Watch -> DisplayLabels.t("手表", "Watch")
        Ring -> DisplayLabels.t("戒指", "Ring")
        ScreenlessBand -> DisplayLabels.t("手环", "Band")
    }

    fun subtitle(): String = when (this) {
        Watch -> DisplayLabels.t("手表与带屏手环 · 支持同品类多设备", "Watch & Band · Multi-device")
        Ring -> DisplayLabels.t("无感睡眠与 HRV 监测", "Sleep & HRV")
        ScreenlessBand -> DisplayLabels.t("24h 连续体能追踪", "24h Tracking")
    }

    companion object {
        fun fromDeviceType(type: WSDeviceType?): DeviceCategory = when (type) {
            WSDeviceType.ring -> Ring
            WSDeviceType.screenlessBand -> ScreenlessBand
            WSDeviceType.watch, WSDeviceType.band, WSDeviceType.glasses, WSDeviceType.unknown, null -> Watch
        }
    }
}
