package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSError
import com.wosmart.ble.sdk.generated.WSErrorCode
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WSErrorFormatterTest {
    @After
    fun tearDown() {
        DisplayLabels.isEnglish = false
    }

    @Test
    fun mapsAllErrorCodesInBothLanguagesWithoutDeveloperJargon() {
        assertEquals(33, WSErrorCode.entries.size)
        assertEquals(WSErrorCode.entries.size, WSErrorFormatter.errorMessages.size)
        for (code in WSErrorCode.entries) {
            DisplayLabels.isEnglish = false
            val zh = WSErrorFormatter.format(code, "internal raw error")
            assertTrue(zh.isNotBlank())
            assertFalse("Chinese message should not expose SDK: $zh", zh.contains("SDK"))
            assertFalse("Chinese message should not expose codeName: $zh", zh.contains(code.codeName))
            assertFalse("Should not leak rawMessage: $zh", zh.contains("internal raw error"))

            DisplayLabels.isEnglish = true
            val en = WSErrorFormatter.format(code, "internal raw error")
            assertTrue(en.isNotBlank())
            assertFalse("English message should not expose SDK: $en", en.contains("SDK"))
            assertFalse("English message should not expose codeName: $en", en.contains(code.codeName))
            assertFalse("Should not leak rawMessage: $en", en.contains("internal raw error"))
        }
    }

    @Test
    fun mapsMeasureNotWornNotReadyAndUnsupported() {
        DisplayLabels.isEnglish = false
        assertTrue(WSErrorFormatter.format(WSErrorCode.MEASURE_NOT_WORN).contains("未检测到佩戴"))
        assertTrue(WSErrorFormatter.format(WSErrorCode.NOT_READY).contains("准备中"))
        assertTrue(WSErrorFormatter.format(WSErrorCode.FEATURE_NOT_SUPPORTED).contains("不支持"))
    }

    @Test
    fun mapsTimeoutFamilyAndBluetoothOff() {
        DisplayLabels.isEnglish = false
        assertTrue(WSErrorFormatter.format(WSErrorCode.CONNECT_TIMEOUT).contains("超时"))
        assertTrue(WSErrorFormatter.format(WSErrorCode.REPLY_TIMEOUT).contains("超时"))
        assertTrue(WSErrorFormatter.format(WSErrorCode.MEASURE_TIMEOUT).contains("超时"))
        assertTrue(WSErrorFormatter.format(WSErrorCode.BLE_POWERED_OFF).contains("蓝牙已关闭"))
    }

    @Test
    fun formatThrowableUsesWSErrorWithoutLeakingRawMessage() {
        DisplayLabels.isEnglish = false
        val text = WSErrorFormatter.formatThrowable(WSError(WSErrorCode.SYNC_BUSY, "sync_busy_internal"))
        assertTrue(text.contains("同步"))
        assertFalse(text.contains("sync_busy_internal"))
    }
}
