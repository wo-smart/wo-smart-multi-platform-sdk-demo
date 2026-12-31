import test from 'node:test';
import assert from 'node:assert/strict';
import {
  WSDeviceType,
  WSMetricType,
  WSSleepPointMode,
  WSErrorCode,
} from '../vendor/ws-ble-sdk/index.js';
import { sanitizeText, displayText, formatError } from '../services/display_labels.js';
import { accessState, canSpotMeasure, buildCapabilityMatrix } from '../services/capability_gate.js';
import {
  DeviceCategory,
  DEVICE_CATEGORIES,
  categoryFromDeviceType,
  getCategoryMeta,
} from '../services/device_category.js';
import {
  SPORT_CATEGORIES,
  getSportCategories,
  sportCategoryAndIcon,
  buildSportPickerItems,
} from '../services/sport_names.js';
import {
  aggregateSleepSessions,
  sparseAxisLabels,
  formatWindowLabel,
  buildStepChart,
  buildSleepChart,
  buildSleepDailyBars,
  buildHeartRateChart,
  buildHeartRateDayRanges,
  buildSpo2Chart,
  buildBloodPressureChart,
  buildTemperatureChart,
  buildStressChart,
  buildHrvChart,
  buildLatestVitals,
  buildWorkoutDetail,
} from '../services/health_dashboard.js';
import { MP_I18N } from '../services/i18n.js';
import { resolveCmRingCapabilities } from '../services/cm_ring_capabilities.js';
import { WSBleMpDemoController, mergeStableScanDevices, METRIC_ACCENTS, metricAccent } from '../services/demo_controller.js';
import {
  AVATAR_PRESETS,
  DEFAULT_USER_PROFILE,
  loadStoredUserProfile,
  saveStoredUserProfile,
  computeProfileDerived,
} from '../services/user_profile.js';

