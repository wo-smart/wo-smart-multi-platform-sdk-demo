import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/controller/demo_controller.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/display_labels.dart';

WSScanDevice _dev(String id, int rssi) => WSScanDevice(
      deviceId: id,
      mac: id,
      name: id,
      rssi: rssi,
      vendor: WSVendor.jw,
      deviceType: WSDeviceType.watch,
    );

void main() {
  test('mergeStableScanDevices preserves existing order while updating RSSI and appending new devices', () {
    final initial = WSBleDemoController.mergeStableScanDevices(
      const [],
      [_dev('A', -70), _dev('B', -50)],
    );
    expect(initial.map((e) => e.deviceId).toList(), ['B', 'A']);

    final updated = WSBleDemoController.mergeStableScanDevices(
      initial,
      [_dev('A', -40), _dev('B', -85), _dev('C', -30)],
    );
    expect(updated.map((e) => e.deviceId).toList(), ['B', 'A', 'C']);
    expect(updated[0].rssi, -85);
    expect(updated[1].rssi, -40);
    expect(updated[2].rssi, -30);
  });

  test('DisplayLabels.sanitizeText strips NUL and control characters', () {
    expect(DisplayLabels.sanitizeText('ET572\u0000\u0000'), 'ET572');
    expect(DisplayLabels.displayText(' 0.18.6.0\u0000\u0007 '), '0.18.6.0');
    expect(DisplayLabels.displayText('\u0000  \u0001'), '—');
  });
}
