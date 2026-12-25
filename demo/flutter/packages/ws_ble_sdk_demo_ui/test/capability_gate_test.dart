import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/capability_gate.dart';

void main() {
  test('unsupported when disabled', () {
    const access = WSFeatureAccess(enabled: false, read: true, write: true);
    expect(CapabilityGate.level(access), FeatureAccessLevel.unsupported);
    expect(CapabilityGate.canRead(access), isFalse);
    expect(CapabilityGate.canWrite(access), isFalse);
    expect(CapabilityGate.label(access), '不支持');
  });

  test('write-only hides read', () {
    const access = WSFeatureAccess(enabled: true, read: false, write: true);
    expect(CapabilityGate.level(access), FeatureAccessLevel.writeOnly);
    expect(CapabilityGate.canRead(access), isFalse);
    expect(CapabilityGate.canWrite(access), isTrue);
    expect(CapabilityGate.label(access), '只写');
  });

  test('read-only hides write', () {
    const access = WSFeatureAccess(enabled: true, read: true, write: false);
    expect(CapabilityGate.level(access), FeatureAccessLevel.readOnly);
    expect(CapabilityGate.canRead(access), isTrue);
    expect(CapabilityGate.canWrite(access), isFalse);
  });

  test('spot measure requires enabled and measure', () {
    const metric = WSHealthMetricCapability(
      enabled: true,
      measure: true,
      autoMeasure: WSFeatureAccess(enabled: true, read: true, write: true),
    );
    const caps = WSDeviceCapabilities(
      heartRate: metric,
      spO2: WSHealthMetricCapability(),
      bloodPressure: WSHealthMetricCapability(),
      temperature: WSHealthMetricCapability(),
      pressure: WSHealthMetricCapability(),
      hrv: WSHealthMetricCapability(),
      bloodGlucose: WSHealthMetricCapability(),
      ecg: WSHealthMetricCapability(),
      uricAcid: WSHealthMetricCapability(),
      bloodFat: WSHealthMetricCapability(),
    );
    expect(CapabilityGate.canSpotMeasure(caps, WSMetricType.heartRate), isTrue);
    expect(CapabilityGate.canSpotMeasure(caps, WSMetricType.spO2), isFalse);
    expect(CapabilityGate.canShow(metric.autoMeasure), isTrue);
  });
}
