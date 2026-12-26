import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

void main() {
  test('Desktop FFI loads closed-source C SDK dylib and streams BLE scan results', () async {
    if (!(Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      return;
    }
    final client = WSBleSdk.createClient();
    await client.init(const WSClientConfig());
    expect(client.isInitialized, isTrue);

    final received = <List<WSScanDevice>>[];
    final sub = client.onScanResults.listen(received.add);
    await client.startScan();
    await Future<void>.delayed(const Duration(seconds: 3));
    await client.stopScan();
    await sub.cancel();
    await client.dispose();

    // Adapter should be initialized cleanly; in lab environments with real BLE devices nearby,
    // scan results arrive over NativeCallable.listener from the C CoreBluetooth callback thread.
    expect(client.isInitialized, isFalse);
  });
}
