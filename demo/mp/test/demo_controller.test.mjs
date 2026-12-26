import test from 'node:test';
import assert from 'node:assert/strict';
import {
  SimulationBackend,
  WSVendor,
  WSDeviceType,
  WSMetricType,
  WSSleepPointMode,
  WSErrorCode,
} from '../vendor/ws-ble-sdk/index.js';
import { sanitizeText, displayText, formatError } from '../services/display_labels.js';
import { accessState, canSpotMeasure, buildCapabilityMatrix } from '../services/capability_gate.js';
import {
  aggregateSleepSessions,
  buildStepBars,
  buildSleepChart,
  buildHeartRateTrend,
  buildLatestVitals,
} from '../services/health_dashboard.js';
import { WSBleMpDemoController, mergeStableScanDevices, METRIC_ACCENTS, metricAccent } from '../services/demo_controller.js';

test('display_labels strips NUL and ASCII control characters safely', () => {
  assert.equal(sanitizeText('ET572\u0000\u0000'), 'ET572');
  assert.equal(displayText(' 0.18.6.0\u0000\u0007 '), '0.18.6.0');
  assert.equal(displayText('\u0000  \u0001'), '—');
  assert.equal(formatError({ code: WSErrorCode.MEASURE_NOT_WORN }), '请正确佩戴设备后重试测量');
  assert.equal(formatError({ code: WSErrorCode.FEATURE_NOT_SUPPORTED }), '当前设备不支持该能力');
});

test('mergeStableScanDevices preserves discovered order while updating RSSI and appending newcomers', () => {
  const initial = mergeStableScanDevices([], [
    { deviceId: 'A', name: 'DevA', rssi: -70 },
    { deviceId: 'B', name: 'DevB', rssi: -50 },
  ]);
  assert.deepEqual(initial.map((d) => d.deviceId), ['B', 'A']);

  const updated = mergeStableScanDevices(initial, [
    { deviceId: 'A', name: 'DevA', rssi: -40 },
    { deviceId: 'B', name: 'DevB', rssi: -85 },
    { deviceId: 'C', name: 'DevC', rssi: -30 },
  ]);
  assert.deepEqual(updated.map((d) => d.deviceId), ['B', 'A', 'C']);
  assert.equal(updated[0].rssi, -85);
  assert.equal(updated[1].rssi, -40);
  assert.equal(updated[2].rssi, -30);
});

test('capability_gate distinguishes rw / wo / ro / unsupported and spot measure eligibility', () => {
  assert.equal(accessState({ supported: false, readable: false, writable: false }).tone, 'unsupported');
  assert.equal(accessState({ supported: true, readable: true, writable: true }).badge, '可读写');
  assert.equal(accessState({ supported: true, readable: false, writable: true }).badge, '只写');
  assert.equal(accessState({ supported: true, readable: true, writable: false }).badge, '只读');

  const caps = {
    heartRate: { supported: true, manualMeasure: true },
    spO2: { supported: true, manualMeasure: false },
    language: { supported: true, readable: true, writable: true },
    notifications: true,
    findDevice: true,
    camera: false,
    controlDeviceSport: true,
  };
  assert.equal(canSpotMeasure(caps, WSMetricType.heartRate), true);
  assert.equal(canSpotMeasure(caps, WSMetricType.spO2), false);
  const matrix = buildCapabilityMatrix(caps);
  assert.ok(matrix.length >= 10);
});

