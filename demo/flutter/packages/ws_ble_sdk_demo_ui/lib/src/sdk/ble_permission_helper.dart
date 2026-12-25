import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class BlePermissionHelper {
  const BlePermissionHelper._();

  static List<Permission> requiredPermissions() {
    if (Platform.isIOS) {
      return const [Permission.bluetooth];
    }
    if (Platform.isAndroid) {
      return const [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ];
    }
    return const [];
  }

  static Future<bool> hasAll() async {
    final permissions = requiredPermissions();
    if (permissions.isEmpty) return true;
    for (final permission in permissions) {
      final status = await permission.status;
      if (permission == Permission.locationWhenInUse && Platform.isAndroid) {
        // Android 12+ 扫描不再强制依赖定位；未声明或已授权均可继续。
        continue;
      }
      if (!status.isGranted && !status.isLimited) return false;
    }
    if (Platform.isAndroid) {
      final scan = await Permission.bluetoothScan.status;
      final connect = await Permission.bluetoothConnect.status;
      if (scan.isGranted && connect.isGranted) return true;
      final location = await Permission.locationWhenInUse.status;
      return location.isGranted;
    }
    return true;
  }

  static Future<BlePermissionResult> request() async {
    final permissions = requiredPermissions();
    if (permissions.isEmpty) {
      return const BlePermissionResult(granted: true, permanentlyDenied: false);
    }
    final statuses = await permissions.request();
    final granted = await hasAll();
    final permanentlyDenied = statuses.values.any((status) => status.isPermanentlyDenied);
    return BlePermissionResult(granted: granted, permanentlyDenied: permanentlyDenied);
  }

  static Future<bool> openSettings() => openAppSettings();

  static String deniedHint() {
    if (Platform.isIOS) {
      return '需要蓝牙权限才能发现和连接设备。请授权；若已拒绝，请前往系统设置开启。';
    }
    return '需要蓝牙扫描与连接权限才能发现和连接设备。Android 11 及以下还需要定位权限。请授权；若已拒绝，请前往系统设置开启。';
  }
}

class BlePermissionResult {
  const BlePermissionResult({
    required this.granted,
    required this.permanentlyDenied,
  });

  final bool granted;
  final bool permanentlyDenied;
}
