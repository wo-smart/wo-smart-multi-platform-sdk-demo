package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSDeviceType
import com.wosmart.ble.sdk.generated.WSVendor
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CmRingCapabilitiesTest {

    @Test
    fun m06ProMatchesMoyJson() {
        val caps = CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.ring, "M06 Pro")
        assertNotNull(caps)
        caps!!
        assertTrue(caps.heartRate.measure)
        assertTrue(caps.spO2.measure)
        assertTrue(caps.bloodPressure.measure)
        assertTrue(caps.pressure.measure)
        assertTrue(caps.hrv.enabled)
        assertFalse(caps.temperature.enabled)
        assertFalse(caps.alarm.enabled)
        assertFalse(caps.findDevice)
        assertTrue(caps.camera)
        assertFalse(caps.notifications)
    }

    @Test
    fun b25MatchesMoyJson() {
        val caps = CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.ring, "B25")
        assertNotNull(caps)
        caps!!
        assertTrue(caps.heartRate.measure)
        assertTrue(caps.spO2.measure)
        assertFalse(caps.spO2.autoMeasure.enabled)
        assertFalse(caps.bloodPressure.enabled)
        assertTrue(caps.alarm.enabled)
        assertTrue(caps.alarm.read)
        assertTrue(caps.alarm.write)
        assertTrue(caps.findDevice)
        assertTrue(caps.notifications)
    }

    @Test
    fun m10MatchesMoyJsonAndIgnoresOtherVendorsOrWatches() {
        val m10 = CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.ring, "M10")
        assertNotNull(m10)
        assertFalse(m10!!.alarm.enabled)
        assertTrue(m10.bloodPressure.measure)

        assertNull(CmRingCapabilities.resolveOverride(WSVendor.jw, WSDeviceType.ring, "M06 Pro"))
        assertNull(CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.watch, "M06 Pro"))
        assertNull(CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.ring, "Z212"))
    }
}
