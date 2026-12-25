import 'package:ws_ble_sdk/ws_ble_sdk.dart';

/// 将全部 33 个公开 [WSErrorCode] 映射为可读中文提示。
class WSErrorFormatter {
  const WSErrorFormatter._();

  static String format(WSError error) => formatCode(error.code, error.message);

  static String formatCode(WSErrorCode code, [String? rawMessage]) {
    final hint = switch (code) {
      WSErrorCode.NOT_INITIALIZED => 'SDK 尚未初始化，请重新进入应用后再试。',
      WSErrorCode.CLIENT_DISPOSED => '客户端已销毁，请重启应用。',
      WSErrorCode.SESSION_DISPOSED => '设备会话已关闭，请重新扫描并连接。',
      WSErrorCode.SESSION_LIMIT_REACHED => '已达到同时连接设备数上限，请先断开一台设备。',
      WSErrorCode.NOT_CONNECTED => '设备尚未建立蓝牙连接，请先连接设备。',
      WSErrorCode.NOT_READY => '设备已连接但尚未就绪，请检查鉴权状态或等待重连完成。',
      WSErrorCode.BLE_UNSUPPORTED => '当前设备不支持低功耗蓝牙。',
      WSErrorCode.BLE_POWERED_OFF => '系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。',
      WSErrorCode.BLE_UNAUTHORIZED => '缺少蓝牙或定位权限，请在系统设置中授权后重试。',
      WSErrorCode.DEVICE_IN_USE => '设备正被其他任务占用，请稍后重试。',
      WSErrorCode.CONNECT_TIMEOUT => '连接超时，请靠近设备后重试。',
      WSErrorCode.CONNECT_CANCELLED => '连接已取消。',
      WSErrorCode.GATT_SETUP_FAILED => '设备蓝牙服务初始化失败，请重新连接。',
      WSErrorCode.TRANSPORT_DISCONNECTED => '蓝牙链路已断开，请重新连接设备。',
      WSErrorCode.AUTH_REJECTED => '设备鉴权被拒绝，请按提示完成绑定或输入密码。',
      WSErrorCode.BIND_CONFIRM_TIMEOUT => '等待设备端确认绑定超时，请在设备上确认后重试。',
      WSErrorCode.CONFIRMATION_REQUIRED => '该操作为高危操作，需要二次确认后才能执行。',
      WSErrorCode.INVALID_ARGUMENT => '参数不合法，请检查输入后重试。',
      WSErrorCode.FEATURE_NOT_SUPPORTED => '当前设备不支持该功能。',
      WSErrorCode.SDK_NOT_IMPLEMENTED => '当前 SDK 版本尚未交付该能力。',
      WSErrorCode.QUEUE_FULL => '指令队列已满，请稍后重试。',
      WSErrorCode.WRITE_FAILED => '向设备写入失败，请靠近设备后重试。',
      WSErrorCode.L1_ACK_TIMEOUT => '等待设备确认超时，请重试。',
      WSErrorCode.DEVICE_NACK_OR_BUSY => '设备忙碌或拒绝执行（例如充电中、运动中），请稍后重试。',
      WSErrorCode.REPLY_TIMEOUT => '等待设备应答超时，请重试。',
      WSErrorCode.PROTOCOL_DECODE_ERROR => '设备应答解析失败，请重试或重新连接。',
      WSErrorCode.SYNC_BUSY => '正在同步健康数据，请等待同步完成后再操作。',
      WSErrorCode.MEASURE_NOT_WORN => '未检测到佩戴，请正确佩戴设备并贴合皮肤后重试。',
      WSErrorCode.MEASURE_CANCELLED_BY_DEVICE => '设备已取消本次测量。',
      WSErrorCode.MEASURE_FAILED => '本次测量失败，请保持静止并确认佩戴后重试。',
      WSErrorCode.MEASURE_TIMEOUT => '测量超时，请重试。',
      WSErrorCode.STORAGE_IO_ERROR => '本地健康数据读写失败，同步游标未推进。',
      WSErrorCode.COMMIT_HOOK_FAILED => '落盘确认失败，同步游标未推进，请重试同步。',
    };
    final detail = rawMessage?.trim();
    if (detail == null || detail.isEmpty || detail == hint) {
      return '[${code.code} ${code.codeName}] $hint';
    }
    return '[${code.code} ${code.codeName}] $hint（$detail）';
  }

  static String formatObject(Object error) {
    if (error is WSError) return format(error);
    final message = error.toString().trim();
    return message.isEmpty ? '发生未知错误' : message;
  }
}