test('display_labels strips NUL and ASCII control characters safely', () => {
  assert.equal(sanitizeText('ET572\u0000\u0000'), 'ET572');
  assert.equal(displayText(' 0.18.6.0\u0000\u0007 '), '0.18.6.0');
  assert.equal(displayText('\u0000  \u0001'), '—');
  assert.equal(formatError({ code: WSErrorCode.MEASURE_NOT_WORN }), '未检测到佩戴，请正确佩戴并贴合皮肤后重试。');
  assert.equal(formatError({ code: WSErrorCode.FEATURE_NOT_SUPPORTED }), '当前设备不支持此功能。');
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

test('device_category defines 3 V2 categories and maps glasses/unknown to watch', () => {
  assert.deepEqual(DEVICE_CATEGORIES, ['watch', 'ring', 'screenlessBand']);
  assert.equal(categoryFromDeviceType(WSDeviceType.watch), DeviceCategory.watch);
  assert.equal(categoryFromDeviceType(WSDeviceType.band), DeviceCategory.watch);
  assert.equal(categoryFromDeviceType(WSDeviceType.ring), DeviceCategory.ring);
  assert.equal(categoryFromDeviceType(WSDeviceType.screenlessBand), DeviceCategory.screenlessBand);
  assert.equal(categoryFromDeviceType(WSDeviceType.glasses), DeviceCategory.watch);
  assert.equal(categoryFromDeviceType(null), DeviceCategory.watch);

  const watchMeta = getCategoryMeta(DeviceCategory.watch, 'zh');
  const ringMeta = getCategoryMeta(DeviceCategory.ring, 'zh');
  const bandMeta = getCategoryMeta(DeviceCategory.screenlessBand, 'zh');
  assert.equal(watchMeta.subTabs.length, 4);
  assert.equal(ringMeta.subTabs.length, 4);
  assert.equal(bandMeta.subTabs.length, 3);
  assert.equal(watchMeta.singleImage, '/assets/icon_device_single_watch.png');
  assert.equal(ringMeta.singleImage, '/assets/icon_device_single_ring.png');
  assert.equal(bandMeta.singleImage, '/assets/icon_device_single_screenless_band.png');
  assert.equal(watchMeta.image, '/assets/icon_device_type_watch.png');
  assert.equal(ringMeta.image, '/assets/icon_device_type_ring.png');
  assert.equal(bandMeta.image, '/assets/icon_device_type_heat_stress_watch.png');
});

test('sport_names provides 8 built-in categories and icon classification for sport picker', () => {
  assert.equal(SPORT_CATEGORIES.length, 8);
  assert.deepEqual(
    SPORT_CATEGORIES.map((c) => c.id),
    ['all', 'runWalk', 'cycling', 'ball', 'fitness', 'water', 'outdoor', 'other'],
  );
  assert.equal(getSportCategories('zh')[1].label, '跑走');
  assert.equal(sportCategoryAndIcon(7).category, 'runWalk');
  assert.equal(sportCategoryAndIcon(8).category, 'cycling');
  assert.equal(sportCategoryAndIcon(11).category, 'ball');
  assert.equal(sportCategoryAndIcon(13).category, 'water');
  assert.equal(sportCategoryAndIcon(18).category, 'fitness');
  assert.equal(sportCategoryAndIcon(14).category, 'outdoor');

  const allItems = buildSportPickerItems([], 'all', 'zh');
  assert.equal(allItems.length, 221);
  assert.ok(allItems.every((it) => it.label && !/^\d+$/.test(it.label) && it.icon));

  const ballItems = buildSportPickerItems([], 'ball', 'en');
  assert.ok(ballItems.length > 5);
  assert.ok(ballItems.every((it) => it.category === 'ball'));
});

test('health_dashboard aggregates JW sleep points, builds all 8 charts with sparse X-axis labels, and builds workout detail', () => {
  const nowMs = new Date(2026, 11, 25, 14, 0, 0).getTime();
  const todayStart = Math.floor(new Date(2026, 11, 25, 0, 0, 0).getTime() / 1000);
  const sleepBase = Math.floor(new Date(2026, 11, 24, 23, 0, 0).getTime() / 1000);

  // Sparse X-axis labels for 30D
  const labels30 = Array.from({ length: 30 }, (_, i) => `12/${i + 1}`);
  const sparse = sparseAxisLabels(labels30, 5);
  assert.equal(sparse.length, 5);
  assert.equal(sparse[0], '12/1');
  assert.equal(sparse[sparse.length - 1], '12/30');
  assert.equal(formatWindowLabel(1, 0, 'zh', nowMs), '今天');
  assert.equal(formatWindowLabel(1, -1, 'zh', nowMs), '昨天');

  // Sleep points -> WSSleepCalculator.aggregatePoints
  const points = [
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: sleepBase, mode: WSSleepPointMode.light },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: sleepBase + 3600, mode: WSSleepPointMode.deep },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: sleepBase + 7200, mode: WSSleepPointMode.light },
    { userId: 'u1', deviceMac: 'AA:BB:CC:DD:EE:01', timestampSec: sleepBase + 10800, mode: WSSleepPointMode.awake },
  ];
  const sessions = aggregateSleepSessions([], points);
  assert.ok(sessions.length >= 1);
  const sleepChart = buildSleepChart(sessions, 1, 0, nowMs);
  assert.ok(sleepChart && sleepChart.blocks.length >= 1);
  const sleepDaily = buildSleepDailyBars(sessions, 7, 0, nowMs);
  assert.equal(sleepDaily.bars.length, 7);
  assert.ok(sleepDaily.xAxisLabels.length <= 5);

  // Steps 1D & 30D
  const stepRecs = [
    { bucketStartSec: todayStart + 9 * 3600, steps: 2400, caloriesKcal: 85, distanceMeters: 1700 },
    { bucketStartSec: todayStart + 12 * 3600, steps: 3600, caloriesKcal: 120, distanceMeters: 2500 },
  ];
  const steps1d = buildStepChart(stepRecs, 1, 0, 8000, nowMs);
  assert.equal(steps1d.totalSteps, 6000);
  assert.equal(steps1d.buckets.length, 8);
  assert.equal(steps1d.buckets.filter((b) => b.isPeak).length, 1);

  const steps30d = buildStepChart(stepRecs, 30, 0, 8000, nowMs);
  assert.equal(steps30d.buckets.length, 30);
  assert.equal(steps30d.xAxisLabels.length, 5);

  // HR 1D & 7D
  const hrRecs = [
    { timestampSec: todayStart + 3600, bpm: 68 },
    { timestampSec: todayStart + 7200, bpm: 92 },
    { timestampSec: todayStart + 10800, bpm: 75 },
  ];
  const hr1d = buildHeartRateChart(hrRecs, 1, 0, nowMs);
  assert.equal(hr1d.maxBpm, 92);
  assert.equal(hr1d.minBpm, 68);
  assert.equal(hr1d.latestBpm, 75);
  const hr7d = buildHeartRateDayRanges(hrRecs, 7, 0, nowMs);
  assert.equal(hr7d.ranges.length, 7);
  assert.equal(hr7d.hasData, true);

  // SpO2, BP, Temp, Stress, HRV
  const spo2 = buildSpo2Chart([{ timestampSec: todayStart + 3600, spo2Percent: 98 }], 1, 0, nowMs);
  assert.equal(spo2.latestText, '98%');
  const bp = buildBloodPressureChart([{ timestampSec: todayStart + 3600, systolicMmHg: 118, diastolicMmHg: 76 }], 1, 0, nowMs);
  assert.equal(bp.latestText, '118/76');
  const temp = buildTemperatureChart([{ timestampSec: todayStart + 3600, bodyCelsius: 36.7 }], 1, 0, nowMs);
  assert.equal(temp.latestText, '36.7°C');
  const stress = buildStressChart([{ timestampSec: todayStart + 3600, stressScore: 32 }], 1, 0, nowMs);
  assert.equal(stress.latestText, '32');
  assert.equal(stress.points[0].zone, 'normal');
  const hrv = buildHrvChart([{ timestampSec: todayStart + 3600, rmssdMs: 54 }], 1, 0, nowMs);
  assert.equal(hrv.latestText, '54 ms');

  const vitals = buildLatestVitals({
    spo2s: [{ timestampSec: todayStart + 3600, percent: 98 }],
    bloodPressures: [{ timestampSec: todayStart + 3600, systolicMmHg: 118, diastolicMmHg: 76 }],
    hrvs: [{ timestampSec: todayStart + 3600, rmssdMs: 54 }],
    pressures: [{ timestampSec: todayStart + 3600, score: 32 }],
  });
  assert.equal(vitals.spo2, '98%');
  assert.equal(vitals.bp, '118/76');

  // Workout detail + 5-zone HR
  const detail = buildWorkoutDetail({
    sportId: 'sp_1',
    sportType: 7,
    startTimeSec: todayStart + 3600,
    endTimeSec: todayStart + 5400,
    sportsTimeSec: 1800,
    distanceMeters: 5000,
    caloriesKcal: 340,
    steps: 4500,
    avgHeartRateBpm: 145,
    maxHeartRateBpm: 172,
    avgCadenceSpm: 168,
    avgStrideMeters: 1.11,
    avgSpeedMps: 2.78,
    recordList: [
      { heartRateBpm: 105 },
      { heartRateBpm: 125 },
      { heartRateBpm: 145 },
      { heartRateBpm: 160 },
      { heartRateBpm: 172 },
    ],
  }, 'S200', 'zh');
  assert.equal(detail.sportName, '长跑');
  assert.equal(detail.distanceKm, '5.00');
  assert.equal(detail.paceText, `6'00"`);
  assert.equal(detail.hrZones.length, 5);
  assert.equal(detail.hrZones.reduce((a, z) => a + z.pct, 0), 100);
});

