package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSError
import com.wosmart.ble.sdk.generated.WSErrorCode
import org.junit.Assert.assertTrue
import org.junit.Test

class WSErrorFormatterTest {
    @Test
    fun mapsMeasureNotWorn() {
        val text = WSErrorFormatter.format(error(WSErrorCode.MEASURE_NOT_WORN, "not worn"))
        assertTrue(text.contains("未检测到佩戴"))
        assertTrue(text.contains("MEASURE_NOT_WORN") || text.contains("4011"))
    }

    @Test
    fun mapsNotReady() {
        val text = WSErrorFormatter.format(WSErrorCode.NOT_READY)
        assertTrue(text.contains("尚未就绪"))
    }

    @Test
    fun mapsFeatureNotSupported() {
        val text = WSErrorFormatter.format(WSErrorCode.FEATURE_NOT_SUPPORTED)
        assertTrue(text.contains("不支持"))
    }

    @Test
    fun mapsTimeoutFamily() {
        val connect = WSErrorFormatter.format(WSErrorCode.CONNECT_TIMEOUT)
        val reply = WSErrorFormatter.format(WSErrorCode.REPLY_TIMEOUT)
        val measure = WSErrorFormatter.format(WSErrorCode.MEASURE_TIMEOUT)
        assertTrue(connect.contains("超时"))
        assertTrue(reply.contains("超时"))
        assertTrue(measure.contains("超时"))
    }

    @Test
    fun mapsBluetoothOff() {
        val text = WSErrorFormatter.format(WSErrorCode.BLE_POWERED_OFF)
        assertTrue(text.contains("蓝牙已关闭") || text.contains("打开蓝牙"))
    }

    @Test
    fun formatThrowableUsesWsError() {
        val text = WSErrorFormatter.formatThrowable(error(WSErrorCode.SYNC_BUSY, "busy"))
        assertTrue(text.contains("同步"))
    }

    private fun error(code: WSErrorCode, message: String): WSError {
        return WSError(code, message, code.retryable, null, null, null, null)
    }
}
