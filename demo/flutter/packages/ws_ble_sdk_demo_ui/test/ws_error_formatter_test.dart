import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/ws_error_formatter.dart';

void main() {
  test('maps all 33 WSErrorCode values', () {
    expect(WSErrorCode.values.length, 33);
    for (final code in WSErrorCode.values) {
      final text = WSErrorFormatter.formatCode(code);
      expect(text, contains(code.codeName));
      expect(text, contains('${code.code}'));
      expect(text.length, greaterThan(12));
    }
  });

  test('maps MEASURE_NOT_WORN / NOT_READY / FEATURE_NOT_SUPPORTED', () {
    expect(WSErrorFormatter.formatCode(WSErrorCode.MEASURE_NOT_WORN), contains('未检测到佩戴'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.NOT_READY), contains('尚未就绪'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.FEATURE_NOT_SUPPORTED), contains('不支持'));
  });

  test('maps timeout family and bluetooth off', () {
    expect(WSErrorFormatter.formatCode(WSErrorCode.CONNECT_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.REPLY_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.MEASURE_TIMEOUT), contains('超时'));
    expect(WSErrorFormatter.formatCode(WSErrorCode.BLE_POWERED_OFF), contains('蓝牙已关闭'));
  });

  test('formatObject uses WSError', () {
    final text = WSErrorFormatter.formatObject(WSError(WSErrorCode.SYNC_BUSY, 'busy'));
    expect(text, contains('同步'));
  });
}