test('UI i18n dictionary contains zero developer-facing API documentation strings', () => {
  const forbidden = [
    'syncHealthData()',
    'client.history.query',
    'commit()',
    'readSupportedSports()',
    'startSport',
    'stopSport',
    'settings.syncTime()',
    'session.audio',
    'onInteractEvent',
    'WSFeatureAccess',
    '按住或点击图表可查看具体时间与数值',
  ];
  const allStrings = [...Object.values(MP_I18N.zh), ...Object.values(MP_I18N.en)];
  for (const str of allStrings) {
    for (const bad of forbidden) {
      assert.equal(str.includes(bad), false, `Found forbidden API string "${bad}" in "${str}"`);
    }
  }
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
    assert.equal(snap.bluetoothOn, true);

    await ctrl.startScan();
    assert.equal(ctrl.getSnapshot().scanning, true);
    await ctrl.stopScan();
    assert.equal(ctrl.getSnapshot().scanning, false);
  } finally {
    await ctrl.dispose();
  }
});

test('WSBleMpDemoController V2 multi-category workflow: name cache, silent auto syncTime, 8-chart sync+commit, sport picker & detail', async () => {
  const sleepBase = Math.floor(new Date(2026, 11, 24, 23, 0, 0).getTime() / 1000);
  const nowSec = Math.floor(Date.now() / 1000);
  const sessionsMap = new Map();
  let lastScanOpts = null;

  function makeFakeSession(key, name, vendor, deviceType, syncPayload, initialPhase = 'ready') {
    const stateListeners = [];
    const sportListeners = [];
    let alarms = [{ alarmId: 1, hour: 7, minute: 0, enabled: true, label: '起床' }];
    let syncTimeCalls = 0;
    const state = {
      phase: initialPhase,
      deviceInfo: initialPhase === 'ready' ? { name, mac: key, firmwareVersion: '1.1.4\u0000', vendor, deviceType } : null,
      battery: { percent: 86, chargingState: 'notCharging' },
      rssi: -58,
      capabilities: {
        heartRate: { supported: true, manualMeasure: true },
        spO2: { supported: true, manualMeasure: false },
        bloodPressure: { supported: true, manualMeasure: true },
        temperature: { supported: true, manualMeasure: true },
        pressure: { supported: true, manualMeasure: true },
        hrv: { supported: true, manualMeasure: true },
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
      deviceType,
      state,
      capabilities: state.capabilities,
      get syncTimeCalls() { return syncTimeCalls; },
      onStateChanged: (fn) => { stateListeners.push(fn); return () => {}; },
      connect: async () => {
        state.phase = 'ready';
        state.deviceInfo = { name, mac: key, firmwareVersion: '1.1.4\u0000', vendor, deviceType };
        stateListeners.forEach((fn) => fn(state));
      },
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
          if (syncPayload.bloodPressures) listener.onBloodPressuresReceived?.(syncPayload.bloodPressures);
          if (syncPayload.temperatures) listener.onTemperaturesReceived?.(syncPayload.temperatures);
          if (syncPayload.pressures) listener.onPressuresReceived?.(syncPayload.pressures);
          if (syncPayload.hrvs) listener.onHrvsReceived?.(syncPayload.hrvs);
          if (syncPayload.sports) listener.onSportsReceived?.(syncPayload.sports);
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
        readSupportedSports: async () => [7, 8, 11, 13, 18],
        querySportState: async () => ({ state: 'idle', durationSec: 0 }),
        startSport: async () => { sportListeners.forEach((fn) => fn({ type: 'realtimeUpdated', data: { durationSec: 12, heartRateBpm: 132, steps: 24, distanceMeters: 40 } })); },
        pauseSport: async () => {},
        resumeSport: async () => {},
        stopSport: async () => {},
        setRealtimeSubscribed: async () => {},
      },
      settings: {
        syncTime: async () => { syncTimeCalls++; },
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
      watchFace: {
        readWatchFaceState: async () => ({ builtInCount: 3, activeBuiltInIndex: 1 }),
        setBuiltInWatchFace: async () => {},
      },
    };
  }

  const sWatch1 = makeFakeSession('AA:01', 'S200_Watch\u0000', 'jw', 'watch', {
    steps: [{ bucketStartSec: nowSec - 1800, steps: 4200, caloriesKcal: 150, distanceMeters: 3100 }],
    sleepPoints: [
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase, mode: WSSleepPointMode.light },
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase + 3600, mode: WSSleepPointMode.deep },
      { userId: 'u1', deviceMac: 'AA:01', timestampSec: sleepBase + 7200, mode: WSSleepPointMode.awake },
    ],
    heartRates: [{ timestampSec: nowSec - 1200, bpm: 76 }],
    spo2s: [{ timestampSec: nowSec - 1200, spo2Percent: 99 }],
    bloodPressures: [{ timestampSec: nowSec - 1200, systolicMmHg: 118, diastolicMmHg: 76 }],
    temperatures: [{ timestampSec: nowSec - 1200, bodyCelsius: 36.6 }],
    pressures: [{ timestampSec: nowSec - 1200, stressScore: 34 }],
    hrvs: [{ timestampSec: nowSec - 1200, rmssdMs: 58 }],
    sports: [{
      sportId: 'w_1',
      sportType: 7,
      startTimeSec: nowSec - 3600,
      endTimeSec: nowSec - 1800,
      sportsTimeSec: 1800,
      distanceMeters: 4200,
      caloriesKcal: 290,
      steps: 3900,
      avgHeartRateBpm: 142,
      recordList: [{ heartRateBpm: 128 }, { heartRateBpm: 148 }, { heartRateBpm: 156 }],
    }],
  });
  const sRing = makeFakeSession('CC:03', 'M06_Pro_Ring', 'cm', 'ring', {
    steps: [{ bucketStartSec: nowSec - 1200, steps: 1500, caloriesKcal: 50, distanceMeters: 900 }],
  }, 'connecting');

  sessionsMap.set('AA:01', sWatch1);

  const fakeClient = {
    adapterState: 'poweredOn',
    get sessions() { return [...sessionsMap.values()]; },
    onAdapterStateChanged: () => () => {},
    onScanResults: () => () => {},
    onScanError: () => () => {},
    onSessionsChanged: () => () => {},
    onAnyDeviceInteractEvent: () => () => {},
    init: async () => {},
    startScan: async (opts) => { lastScanOpts = opts; },
    stopScan: async () => {},
    openSession: async (t) => {
      sessionsMap.set(t.deviceId, sRing);
      return sRing;
    },
    getSession: (k) => sessionsMap.get(k) || null,
    dispose: async () => {},
  };

  const ctrl = new WSBleMpDemoController({ client: fakeClient });
  await ctrl.init();

  // Silent auto syncTime called once when Watch session entered ready
  assert.equal(sWatch1.syncTimeCalls, 1);
  assert.equal(ctrl.getSnapshot().currentSession.name, 'S200_Watch');
  assert.equal(ctrl.getSnapshot().tab2Title, '手表 · S200_Watch');
  assert.equal(ctrl.getSnapshot().tab2Online, true);

  // startScan passes allowDuplicates: false and _flushScanUpdate assigns singleImage per deviceType
  await ctrl.startScan();
  assert.equal(lastScanOpts?.allowDuplicates, false);
  ctrl._scheduleScanUpdate([
    { deviceId: 'W1', mac: 'AA:01', name: 'Watch1', rssi: -50, deviceType: WSDeviceType.watch },
    { deviceId: 'R1', mac: 'CC:03', name: 'Ring1', rssi: -55, deviceType: WSDeviceType.ring },
    { deviceId: 'B1', mac: 'DD:04', name: 'Band1', rssi: -60, deviceType: WSDeviceType.screenlessBand },
  ]);
  const scanRows = ctrl.getSnapshot().scanDevices;
  assert.equal(scanRows[0].categoryImage, '/assets/icon_device_single_watch.png');
  assert.equal(scanRows[1].categoryImage, '/assets/icon_device_single_ring.png');
  assert.equal(scanRows[2].categoryImage, '/assets/icon_device_single_screenless_band.png');
  await ctrl.stopScan();

  // Sync Watch 1 -> all 8 charts + workout history populated
  await ctrl.syncHealthData();
  const snap1 = ctrl.getSnapshot();
  assert.equal(snap1.syncCommitted, true);
  assert.equal(snap1.stepChart.totalSteps, 4200);
  assert.ok(snap1.sleepChart);
  assert.equal(snap1.hrChart.latestBpm, 76);
  assert.equal(snap1.spo2Chart.latestText, '99%');
  assert.equal(snap1.bpChart.latestText, '118/76');
  assert.equal(snap1.tempChart.latestText, '36.6°C');
  assert.equal(snap1.stressChart.latestText, '34');
  assert.equal(snap1.hrvChart.latestText, '58 ms');
  assert.equal(snap1.sportHistory.length, 1);

  const workoutDetail = ctrl.getWorkoutDetail('w_1');
  assert.equal(workoutDetail.sportName, '长跑');
  assert.equal(workoutDetail.hrZones.length, 5);

  // Time toolbar switching
  ctrl.setHistoryDays(7);
  assert.equal(ctrl.getSnapshot().historyDays, 7);
  assert.equal(ctrl.getSnapshot().stepChart.buckets.length, 7);
  ctrl.stepHistoryDate(-1);
  assert.equal(ctrl.getSnapshot().canStepForward, true);
  ctrl.setHistoryDays(1);

  // Connect Ring -> caches scanned name immediately, switches category to Ring, auto syncTime + auto health sync on ready
  await ctrl.connectDevice({ deviceId: 'CC:03', mac: 'CC:03', name: 'M06_Pro_Ring', deviceType: 'ring' });
  await new Promise((r) => setTimeout(r, 10));
  assert.equal(ctrl.getSnapshot().activeCategory, DeviceCategory.ring);
  assert.equal(ctrl.getSnapshot().currentSession.name, 'M06_Pro_Ring');
  assert.equal(sRing.syncTimeCalls, 1);
  // Isolated per-device health data: Ring auto-synced its own 1500 steps on ready (distinct from Watch's 4200)
  assert.equal(ctrl.getSnapshot().stepChart.totalSteps, 1500);

  // Switch back to Watch category -> restored Watch session & data
  ctrl.selectCategory(DeviceCategory.watch);
  assert.equal(ctrl.getSnapshot().currentSessionKey, 'AA:01');
  assert.equal(ctrl.getSnapshot().stepChart.totalSteps, 4200);

  // Spot measure & accent
  assert.equal(metricAccent('unknown').color, METRIC_ACCENTS[WSMetricType.heartRate].color);
  ctrl.selectMetric(WSMetricType.heartRate);
  await ctrl.startSpotMeasure();
  assert.equal(ctrl.getSnapshot().measureValueText, '82');
  assert.equal(ctrl.getSnapshot().measureDialState, 'completed');

  // Sport start with specific picked type from Sport Picker
  await ctrl.loadSportCapabilities();
  assert.deepEqual(ctrl.getSnapshot().supportedSports, [7, 8, 11, 13, 18]);
  await ctrl.startSport(11);
  assert.equal(ctrl.getSnapshot().selectedSport, 11);
  assert.equal(ctrl.getSnapshot().selectedSportName, '篮球');
  assert.equal(ctrl.getSnapshot().sportRunState, 'running');
  assert.equal(ctrl.getSnapshot().sportHr, '132');
  await ctrl.pauseSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'paused');
  await ctrl.resumeSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'running');
  await ctrl.stopSport();
  assert.equal(ctrl.getSnapshot().sportRunState, 'ended');

  // Settings & WatchFace
  await ctrl.loadSettingsOverview();
  assert.equal(ctrl.getSnapshot().watchFaceCount, 3);
  assert.equal(ctrl.getSnapshot().alarms.length, 1);
  await ctrl.addQuickAlarm();
  assert.equal(ctrl.getSnapshot().alarms.length, 2);

  // Locale toggle
  ctrl.toggleLocale();
  assert.equal(ctrl.getSnapshot().locale, 'en');
  assert.equal(ctrl.getSnapshot().t.tabDevice, 'Devices');
  assert.equal(ctrl.getSnapshot().selectedSportName, 'Basketball');

  await ctrl.dispose();
});

