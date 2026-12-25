package com.wosmart.ble.demo

import com.wosmart.ble.sdk.generated.WSDeviceType
import com.wosmart.ble.sdk.generated.WSScanDevice
import com.wosmart.ble.sdk.generated.WSVendor
import org.junit.Assert.assertEquals
import org.junit.Test

class ScanOrderTest {
    private fun dev(id: String, rssi: Int) = WSScanDevice(
        deviceId = id,
        mac = id,
        name = id,
        rssi = rssi,
        vendor = WSVendor.jw,
        deviceType = WSDeviceType.watch,
    )

    @Test
    fun existingOrderStaysStableWhileUpdatingRssiAndAppendingNewDevices() {
        val initial = DemoViewModel.mergeStableScanDevices(
            emptyList(),
            listOf(dev("A", -70), dev("B", -50)),
        )
        assertEquals(listOf("B", "A"), initial.map { it.deviceId })

        // Even if A suddenly gets stronger RSSI than B, order must stay [B, A] and C appends at end
        val updated = DemoViewModel.mergeStableScanDevices(
            initial,
            listOf(dev("A", -40), dev("B", -85), dev("C", -30)),
        )
        assertEquals(listOf("B", "A", "C"), updated.map { it.deviceId })
        assertEquals(-85, updated[0].rssi)
        assertEquals(-40, updated[1].rssi)
        assertEquals(-30, updated[2].rssi)
    }

    @Test
    fun sanitizeDisplayTextStripsNullAndControlBytes() {
        assertEquals("ET572", com.wosmart.ble.demo.sdk.DisplayLabels.sanitizeText("ET572\u0000\u0000"))
        assertEquals("0.18.6.0", com.wosmart.ble.demo.sdk.DisplayLabels.displayText(" 0.18.6.0\u0000\u0007 "))
        assertEquals("-", com.wosmart.ble.demo.sdk.DisplayLabels.displayText("\u0000  \u0001"))
    }
}
