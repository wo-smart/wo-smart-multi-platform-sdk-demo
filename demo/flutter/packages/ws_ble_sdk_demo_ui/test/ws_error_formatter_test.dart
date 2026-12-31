import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/display_labels.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/ws_error_formatter.dart';

void main() {
  tearDown(() {
    DisplayLabels.isEnglish = false;
  });

  test('maps all 33 WSErrorCode values in both languages without developer jargon', () {
    expect(WSErrorCode.values.length, 33);
    expect(WSErrorFormatter.errorMessages.length, WSErrorCode.values.length);
    for (final code in WSErrorCode.values) {
      DisplayLabels.isEnglish = false;
      final zh = WSErrorFormatter.formatCode(code, 'internal raw error');
      expect(zh.isNotEmpty, isTrue);
      expect(zh.contains('SDK'), isFalse);
      expect(zh.contains(code.codeName), isFalse);
      expect(zh.contains('internal raw error'), isFalse);

      DisplayLabels.isEnglish = true;
      final en = WSErrorFormatter.formatCode(code, 'internal raw error');
      expect(en.isNotEmpty, isTrue);
      expect(en.contains('SDK'), isFalse);
      expect(en.contains(code.codeName), isFalse);
      expect(en.contains('internal raw error'), isFalse);
    }
  });

  test('maps MEASURE_NOT_WORN / NOT_READY / FEATURE_NOT_SUPPORTED', () {
    DisplayLabels.isEnglish = false;
    expect(WSErrorFormatter.formatCode(WSErrorCode.MEASURE_NOT_WORN), contains('未检测到佩戴'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.NOT_READY), contains('准备中'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.FEATURE_NOT_SUPPORTED), contains('不支持'));
  });

  test('maps timeout family and bluetooth off', () {
    DisplayLabels.isEnglish = false;
    expect(WSErrorFormatter.formatCode(WSErrorCode.CONNECT_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.REPLY_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.MEASURE_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.BLE_POWERED_OFF), contains('蓝牙已关闭'));
  });

  test('formatObject uses WSError without leaking raw message', () {
    DisplayLabels.isEnglish = false;
    final text = WSErrorFormatter.formatObject(WSError(WSErrorCode.SYNC_BUSY, 'sync_busy_internal'));
    expect(text, contains('同步'));
    expect(text.contains('sync_busy_internal'), isFalse);
  });
}