test('WSBleMpDemoController preserves connecting phase and never flashes 未知 on flat SDK WSSessionSnapshot', async () => {
  const ctrl = new WSBleMpDemoController({
    userId: 'test_user',
    initConfig: { logLevel: 'info', enableSimulation: true },
  });
  const observedPhases = [];
  const unsub = ctrl.subscribe((s) => {
    if (s.currentSession) {
      observedPhases.push(s.currentSession.phaseText);
    }
  });
  try {
    await ctrl.init();
    // Simulate flat WSSessionSnapshot emitted by WSBleClient.onSessionsChanged (no nested .state)
    ctrl._syncSessions([
      {
        sessionKey: '69:2D:0C:AD:00:1D',
        deviceId: '69:2D:0C:AD:00:1D',
        mac: '69:2D:0C:AD:00:1D',
        vendor: 'jw',
        deviceType: 'watch',
        phase: 'connecting',
        batteryPercentage: null,
      },
    ]);
    const snap = ctrl.getSnapshot();
    assert.equal(snap.currentSession?.phase, 'connecting');
    assert.equal(snap.currentSession?.phaseText, '连接中');
    assert.equal(snap.tab2Sub, '连接中');
    assert.equal(observedPhases.includes('未知'), false);
    assert.equal(observedPhases.includes('Unknown'), false);
  } finally {
    unsub();
    await ctrl.dispose();
  }
});

