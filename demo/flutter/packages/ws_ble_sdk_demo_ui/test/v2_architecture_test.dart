import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/cm_ring_capabilities.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/device_category.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/health_dashboard.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/sport_names.dart';

void main() {
  test('DeviceCategory maps device types to 3 independent categories without unknown card', () {
    expect(DeviceCategory.values.length, 3);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.watch), DeviceCategory.watch);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.band), DeviceCategory.watch);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.ring), DeviceCategory.ring);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.screenlessBand), DeviceCategory.screenlessBand);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.glasses), DeviceCategory.watch);
    expect(DeviceCategory.fromDeviceType(WSDeviceType.unknown), DeviceCategory.watch);
    expect(DeviceCategory.fromDeviceType(null), DeviceCategory.watch);
    for (final cat in DeviceCategory.values) {
      expect(cat.assetPath, startsWith('assets/images/icon_device_type_'));
      expect(cat.singleAssetPath, startsWith('assets/images/icon_device_single_'));
    }
  });

  test('SportCategory provides 8 built-in categories and classifies sport codes', () {
    expect(SportCategory.values.length, 8);
    expect(sportCategoryAndIcon(7).$1, SportCategory.runWalk);
    expect(sportCategoryAndIcon(8).$1, SportCategory.cycling);
    expect(sportCategoryAndIcon(11).$1, SportCategory.ball);
    expect(sportCategoryAndIcon(13).$1, SportCategory.water);
    expect(sportCategoryAndIcon(18).$1, SportCategory.fitness);
    expect(sportCategoryAndIcon(14).$1, SportCategory.outdoor);
  });

  test('HealthDashboard computes date stepper windows and multi-day aggregates', () {
    final now = DateTime(2026, 12, 25, 14, 0);
    final (s0, e0) = HealthDashboard.timeWindowSec(1, 0, now: now);
    final (sPrev, ePrev) = HealthDashboard.timeWindowSec(1, -1, now: now);
    expect(e0 - s0, 24 * 3600 - 1);
    expect(e0 - ePrev, 24 * 3600);
    expect(s0 - sPrev, 24 * 3600);

    final ranges = HealthDashboard.buildHeartRateDayRanges(
      [
        WSHeartRateRecord(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: now.millisecondsSinceEpoch ~/ 1000,
          bpm: 64,
          measureMode: WSMeasureMode.auto,
        ),
        WSHeartRateRecord(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: now.millisecondsSinceEpoch ~/ 1000 + 60,
          bpm: 112,
          measureMode: WSMeasureMode.auto,
        ),
      ],
      7,
      now: now,
    );
    expect(ranges.length, 7);
    expect(ranges.last.minBpm, 64);
    expect(ranges.last.maxBpm, 112);
  });

  test('CmRingCapabilities.resolveOverride matches M06 Pro, B25, M10 and ignores non-CM or watch devices', () {
    final m06Pro = CmRingCapabilities.resolveOverride(
      WSVendor.cm,
      WSDeviceType.ring,
      'M06_Pro 1234',
    );
    expect(m06Pro, isNotNull);
    expect(m06Pro!.alarm.enabled, isFalse);
    expect(m06Pro.maxAlarms, 0);
    expect(m06Pro.bloodPressure.enabled, isTrue);
    expect(m06Pro.bloodPressure.measure, isTrue);
    expect(m06Pro.findDevice, isFalse);
    expect(m06Pro.notifications, isFalse);
    expect(m06Pro.camera, isTrue);
    expect(m06Pro.spO2.autoMeasure.enabled, isTrue);

    final b25 = CmRingCapabilities.resolveOverride(
      WSVendor.cm,
      WSDeviceType.unknown,
      '  B25  ABCD ',
    );
    expect(b25, isNotNull);
    expect(b25!.alarm.enabled, isTrue);
    expect(b25.alarm.read, isTrue);
    expect(b25.alarm.write, isTrue);
    expect(b25.maxAlarms, 3);
    expect(b25.bloodPressure.enabled, isFalse);
    expect(b25.findDevice, isTrue);
    expect(b25.notifications, isTrue);
    expect(b25.spO2.autoMeasure.enabled, isFalse);

    final m10 = CmRingCapabilities.resolveOverride(
      WSVendor.cm,
      null,
      'M10',
    );
    expect(m10, isNotNull);
    expect(m10!.alarm.enabled, isFalse);
    expect(m10.bloodPressure.enabled, isTrue);
    expect(m10.findDevice, isFalse);

    expect(
      CmRingCapabilities.resolveOverride(WSVendor.jw, WSDeviceType.ring, 'M06 Pro'),
      isNull,
    );
    expect(
      CmRingCapabilities.resolveOverride(WSVendor.cv, WSDeviceType.ring, 'B25'),
      isNull,
    );
    expect(
      CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.watch, 'M06 Pro'),
      isNull,
    );
    expect(
      CmRingCapabilities.resolveOverride(WSVendor.cm, WSDeviceType.ring, 'UnknownRing'),
      isNull,
    );
  });
}
