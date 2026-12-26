package com.wosmart.ble.demo

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.wosmart.ble.demo.sdk.BlePermissionHelper
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.DemoApp

class MainActivity : ComponentActivity() {
    private val viewModel: DemoViewModel by viewModels()
    private var showPermissionGuide by mutableStateOf(false)

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions(),
    ) { result ->
        val granted = result.values.all { it }
        viewModel.onPermissionsResult(granted)
        showPermissionGuide = !granted
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!BlePermissionHelper.hasAll(this)) {
            permissionLauncher.launch(BlePermissionHelper.requiredPermissions())
        } else {
            viewModel.onPermissionsResult(true)
        }
        setContent {
            val state by viewModel.ui.collectAsStateWithLifecycle()
            DemoApp(
                vm = viewModel,
                onRequestPermission = {
                    permissionLauncher.launch(BlePermissionHelper.requiredPermissions())
                },
            )
            if (showPermissionGuide || state.permissionDenied) {
                AlertDialog(
                    onDismissRequest = { dismissPermissionGuide() },
                    title = { Text(DisplayLabels.t("需要蓝牙权限", "Bluetooth Permission Required")) },
                    text = { Text(BlePermissionHelper.deniedHint()) },
                    confirmButton = {
                        TextButton(onClick = {
                            dismissPermissionGuide()
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.fromParts("package", packageName, null),
                                ),
                            )
                        }) { Text(DisplayLabels.t("前往设置", "Open Settings")) }
                    },
                    dismissButton = {
                        TextButton(onClick = { dismissPermissionGuide() }) { Text(DisplayLabels.t("稍后", "Later")) }
                    },
                )
            }
        }
    }

    private fun dismissPermissionGuide() {
        showPermissionGuide = false
        viewModel.dismissPermissionGuide()
    }
}