test('resolveCmRingCapabilities resolves M06 Pro, M10, B25 and ignores non-CM or watch devices', () => {
  // M06 Pro (with underscore, mixed case, suffix)
  const m06 = resolveCmRingCapabilities('cm', 'ring', '  M06_Pro_Ring  ');
  assert.ok(m06);
  assert.equal(m06.heartRate.enabled, true);
  assert.equal(m06.heartRate.measure, true);
  assert.deepEqual(m06.heartRate.autoMeasure, { enabled: true, read: true, write: true });
  assert.deepEqual(m06.heartRate.highAlert, { enabled: true, read: false, write: true });
  assert.deepEqual(m06.heartRate.lowAlert, { enabled: false, read: false, write: false });
  assert.equal(m06.spO2.enabled, true);
  assert.equal(m06.spO2.measure, true);
  assert.deepEqual(m06.spO2.autoMeasure, { enabled: true, read: true, write: true });
  assert.equal(m06.bloodPressure.enabled, true);
  assert.equal(m06.bloodPressure.measure, true);
  assert.deepEqual(m06.bloodPressure.autoMeasure, { enabled: false, read: false, write: false });
  assert.equal(m06.pressure.enabled, true);
  assert.equal(m06.pressure.measure, true);
  assert.equal(m06.hrv.enabled, true);
  assert.equal(m06.hrv.measure, false);
  assert.deepEqual(m06.hrv.autoMeasure, { enabled: true, read: true, write: true });
  assert.equal(m06.temperature.enabled, false);
  assert.equal(m06.bloodGlucose.enabled, false);
  assert.equal(m06.ecg.enabled, false);
  assert.equal(m06.uricAcid.enabled, false);
  assert.equal(m06.bloodFat.enabled, false);
  assert.equal(m06.step, true);
  assert.equal(m06.sleep, true);
  assert.equal(m06.allDayHeartRate, true);
  assert.equal(m06.sport, true);
  assert.equal(m06.controlDeviceSport, true);
  assert.deepEqual(m06.sedentaryReminder, { enabled: true, read: false, write: true });
  assert.deepEqual(m06.alarm, { enabled: false, read: false, write: false });
  assert.equal(m06.maxAlarms, 0);
  assert.deepEqual(m06.femaleHealth, { enabled: true, read: true, write: true });
  assert.equal(m06.reset, true);
  assert.equal(m06.notifications, false);
  assert.equal(m06.findDevice, false);
  assert.equal(m06.camera, true);

  // M10 matches same profile as M06 Pro, also works with empty or unknown deviceType
  const m10 = resolveCmRingCapabilities('cm', '', 'M10');
  assert.ok(m10);
  assert.equal(m10.bloodPressure.enabled, true);
  assert.equal(m10.alarm.enabled, false);
  assert.equal(m10.maxAlarms, 0);
  assert.equal(m10.findDevice, false);
  assert.equal(m10.camera, true);

  // B25
  const b25 = resolveCmRingCapabilities('cm', 'unknown', 'B25_A1B2');
  assert.ok(b25);
  assert.equal(b25.heartRate.enabled, true);
  assert.equal(b25.heartRate.measure, true);
  assert.deepEqual(b25.spO2.autoMeasure, { enabled: false, read: false, write: false });
  assert.equal(b25.bloodPressure.enabled, false);
  assert.equal(b25.pressure.enabled, true);
  assert.equal(b25.hrv.enabled, true);
  assert.equal(b25.hrv.measure, false);
  assert.deepEqual(b25.alarm, { enabled: true, read: true, write: true });
  assert.equal(b25.maxAlarms, 3);
  assert.equal(b25.notifications, true);
  assert.equal(b25.findDevice, true);
  assert.equal(b25.camera, true);

  // Non-CM vendor, watch deviceType, or unrecognized name -> null
  assert.equal(resolveCmRingCapabilities('jw', 'ring', 'M06 Pro'), null);
  assert.equal(resolveCmRingCapabilities('cv', 'ring', 'B25'), null);
  assert.equal(resolveCmRingCapabilities('cm', 'watch', 'M06 Pro'), null);
  assert.equal(resolveCmRingCapabilities('cm', 'ring', 'Z212'), null);
  assert.equal(resolveCmRingCapabilities('cm', 'ring', ''), null);
});

