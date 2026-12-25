package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSFeatureAccess
import com.wosmart.ble.sdk.generated.WSHealthMetricCapability
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CapabilityGateTest {
    @Test
    fun unsupportedWhenDisabled() {
        val access = WSFeatureAccess(enabled = false, read = true, write = true)
        assertEquals(FeatureAccessLevel.Unsupported, CapabilityGate.level(access))
        assertFalse(CapabilityGate.canRead(access))
        assertFalse(CapabilityGate.canWrite(access))
        assertEquals("不支持", CapabilityGate.label(access))
    }

    @Test
    fun writeOnlyHidesRead() {
        val access = WSFeatureAccess(enabled = true, read = false, write = true)
        assertEquals(FeatureAccessLevel.WriteOnly, CapabilityGate.level(access))
        assertFalse(CapabilityGate.canRead(access))
        assertTrue(CapabilityGate.canWrite(access))
        assertEquals("只写", CapabilityGate.label(access))
    }

    @Test
    fun readOnlyHidesWrite() {
        val access = WSFeatureAccess(enabled = true, read = true, write = false)
        assertEquals(FeatureAccessLevel.ReadOnly, CapabilityGate.level(access))
        assertTrue(CapabilityGate.canRead(access))
        assertFalse(CapabilityGate.canWrite(access))
    }

    @Test
    fun spotMeasureRequiresEnabledAndMeasure() {
        val metric = WSHealthMetricCapability(
            enabled = true,
            measure = true,
            autoMeasure = WSFeatureAccess(enabled = true, read = true, write = true),
            highAlert = WSFeatureAccess(),
            lowAlert = WSFeatureAccess(),
            privateMode = false,
        )
        assertTrue(metric.enabled && metric.measure)
        val disabled = metric.copy(measure = false)
        assertFalse(disabled.measure)
        assertTrue(CapabilityGate.canShow(metric.autoMeasure))
    }
}
