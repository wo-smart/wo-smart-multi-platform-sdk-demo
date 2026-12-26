package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSDeviceCapabilities
import com.wosmart.ble.sdk.generated.WSFeatureAccess
import com.wosmart.ble.sdk.generated.WSHealthMetricCapability
import com.wosmart.ble.sdk.generated.WSMetricType

enum class FeatureAccessLevel {
    Unsupported,
    ReadOnly,
    WriteOnly,
    ReadWrite,
}

/**
 * Capability-driven UI helpers. Read-only items hide write actions;
 * write-only items hide read actions; unsupported items stay disabled.
 */
object CapabilityGate {
    fun level(access: WSFeatureAccess?): FeatureAccessLevel {
        if (access == null || !access.enabled) return FeatureAccessLevel.Unsupported
        return when {
            access.read && access.write -> FeatureAccessLevel.ReadWrite
            access.read -> FeatureAccessLevel.ReadOnly
            access.write -> FeatureAccessLevel.WriteOnly
            else -> FeatureAccessLevel.Unsupported
        }
    }

    fun canShow(access: WSFeatureAccess?): Boolean = level(access) != FeatureAccessLevel.Unsupported

    fun canRead(access: WSFeatureAccess?): Boolean {
        val current = level(access)
        return current == FeatureAccessLevel.ReadOnly || current == FeatureAccessLevel.ReadWrite
    }

    fun canWrite(access: WSFeatureAccess?): Boolean {
        val current = level(access)
        return current == FeatureAccessLevel.WriteOnly || current == FeatureAccessLevel.ReadWrite
    }

    fun label(access: WSFeatureAccess?): String = when (level(access)) {
        FeatureAccessLevel.Unsupported -> DisplayLabels.t("不支持", "Unsupported")
        FeatureAccessLevel.ReadOnly -> DisplayLabels.t("只读", "Read-Only")
        FeatureAccessLevel.WriteOnly -> DisplayLabels.t("只写", "Write-Only")
        FeatureAccessLevel.ReadWrite -> DisplayLabels.t("可读写", "Read/Write")
    }

    fun metric(capabilities: WSDeviceCapabilities?, type: WSMetricType): WSHealthMetricCapability? {
        if (capabilities == null) return null
        return when (type) {
            WSMetricType.heartRate -> capabilities.heartRate
            WSMetricType.spO2 -> capabilities.spO2
            WSMetricType.bloodPressure -> capabilities.bloodPressure
            WSMetricType.temperature -> capabilities.temperature
            WSMetricType.pressure -> capabilities.pressure
            WSMetricType.hrv -> capabilities.hrv
            WSMetricType.bloodGlucose -> capabilities.bloodGlucose
            WSMetricType.ecg -> capabilities.ecg
            WSMetricType.uricAcid -> capabilities.uricAcid
            WSMetricType.bloodLipid -> capabilities.bloodFat
            else -> null
        }
    }

    fun canSpotMeasure(capabilities: WSDeviceCapabilities?, type: WSMetricType): Boolean {
        val metric = metric(capabilities, type) ?: return false
        return metric.enabled && metric.measure
    }

    fun canAutoMeasure(capabilities: WSDeviceCapabilities?, type: WSMetricType): Boolean {
        val metric = metric(capabilities, type) ?: return false
        return metric.enabled && canShow(metric.autoMeasure)
    }
}