test('WSBleMpDemoController injects CM Ring capabilities on ready and blocks startSpotMeasure while syncing', async () => {
  let startHrCalls = 0;
  let overrideCalls = 0;
  const state = {
    phase: 'ready',
    isSyncingHealth: false,
    deviceInfo: { name: 'M06 Pro', mac: 'CC:10', vendor: 'cm', deviceType: 'ring' },
    battery: { percent: 80, chargingState: 'notCharging' },
    capabilities: null,
  };
  const fakeSession = {
    sessionKey: 'CC:10',
    mac: 'CC:10',
    deviceId: 'CC:10',
    vendor: 'cm',
    deviceType: 'ring',
    name: 'M06 Pro',
    state,
    get capabilities() { return state.capabilities; },
    overrideCapabilities(caps) {
      overrideCalls += 1;
      state.capabilities = caps;
    },
    onStateChanged: () => () => {},
    readDeviceInfo: async () => state.deviceInfo,
    readBattery: async () => state.battery,
    readCapabilities: async () => state.capabilities,
    data: { syncHealthData: async () => {} },
    measure: {
      startHeartRateMeasure: async () => { startHrCalls += 1; },
      stopHeartRateMeasure: async () => {},
    },
    sport: {
      onSportEvent: () => () => {},
      querySportState: async () => ({ state: 'idle', durationSec: 0 }),
    },
    settings: { syncTime: async () => {} },
  };
  const fakeClient = {
    adapterState: 'poweredOn',
    sessions: [fakeSession],
    onAdapterStateChanged: () => () => {},
    onScanResults: () => () => {},
    onScanError: () => () => {},
    onSessionsChanged: () => () => {},
    onAnyDeviceInteractEvent: () => () => {},
    init: async () => {},
    getSession: (k) => (k === 'CC:10' ? fakeSession : null),
    dispose: async () => {},
  };

  const ctrl = new WSBleMpDemoController({ client: fakeClient });
  ctrl.selectCategory(DeviceCategory.ring);
  await ctrl.init();
  await new Promise((r) => setTimeout(r, 10));

  // Verify CM Ring capability injection ran and gated Ring settings
  assert.ok(overrideCalls >= 1);
  const snapReady = ctrl.getSnapshot();
  assert.equal(snapReady.capabilities?.alarm?.enabled, false);
  assert.equal(snapReady.alarmSupported, false);
  assert.equal(snapReady.showFindDevice, false);
  assert.equal(snapReady.showCamera, true);

  // Verify syncing === true blocks startSpotMeasure
  ctrl._emit({ syncing: true });
  await ctrl.startSpotMeasure();
  assert.equal(ctrl.getSnapshot().measuring, false);
  assert.equal(ctrl.getSnapshot().measureDialState, 'idle');
  assert.equal(startHrCalls, 0);
  assert.equal(ctrl.getSnapshot().toastMessage, '正在同步数据，请等待同步完成后再进行点测');

  // Verify session.state.isSyncingHealth === true also blocks startSpotMeasure
  ctrl._emit({ syncing: false, toastMessage: '' });
  state.isSyncingHealth = true;
  await ctrl.startSpotMeasure();
  assert.equal(ctrl.getSnapshot().measuring, false);
  assert.equal(startHrCalls, 0);
  assert.equal(ctrl.getSnapshot().toastMessage, '正在同步数据，请等待同步完成后再进行点测');

  // Verify i18n rename "全量同步" / "Full Sync"
  assert.equal(MP_I18N.zh.btnResetCursor, '全量同步');
  assert.equal(MP_I18N.zh.resetCursorTitle, '全量同步');
  assert.equal(MP_I18N.zh.resetCursorConfirm, '将清除本地同步进度并立即重新拉取全部历史数据，是否继续？');
  assert.equal(MP_I18N.en.btnResetCursor, 'Full Sync');
  assert.equal(MP_I18N.en.resetCursorTitle, 'Full Sync');
  assert.equal(MP_I18N.en.resetCursorConfirm, 'This will clear local sync progress and immediately re-pull all historical data. Continue?');

  // Verify loadSettingsOverview on M06 Pro (notifications=false, alarm.enabled=false) never pops spurious toast
  ctrl._emit({ toastMessage: '' });
  await ctrl.loadSettingsOverview();
  assert.equal(ctrl.getSnapshot().toastMessage, '');
  assert.deepEqual(ctrl.getSnapshot().supportedChannels, []);

  await ctrl.dispose();
});