test('health_dashboard aggregates discrete JW sleep points via WSSleepCalculator and builds charts', () => {
  const base = Math.floor(new Date(2026, 11, 24, 23, 0, 0).getTime() / 1000);
  const points = [
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: base, mode: WSSleepPointMode.light },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: base + 3600, mode: WSSleepPointMode.deep },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: base + 7200, mode: WSSleepPointMode.light },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: base + 10800, mode: WSSleepPointMode.awake },
  ];
  const sessions = aggregateSleepSessions([], points);
  assert.ok(sessions.length >= 1);
  const sleepChart = buildSleepChart(sessions);
  assert.ok(sleepChart);
  assert.ok(sleepChart.blocks.length >= 1);

  const nowMs = new Date(2026, 11, 25, 14, 0, 0).getTime();
  const todayStart = Math.floor(new Date(2026, 11, 25, 0, 0, 0).getTime() / 1000);
  const steps = buildStepBars(
    [
      { bucketStartSec: todayStart + 9 * 3600, steps: 2400, caloriesKcal: 85, distanceMeters: 1700 },
      { bucketStartSec: todayStart + 12 * 3600, steps: 3600, caloriesKcal: 120, distanceMeters: 2500 },
    ],
    'today',
    nowMs,
  );
  assert.equal(steps.totalSteps, 6000);
  assert.equal(steps.buckets.length, 8);
  assert.equal(steps.buckets.filter((b) => b.isPeak).length, 1);

  const hr = buildHeartRateTrend([
    { timestampSec: todayStart + 3600, bpm: 68 },
    { timestampSec: todayStart + 7200, bpm: 92 },
    { timestampSec: todayStart + 10800, bpm: 75 },
  ]);
  assert.equal(hr.maxBpm, 92);
  assert.equal(hr.minBpm, 68);
  assert.equal(hr.latestBpm, 75);

  const vitals = buildLatestVitals({
    spo2s: [{ timestampSec: todayStart + 3600, percent: 98 }],
    bloodPressures: [{ timestampSec: todayStart + 3600, systolicMmHg: 118, diastolicMmHg: 76 }],
    hrvs: [{ timestampSec: todayStart + 3600, rmssdMs: 54 }],
    pressures: [{ timestampSec: todayStart + 3600, score: 32 }],
  });
  assert.equal(vitals.spo2, '98%');
  assert.equal(vitals.bp, '118/76');
  assert.equal(vitals.hrv, '54 ms');
  assert.equal(vitals.pressure, '32');
});

test('WSBleMpDemoController initializes official closed-source libs/mp client cleanly in simulation mode', async () => {
  const ctrl = new WSBleMpDemoController({
    userId: 'test_user',
    initConfig: { logLevel: 'info', enableSimulation: true },
  });
  try {
    await ctrl.init();
    const snap = ctrl.getSnapshot();
    assert.equal(snap.initialized, true);
    assert.equal(snap.adapterState, 'poweredOn');
    assert.equal(snap.adapterText, '蓝牙已开启');

    await ctrl.startScan();
    assert.equal(ctrl.getSnapshot().scanning, true);
    await ctrl.stopScan();
    assert.equal(ctrl.getSnapshot().scanning, false);
  } finally {
    await ctrl.dispose();
  }
});

