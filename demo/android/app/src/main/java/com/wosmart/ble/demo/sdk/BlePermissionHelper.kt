package com.wosmart.ble.demo.sdk

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat

object BlePermissionHelper {
    fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT,
            )
        } else {
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
    }

    fun hasAll(context: Context): Boolean {
        return requiredPermissions().all { permission ->
            ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
        }
    }

    fun deniedHint(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            DisplayLabels.t(
                "需要蓝牙扫描与连接权限才能发现和连接设备。请授权；若已拒绝，请前往系统设置开启。",
                "Bluetooth scan & connect permissions are required to discover and connect devices. Please grant them in system settings.",
            )
        } else {
            DisplayLabels.t(
                "Android 11 及以下扫描蓝牙需要定位权限。请授权；若已拒绝，请前往系统设置开启。",
                "Location permission is required to scan Bluetooth devices on Android 11 and below. Please grant it in system settings.",
            )
        }
    }
}
