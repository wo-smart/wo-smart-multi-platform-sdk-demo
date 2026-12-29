package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSDeviceCapabilities
import com.wosmart.ble.sdk.generated.WSDeviceType
import com.wosmart.ble.sdk.generated.WSFeatureAccess
import com.wosmart.ble.sdk.generated.WSHealthMetricCapability
import com.wosmart.ble.sdk.generated.WSVendor

/**
 * CM (MoYoung / MY) 智能戒指预设功能配置（对应服务端 moy JSON 配置）。
 *
 * CM 协议设备无设备级能力位图，连接成功后若设备为指定型号的 CM 戒指，
 * 调用 `session.overrideCapabilities(...)` 注入准确能力矩阵。
 */
object CmRingCapabilities {

    private fun rw(enabled: Boolean): WSFeatureAccess =
        WSFeatureAccess(enabled = enabled, read = enabled, write = enabled)

    private fun writeOnly(enabled: Boolean): WSFeatureAccess =
        WSFeatureAccess(enabled = enabled, read = false, write = enabled)

    private fun disabledMetric(): WSHealthMetricCapability = WSHealthMetricCapability()

    private fun buildM06ProOrM10(): WSDeviceCapabilities = WSDeviceCapabilities(
        heartRate = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(true),
            highAlert = writeOnly(true),
            lowAlert = rw(false),
        ),
        spO2 = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(true),
        ),
        bloodPressure = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(false),
        ),
        temperature = disabledMetric(),
        pressure = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(false),
        ),
        hrv = WSHealthMetricCapability(
            enabled = true,
            measure = false,
            autoMeasure = rw(true),
        ),
        bloodGlucose = disabledMetric(),
        ecg = disabledMetric(),
        uricAcid = disabledMetric(),
        bloodFat = disabledMetric(),
        step = true,
        sleep = true,
        allDayHeartRate = true,
        sport = true,
        controlDeviceSport = true,
        sedentaryReminder = writeOnly(true),
        alarm = rw(false),
        maxAlarms = 0,
        femaleHealth = rw(true),
        reset = true,
        notifications = false,
        findDevice = false,
        camera = true,
    )

    private fun buildB25(): WSDeviceCapabilities = WSDeviceCapabilities(
        heartRate = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(true),
            highAlert = writeOnly(true),
            lowAlert = rw(false),
        ),
        spO2 = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(false),
        ),
        bloodPressure = disabledMetric(),
        temperature = disabledMetric(),
        pressure = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = rw(false),
        ),
        hrv = WSHealthMetricCapability(
            enabled = true,
            measure = false,
            autoMeasure = rw(true),
        ),
        bloodGlucose = disabledMetric(),
        ecg = disabledMetric(),
        uricAcid = disabledMetric(),
        bloodFat = disabledMetric(),
        step = true,
        sleep = true,
        allDayHeartRate = true,
        sport = true,
        controlDeviceSport = true,
        sedentaryReminder = writeOnly(true),
        alarm = rw(true),
        maxAlarms = 3,
        femaleHealth = rw(true),
        reset = true,
        notifications = true,
        findDevice = true,
        camera = true,
    )

    /**
     * 若为指定型号（M06 Pro / B25 / M10）的 CM 戒指，返回待注入的 [WSDeviceCapabilities]，否则返回 null。
     */
    fun resolveOverride(
        vendor: WSVendor?,
        deviceType: WSDeviceType?,
        deviceName: String?,
    ): WSDeviceCapabilities? {
        if (vendor != WSVendor.cm) return null
        if (deviceType != null && deviceType != WSDeviceType.ring && deviceType != WSDeviceType.unknown) return null
        val normalized = deviceName
            ?.trim()
            ?.lowercase()
            ?.replace('_', ' ')
            ?.replace(Regex("\\s+"), " ")
            ?: return null
        return when {
            normalized == "m06 pro" || normalized.startsWith("m06 pro ") -> buildM06ProOrM10()
            normalized == "m10" || normalized.startsWith("m10 ") -> buildM06ProOrM10()
            normalized == "b25" || normalized.startsWith("b25 ") -> buildB25()
            else -> null
        }
    }
}