test('WSBleMpDemoController full 4-tab workflow: multi-device isolation, sync+commit, measure, sport & settings', async () => {
  const todayStart = Math.floor(new Date(2026, 11, 25, 0, 0, 0).getTime() / 1000);
  const sleepBase = Math.floor(new Date(2026, 11, 24, 23, 0, 0).getTime() / 1000);
  const sessionsMap = new Map();
  let sessionsListener = null;

  function makeFakeSession(key, name, vendor, syncPayload) {
    const stateListeners = [];
    const sportListeners = [];
    let alarms = [{ alarmId: 1, hour: 7, minute: 0, enabled: true, label: '起床' }];
    const state = {
      phase: 'ready',
      deviceInfo: { name, mac: key, firmwareVersion: '1.1.4\u0000', vendor, deviceType: 'watch' },
      battery: { percent: 86, chargingState: 'notCharging' },
      rssi: -58,
      capabilities: {
        heartRate: { supported: true, manualMeasure: true },
        spO2: { supported: true, manualMeasure: false },
        language: { supported: true, readable: true, writable: true },
        alarm: { supported: true, readable: true, writable: true },
        notifications: true,
        findDevice: true,
        camera: true,
        controlDeviceSport: true,
      },
    };
    return {
      sessionKey: key,
      mac: key,
      deviceId: key,
      vendor,
      deviceType: 'watch',
      state,
      capabilities: state.capabilities,
      onStateChanged: (fn) => { stateListeners.push(fn); return () => {}; },
      connect: async () => {},
      disconnect: async () => { state.phase = 'disconnected'; stateListeners.forEach((fn) => fn(state)); },
      forceBind: async () => ({ isReady: true }),
      unbind: async (opts) => { assert.equal(opts.confirmed, true); },
      factoryReset: async (opts) => { assert.equal(opts.confirmed, true); },
      reboot: async (opts) => { assert.equal(opts.confirmed, true); },
      shutdown: async (opts) => { assert.equal(opts.confirmed, true); },
      clearData: async (opts) => { assert.equal(opts.confirmed, true); },
      readDeviceInfo: async () => state.deviceInfo,
      readBattery: async () => state.battery,
      readCapabilities: async () => state.capabilities,
      readRssi: async () => -55,
      data: {
        syncHealthData: async (listener, commitHook) => {
          if (syncPayload.steps) listener.onStepsReceived?.(syncPayload.steps);
          if (syncPayload.sleepPoints) listener.onSleepPointsReceived?.(syncPayload.sleepPoints);
          if (syncPayload.heartRates) listener.onHeartRatesReceived?.(syncPayload.heartRates);
          if (syncPayload.spo2s) listener.onSpO2sReceived?.(syncPayload.spo2s);
          await commitHook?.commit?.();
        },
        resetSyncCursor: async () => {},
      },
      measure: {
        startHeartRateMeasure: async (cb) => {
          cb.onRealtimeValue?.({ bpm: 78 });
          cb.onCompleted?.({ bpm: 82 });
        },
        stopHeartRateMeasure: async () => {},
        readAllAutoMeasures: async () => [{ metric: WSMetricType.heartRate, enabled: true, intervalMinutes: 30 }],
        readHeartRateAlert: async () => ({ enabled: true, highThresholdBpm: 180 }),
        setHeartRateAutoMeasure: async () => {},
      },
      sport: {
        onSportEvent: (fn) => { sportListeners.push(fn); return () => {}; },
        readSupportedSports: async () => ['outdoorRun', 'outdoorWalk'],
        querySportState: async () => ({ state: 'idle', durationSec: 0 }),
        startSport: async () => { sportListeners.forEach((fn) => fn({ type: 'realtimeUpdated', data: { durationSec: 12, heartRateBpm: 132, steps: 24, distanceMeters: 40 } })); },
        pauseSport: async () => {},
        resumeSport: async () => {},
        stopSport: async () => {},
        setRealtimeSubscribed: async () => {},
      },
      settings: {
        syncTime: async () => {},
        readAlarms: async () => ({ alarms: [...alarms] }),
        addAlarm: async (a) => { alarms.push(a); },
        deleteAlarm: async (id) => { alarms = alarms.filter((a) => a.alarmId !== id); },
        readGoals: async () => ({ stepGoal: 8000 }),
        readLanguage: async () => 'zhHans',
        setLanguage: async () => {},
      },
      interact: {
        findDevice: async () => {},
        setCameraMode: async () => {},
        pushMessage: async () => {},
        readSupportedMessageChannels: async () => ['wechat', 'phoneCall'],
        readNotificationConfig: async () => ({ enabledChannels: ['wechat'] }),
      },
    };
  }

  const nowSec = Math.floor(Date.now() / 1000);
  const s1 = makeFakeSession('AA:01', '2616_JW\u0000', 'jw', {
    steps: [{ bucketStartSec: nowSec - 1800, steps: 4200, caloriesKcal: 150, distanceMeters: 3100 }],
    sleepPoints: [
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase, mode: WSSleepPointMode.light },
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase + 3600, mode: WSSleepPointMode.deep },
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase + 7200, mode: WSSleepPointMode.awake },
    ],
    heartRates: [{ timestampSec: nowSec - 1200, bpm: 76 }],
    spo2s: [{ timestampSec: nowSec - 1200, spo2Percent: 99 }],
  });
  const s2 = makeFakeSession('BB:02', 'JX633_CM', 'cm', {
    steps: [{ bucketStartSec: nowSec - 1200, steps: 900, caloriesKcal: 30, distanceMeters: 600 }],
  });
  sessionsMap.set('AA:01', s1);
  sessionsMap.set('BB:02', s2);

  const fakeClient = {
    adapterState: 'poweredOn',
    get sessions() { return [...sessionsMap.values()]; },
    broadcast: { syncTime: async () => ({ succeeded: ['AA:01', 'BB:02'], skipped: [] }) },
    onAdapterStateChanged: () => () => {},
    onScanResults: () => () => {},
    onScanError: () => () => {},
    onSessionsChanged: (fn) => { sessionsListener = fn; return () => {}; },
    onAnyDeviceInteractEvent: () => () => {},
    init: async () => {},
    startScan: async () => {},
    stopScan: async () => {},
    openSession: async (t) => sessionsMap.get(t.deviceId),
    getSession: (k) => sessionsMap.get(k) || null,
    dispose: async () => {},
  };

  const ctrl = new WSBleMpDemoController({ client: fakeClient });
  await ctrl.init();
  assert.equal(ctrl.getSnapshot().sessions.length, 2);
  assert.equal(ctrl.getSnapshot().currentSession.name, '2616_JW');
  assert.equal(ctrl.getSnapshot().currentSession.firmwareVersion, '1.1.4');

  // Sync device 1 (JW sleepPoints -> WSSleepCalculator)
  await ctrl.syncHealthData();
  assert.equal(ctrl.getSnapshot().syncCommitted, true);
  assert.equal(ctrl.getSnapshot().stepDashboard.totalSteps, 4200);
  assert.ok(ctrl.getSnapshot().sleepDashboard);
  assert.equal(ctrl.getSnapshot().vitals.spo2, '99%');

  // Switch to device 2 -> isolated health view (0 steps before device 2 syncs)
  ctrl.selectSession('BB:02');
  assert.equal(ctrl.getSnapshot().stepDashboard.totalSteps, 0);
  assert.equal(ctrl.getSnapshot().vitals.spo2, '—');

  // Spot measure + Sport lifecycle + Settings + Locale switch
  ctrl.selectSession('AA:01');
  assert.equal(ctrl.getSnapshot().measureDialState, 'idle');
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#F43F5E');

  ctrl.selectMetric(WSMetricType.spO2);
  assert.equal(ctrl.getSnapshot().measureDialState, 'idle');
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#0EA5E9');
  assert.equal(ctrl.getSnapshot().measureAccentSoft, 'rgba(14, 165, 233, 0.14)');

  ctrl.selectMetric(WSMetricType.bloodPressure);
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#6366F1');
  ctrl.selectMetric(WSMetricType.temperature);
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#F59E0B');
  ctrl.selectMetric(WSMetricType.pressure);
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#8B5CF6');
  ctrl.selectMetric(WSMetricType.hrv);
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#10B981');
  ctrl.selectMetric(WSMetricType.bloodGlucose);
  assert.equal(ctrl.getSnapshot().measureAccentColor, '#14B8A6');
  assert.equal(metricAccent('unknown').color, METRIC_ACCENTS[WSMetricType.heartRate].color);

  ctrl.selectMetric(WSMetricType.heartRate);
  await ctrl.startSpotMeasure();
  assert.equal(ctrl.getSnapshot().measureValueText, '82');
  assert.equal(ctrl.getSnapshot().measureDialState, 'completed');

  // Verify failed state transition on measure error
  s1.measure.startSpO2Measure = async (cb) => {
    cb.onFailed?.({ code: WSErrorCode.MEASURE_NOT_WORN });
  };
  ctrl.selectMetric(WSMetricType.spO2);
  await ctrl.startSpotMeasure();
  assert.equal(ctrl.getSnapshot().measureDialState, 'failed');
  assert.equal(ctrl.getSnapshot().measuring, false);

  // Stop resets dial to idle
  s1.measure.stopSpO2Measure = async () => {};
  await ctrl.stopSpotMeasure();
  assert.equal(ctrl.getSnapshot().measureDialState, 'idle');
  ctrl.selectMetric(WSMetricType.heartRate);

  // Toggle zh <-> en and verify sport chips never render raw numeric codes
  assert.ok(ctrl.getSnapshot().sportChips.every((c) => !/^\d+$/.test(c.label)));
  ctrl.toggleLocale();
  assert.equal(ctrl.getSnapshot().locale, 'en');
  assert.equal(ctrl.getSnapshot().t.navDevice, 'Device & Connection');
  assert.ok(ctrl.getSnapshot().sportChips.every((c) => !/^\d+$/.test(c.label)));
  ctrl.toggleLocale();
  assert.equal(ctrl.getSnapshot().locale, 'zh');

  await ctrl.startSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'running');
  assert.equal(ctrl.getSnapshot().sportHr, '132');
  await ctrl.pauseSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'paused');
  await ctrl.resumeSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'running');
  await ctrl.stopSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'ended');

  await ctrl.loadSettingsOverview();
  assert.equal(ctrl.getSnapshot().alarms.length, 1);
  await ctrl.addQuickAlarm();
  assert.equal(ctrl.getSnapshot().alarms.length, 2);
  await ctrl.toggleFindDevice();
  assert.equal(ctrl.getSnapshot().findingDevice, true);

  await ctrl.dispose();
});