test('WSBleMpDemoController clears stale health data on empty category or non-ready session and auto-syncs after resetSyncCursor', async () => {
  const nowSec = Math.floor(Date.now() / 1000);
  let resetCalls = 0;
  let syncCalls = 0;
  const watchState = {
    phase: 'ready',
    deviceInfo: { name: 'S200', mac: 'AA:10', vendor: 'jw', deviceType: 'watch' },
    battery: { percent: 90, chargingState: 'notCharging' },
    capabilities: {
      heartRate: { supported: true, manualMeasure: true },
      spO2: { supported: true, manualMeasure: true },
      notifications: true,
    },
  };
  const ringState = {
    phase: 'connecting',
    deviceInfo: null,
    battery: null,
    capabilities: null,
  };
  const watchSession = {
    sessionKey: 'AA:10',
    mac: 'AA:10',
    deviceId: 'AA:10',
    vendor: 'jw',
    deviceType: 'watch',
    state: watchState,
    get capabilities() { return watchState.capabilities; },
    onStateChanged: () => () => {},
    readDeviceInfo: async () => watchState.deviceInfo,
    readBattery: async () => watchState.battery,
    readCapabilities: async () => watchState.capabilities,
    data: {
      resetSyncCursor: async () => { resetCalls += 1; },
      syncHealthData: async (listener, commitHook) => {
        syncCalls += 1;
        listener.onStepsReceived?.([{ bucketStartSec: nowSec - 600, steps: 3200, caloriesKcal: 110, distanceMeters: 2200 }]);
        listener.onHeartRatesReceived?.([{ timestampSec: nowSec - 600, bpm: 72 }]);
        listener.onSpO2sReceived?.([{ timestampSec: nowSec - 600, spo2Percent: 98 }]);
        listener.onSportsReceived?.([{
          sportId: 'sp_10',
          sportType: 7,
          startTimeSec: nowSec - 1800,
          endTimeSec: nowSec - 600,
          sportsTimeSec: 1200,
          distanceMeters: 2000,
          caloriesKcal: 140,
          avgHeartRateBpm: 138,
        }]);
        await commitHook?.commit?.();
      },
    },
    sport: {
      onSportEvent: () => () => {},
      querySportState: async () => ({ state: 'idle', durationSec: 0 }),
    },
    settings: { syncTime: async () => {} },
  };
  const ringSession = {
    sessionKey: 'CC:20',
    mac: 'CC:20',
    deviceId: 'CC:20',
    vendor: 'cm',
    deviceType: 'ring',
    state: ringState,
    get capabilities() { return ringState.capabilities; },
    onStateChanged: () => () => {},
    data: { syncHealthData: async () => {} },
    sport: { onSportEvent: () => () => {} },
    settings: { syncTime: async () => {} },
  };

  const sessions = [watchSession, ringSession];
  const fakeClient = {
    adapterState: 'poweredOn',
    get sessions() { return sessions; },
    onAdapterStateChanged: () => () => {},
    onScanResults: () => () => {},
    onScanError: () => () => {},
    onSessionsChanged: () => () => {},
    onAnyDeviceInteractEvent: () => () => {},
    init: async () => {},
    getSession: (k) => sessions.find((s) => s.sessionKey === k) || null,
    dispose: async () => {},
  };

  const ctrl = new WSBleMpDemoController({ client: fakeClient });
  await ctrl.init();
  await new Promise((r) => setTimeout(r, 15));

  // Watch is ready and synced
  assert.equal(ctrl.getSnapshot().currentSessionKey, 'AA:10');
  assert.equal(ctrl.getSnapshot().stepChart.totalSteps, 3200);
  assert.equal(ctrl.getSnapshot().hrChart.latestBpm, 72);
  assert.equal(ctrl.getSnapshot().vitals.spo2, '98%');
  assert.equal(ctrl.getSnapshot().sportHistory.length, 1);

  // a1) Switch to empty category (screenlessBand) -> clears session, capabilities, charts, vitals, sportHistory
  ctrl.selectCategory(DeviceCategory.screenlessBand);
  const emptySnap = ctrl.getSnapshot();
  assert.equal(emptySnap.currentSessionKey, null);
  assert.equal(emptySnap.currentSession, null);
  assert.equal(emptySnap.capabilities, null);
  assert.equal(emptySnap.stepChart.totalSteps, 0);
  assert.equal(emptySnap.hrChart, null);
  assert.equal(emptySnap.vitals.spo2, '—');
  assert.equal(emptySnap.sportHistory.length, 0);
  assert.equal(emptySnap.syncSummary, null);

  // a2) Switch to connecting Ring session (even if stale cached health exists for CC:20) -> displays empty state
  ctrl._healthBySession.set('CC:20', {
    steps: [{ bucketStartSec: nowSec - 600, steps: 9999 }],
    sleeps: [],
    sleepPoints: [],
    heartRates: [{ timestampSec: nowSec - 600, bpm: 88 }],
    spo2s: [{ timestampSec: nowSec - 600, spo2Percent: 97 }],
    bloodPressures: [],
    temperatures: [],
    pressures: [],
    hrvs: [],
    sports: [{ sportId: 'old', sportType: 7, startTimeSec: nowSec - 1000, endTimeSec: nowSec - 500 }],
    lastSyncAt: Date.now(),
    committed: true,
    syncSummary: { steps: 1 },
    sleepFromPointsCount: 0,
  });
  ctrl.selectCategory(DeviceCategory.ring);
  const connectingSnap = ctrl.getSnapshot();
  assert.equal(connectingSnap.currentSessionKey, 'CC:20');
  assert.equal(connectingSnap.currentSession.phase, 'connecting');
  assert.equal(connectingSnap.stepChart.totalSteps, 0);
  assert.equal(connectingSnap.hrChart, null);
  assert.equal(connectingSnap.vitals.spo2, '—');
  assert.equal(connectingSnap.sportHistory.length, 0);
  assert.equal(connectingSnap.syncSummary, null);

  // b) Switch back to ready Watch and call resetSyncCursor() -> resets cursor and automatically runs syncHealthData()
  ctrl.selectCategory(DeviceCategory.watch);
  const syncCallsBefore = syncCalls;
  await ctrl.resetSyncCursor();
  assert.equal(resetCalls, 1);
  assert.equal(syncCalls, syncCallsBefore + 1);
  assert.equal(ctrl.getSnapshot().stepChart.totalSteps, 3200);
  assert.equal(ctrl.getSnapshot().syncCommitted, true);

  await ctrl.dispose();
});

test('user_profile persists locally, computes age & BMI, and provides 5 avatar presets', () => {
  assert.equal(AVATAR_PRESETS.length, 5);
  assert.equal(DEFAULT_USER_PROFILE.nickname, 'Alex');
  assert.equal(DEFAULT_USER_PROFILE.gender, 'male');
  assert.equal(DEFAULT_USER_PROFILE.birthYear, 1998);
  assert.equal(DEFAULT_USER_PROFILE.heightCm, 175);
  assert.equal(DEFAULT_USER_PROFILE.weightKg, 67);
  assert.equal(DEFAULT_USER_PROFILE.stepGoal, 8000);
  assert.equal(DEFAULT_USER_PROFILE.sleepGoalHours, 8);
  assert.equal(DEFAULT_USER_PROFILE.calorieGoal, 400);
  assert.equal(DEFAULT_USER_PROFILE.autoSyncOnConnect, true);

  const mem = new Map();
  const storage = {
    getStorageSync: (k) => mem.get(k),
    setStorageSync: (k, v) => mem.set(k, v),
  };

  const initial = loadStoredUserProfile(storage);
  assert.equal(initial.nickname, 'Alex');

  saveStoredUserProfile({ ...initial, nickname: 'Mia', gender: 'female', heightCm: 165, weightKg: 54, stepGoal: 10000 }, storage);
  const reloaded = loadStoredUserProfile(storage);
  assert.equal(reloaded.nickname, 'Mia');
  assert.equal(reloaded.gender, 'female');
  assert.equal(reloaded.stepGoal, 10000);

  const derived = computeProfileDerived(reloaded, 'zh', 2026);
  assert.equal(derived.age, 28);
  assert.equal(derived.bmi, '19.8');
  assert.equal(derived.bmiStatus, '标准');
});

test('V3 FitKeep: auto-syncs local user profile & step goal on ready and supports 3-tab navigation', async () => {
  let profilePushCalls = 0;
  let goalPushCalls = 0;
  let lastPushedProfile = null;
  let lastPushedGoals = null;
  const mem = new Map();
  const storage = {
    getStorageSync: (k) => mem.get(k),
    setStorageSync: (k, v) => mem.set(k, v),
  };

  const state = {
    phase: 'ready',
    deviceInfo: { name: 'S200', mac: 'AA:99', vendor: 'jw', deviceType: 'watch' },
    battery: { percent: 88, chargingState: 'notCharging' },
    capabilities: { heartRate: { supported: true, manualMeasure: true } },
  };
  const fakeSession = {
    sessionKey: 'AA:99',
    mac: 'AA:99',
    deviceId: 'AA:99',
    vendor: 'jw',
    deviceType: 'watch',
    state,
    capabilities: state.capabilities,
    onStateChanged: () => () => {},
    readDeviceInfo: async () => state.deviceInfo,
    readBattery: async () => state.battery,
    readCapabilities: async () => state.capabilities,
    data: { syncHealthData: async () => {} },
    sport: { onSportEvent: () => () => {}, querySportState: async () => ({ state: 'idle' }) },
    settings: {
      syncTime: async () => {},
      setUserProfile: async (p) => { profilePushCalls += 1; lastPushedProfile = p; },
      setGoals: async (g) => { goalPushCalls += 1; lastPushedGoals = g; },
    },
  };
  const fakeClient = {
    adapterState: 'poweredOn',
    sessions: [fakeSession],
    onAdapterStateChanged: () => () => {},
    onScanResults: () => () => {},
    onScanError: () => () => {},
    onSessionsChanged: () => () => {},
    onAnyDeviceInteractEvent: () => () => {},
    init: async () => {},
    getSession: (k) => (k === 'AA:99' ? fakeSession : null),
    dispose: async () => {},
  };

  const ctrl = new WSBleMpDemoController({ client: fakeClient, storage });
  await ctrl.init();
  await new Promise((r) => setTimeout(r, 15));

  assert.equal(profilePushCalls, 1);
  assert.equal(goalPushCalls, 1);
  assert.equal(lastPushedProfile.heightCm, 175);
  assert.equal(lastPushedProfile.weightKg, 67);
  assert.equal(lastPushedGoals.steps, 8000);

  // 3-tab navigation accepts 'me'
  ctrl.setActiveTab('me');
  assert.equal(ctrl.getSnapshot().activeTab, 'me');

  // Updating profile persists locally and pushes to ready device
  await ctrl.updateUserProfile({ nickname: 'Leo', weightKg: 72, stepGoal: 12000 }, { syncToDevice: true });
  assert.equal(profilePushCalls, 2);
  assert.equal(goalPushCalls, 2);
  assert.equal(lastPushedProfile.weightKg, 72);
  assert.equal(lastPushedGoals.steps, 12000);
  assert.equal(loadStoredUserProfile(storage).nickname, 'Leo');

  await ctrl.dispose();
});
