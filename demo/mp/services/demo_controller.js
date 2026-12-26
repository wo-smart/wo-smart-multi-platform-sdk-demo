import {
  createWSBleClient,
  WSBleAdapterState,
  WSConnectMode,
  WSSessionPhase,
  WSAuthAction,
  WSMetricType,
  WSSportType,
  WSSportRunState,
  WSAppChannel,
  WSLanguage,
  WSErrorCode,
  WS_SDK_VERSION,
} from '../vendor/ws-ble-sdk/index.js';
import {
  displayText,
  sanitizeText,
  adapterLabel,
  phaseLabel,
  vendorLabel,
  deviceTypeLabel,
  chargingLabel,
  metricLabel,
  metricUnit,
  sportLabel,
  sportRunStateLabel,
  channelLabel,
  formatError,
  formatDuration,
} from './display_labels.js';
import { buildCapabilityMatrix, canSpotMeasure, accessState } from './capability_gate.js';
import {
  aggregateSleepSessions,
  buildStepBars,
  buildSleepChart,
  buildHeartRateTrend,
  buildLatestVitals,
} from './health_dashboard.js';
import { getMpStrings } from './i18n.js';

export const SPOT_METRICS = [
  WSMetricType.heartRate,
  WSMetricType.spO2,
  WSMetricType.bloodPressure,
  WSMetricType.temperature,
  WSMetricType.pressure,
  WSMetricType.hrv,
  WSMetricType.bloodGlucose,
];

export const METRIC_ACCENTS = {
  [WSMetricType.heartRate]: { color: '#F43F5E', soft: 'rgba(244, 63, 94, 0.14)' },
  [WSMetricType.spO2]: { color: '#0EA5E9', soft: 'rgba(14, 165, 233, 0.14)' },
  [WSMetricType.bloodPressure]: { color: '#6366F1', soft: 'rgba(99, 102, 241, 0.14)' },
  [WSMetricType.temperature]: { color: '#F59E0B', soft: 'rgba(245, 158, 11, 0.14)' },
  [WSMetricType.pressure]: { color: '#8B5CF6', soft: 'rgba(139, 92, 246, 0.14)' },
  [WSMetricType.hrv]: { color: '#10B981', soft: 'rgba(16, 185, 129, 0.14)' },
  [WSMetricType.bloodGlucose]: { color: '#14B8A6', soft: 'rgba(20, 184, 166, 0.14)' },
};

export function metricAccent(metric) {
  return METRIC_ACCENTS[metric] || METRIC_ACCENTS[WSMetricType.heartRate];
}

const DEFAULT_SPORTS = [
  WSSportType.running,
  WSSportType.walking,
  WSSportType.cycling,
  WSSportType.gpsRunning,
];

function emptyHealthBucket() {
  return {
    steps: [],
    sleeps: [],
    sleepPoints: [],
    heartRates: [],
    spo2s: [],
    bloodPressures: [],
    temperatures: [],
    pressures: [],
    hrvs: [],
    sports: [],
    lastSyncAt: null,
    committed: false,
    sleepFromPointsCount: 0,
  };
}

export function mergeStableScanDevices(existing = [], incoming = []) {
  const byId = new Map();
  for (const d of incoming) {
    if (d && d.deviceId) byId.set(d.deviceId, d);
  }
  if (!existing || existing.length === 0) {
    return [...byId.values()].sort((a, b) => (b.rssi ?? -999) - (a.rssi ?? -999));
  }
  const merged = [];
  const seen = new Set();
  for (const prev of existing) {
    const updated = byId.get(prev.deviceId) || prev;
    merged.push(updated);
    seen.add(prev.deviceId);
  }
  const newcomers = [...byId.values()]
    .filter((d) => !seen.has(d.deviceId))
    .sort((a, b) => (b.rssi ?? -999) - (a.rssi ?? -999));
  return [...merged, ...newcomers];
}

export class WSBleMpDemoController {
  constructor(options = {}) {
    this.userId = options.userId || 'mp_demo_user';
    this._client = options.client || createWSBleClient(options.runtime ? { runtime: options.runtime } : undefined);
    this._transport = options.transport || null;
    this._initConfig = options.initConfig || { logLevel: 'info' };
    this._listeners = new Set();
    this._clientUnsubs = [];
    this._sessionUnsubs = new Map();
    this._lastPhaseByKey = new Map();
    this._refreshingPortraitKeys = new Set();
    this._portraitLoadedKeys = new Set();
    this._healthBySession = new Map();
    this._measureGotRealtimeValue = false;
    this._rawScanDevices = [];
    this._rawScanMap = new Map();
    this._knownNamesByKey = new Map();
    this._pendingScanDevices = null;
    this._lastScanEmitMs = 0;
    this._scanThrottleTimer = null;

    const locale = options.locale === 'en' ? 'en' : 'zh';
    const t = getMpStrings(locale);

    this.state = {
      sdkVersion: String(WS_SDK_VERSION || '1.1.5').split('+')[0],
      theme: 'light',
      locale,
      t,
      initialized: false,
      adapterState: WSBleAdapterState.unknown,
      adapterText: adapterLabel(WSBleAdapterState.unknown, locale),
      scanning: false,
      scanDevices: [],
      sessions: [],
      onlineCount: 0,
      currentSessionKey: null,
      currentSession: null,
      capabilityMatrix: [],
      forceBindPrompt: null,
      toastMessage: '',
      toastTone: 'info',

      // Tab 2: Health
      healthRange: 'today',
      syncing: false,
      syncCommitted: false,
      syncSummary: null,
      stepDashboard: buildStepBars([], 'today'),
      sleepDashboard: null,
      sleepPointsAggregated: 0,
      hrDashboard: null,
      vitals: buildLatestVitals({}),
      recentSports: [],

      // Tab 3: Measure & Sport
      measureSubTab: 'spot',
      selectedMetric: WSMetricType.heartRate,
      spotMetrics: [],
      measuring: false,
      measureDialState: 'idle',
      measureAccentColor: METRIC_ACCENTS[WSMetricType.heartRate].color,
      measureAccentSoft: METRIC_ACCENTS[WSMetricType.heartRate].soft,
      measureStatusText: t.measureReady,
      measureValueText: '--',
      measureUnitText: 'bpm',
      measureErrorText: '',

      supportedSports: [...DEFAULT_SPORTS],
      sportChips: DEFAULT_SPORTS.map((st) => ({ type: st, label: sportLabel(st, locale) })),
      selectedSport: WSSportType.running,
      sportRunState: WSSportRunState.idle,
      sportRunLabel: sportRunStateLabel(WSSportRunState.idle, locale),
      sportDurationSec: 0,
      sportDurationText: '00:00',
      sportHr: '--',
      sportSteps: '0',
      sportDistanceKm: '0.00',
      sportCalories: '0',
      canControlSport: false,

      autoMeasures: [],
      hrAlert: null,
      hrAlertText: '',

      // Tab 4: Settings & Interact
      findingDevice: false,
      cameraModeOpen: false,
      lastInteractNotice: '',
      alarms: [],
      supportedChannels: [],
      notificationConfig: null,
      goals: null,
      stepGoalText: '—',
      language: null,
      canAlarm: accessState(null, locale),
      canLanguage: accessState(null, locale),
      canFindDevice: false,
      canCamera: false,
      canNotifications: false,
    };
  }

  get client() {
    return this._client;
  }

  subscribe(listener) {
    this._listeners.add(listener);
    listener(this.getSnapshot());
    return () => this._listeners.delete(listener);
  }

  getSnapshot() {
    return { ...this.state };
  }

  _emit(patch = {}) {
    this.state = { ...this.state, ...patch };
    const snap = this.getSnapshot();
    for (const fn of this._listeners) {
      try {
        fn(snap);
      } catch (_) {}
    }
  }

  showToast(message, tone = 'info') {
    this._emit({ toastMessage: message, toastTone: tone });
  }

  toggleTheme() {
    const next = this.state.theme === 'dark' ? 'light' : 'dark';
    this._emit({ theme: next });
    if (typeof wx !== 'undefined') {
      const dark = next === 'dark';
      wx.setNavigationBarColor?.({
        frontColor: dark ? '#ffffff' : '#000000',
        backgroundColor: dark ? '#0B1120' : '#F4F6FA',
      });
      wx.setTabBarStyle?.({
        color: dark ? '#94A3B8' : '#64748B',
        selectedColor: dark ? '#3B82F6' : '#2563EB',
        backgroundColor: dark ? '#131C31' : '#FFFFFF',
        borderStyle: dark ? 'black' : 'white',
      });
    }
  }

  toggleLocale() {
    const next = this.state.locale === 'en' ? 'zh' : 'en';
    const t = getMpStrings(next);
    this._emit({
      locale: next,
      t,
      adapterText: adapterLabel(this.state.adapterState, next),
      measureUnitText: metricUnit(this.state.selectedMetric, next),
      sportRunLabel: sportRunStateLabel(this.state.sportRunState, next),
      sportChips: (this.state.supportedSports || DEFAULT_SPORTS).map((st) => ({
        type: st,
        label: sportLabel(st, next),
      })),
    });
    if (typeof wx !== 'undefined') {
      wx.setTabBarItem?.({ index: 0, text: t.tabDevice });
      wx.setTabBarItem?.({ index: 1, text: t.tabHealth });
      wx.setTabBarItem?.({ index: 2, text: t.tabMeasure });
      wx.setTabBarItem?.({ index: 3, text: t.tabSettings });
    }
    this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
    this._formatHrAlert(this.state.hrAlert);
  }

  syncNavigationBar(pageKey) {
    if (typeof wx === 'undefined') return;
    const t = this.state.t || getMpStrings(this.state.locale);
    const titleMap = {
      device: t.navDevice,
      health: t.navHealth,
      measure: t.navMeasure,
      settings: t.navSettings,
    };
    const title = titleMap[pageKey];
    if (title) {
      wx.setNavigationBarTitle?.({ title });
    }
    const dark = this.state.theme === 'dark';
    wx.setNavigationBarColor?.({
      frontColor: dark ? '#ffffff' : '#000000',
      backgroundColor: dark ? '#0B1120' : '#F4F6FA',
    });
  }

  async init() {
    if (this.state.initialized) return;
    await this._client.init(this._initConfig, null, this._transport);

    this._clientUnsubs.push(
      this._client.onAdapterStateChanged((adapterState) => {
        this._emit({ adapterState, adapterText: adapterLabel(adapterState, this.state.locale) });
      }),
      this._client.onScanResults((devices) => {
        this._scheduleScanUpdate(devices);
      }),
      this._client.onScanError((err) => {
        this._emit({ scanning: false });
        this.showToast(formatError(err, this.state.locale), 'error');
      }),
      this._client.onSessionsChanged((snapshots) => {
        this._syncSessions(snapshots);
      }),
      this._client.onAnyDeviceInteractEvent((env) => {
        const ev = env?.event;
        if (!ev) return;
        const en = this.state.locale === 'en';
        const notice = ev.type === 'cameraShutter'
          ? (en ? 'Remote camera shutter triggered' : '收到设备遥控快门触发')
          : ev.type === 'findPhoneStart'
            ? (en ? 'Device is finding phone' : '设备正在查找手机')
            : `${en ? 'Event' : '交互事件'}: ${ev.type}`;
        this._emit({ lastInteractNotice: notice });
      }),
    );

    const adapterState = this._client.adapterState || WSBleAdapterState.unknown;
    this._emit({
      initialized: true,
      adapterState,
      adapterText: adapterLabel(adapterState, this.state.locale),
    });
    this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
  }

  _sessionToSnapshot(s) {
    return {
      sessionKey: s.sessionKey,
      mac: s.mac,
      deviceId: s.deviceId,
      vendor: s.vendor,
      deviceType: s.deviceType,
      state: s.state,
      capabilities: s.capabilities,
    };
  }

  _syncSessions(snapshots = []) {
    const loc = this.state.locale;
    const t = getMpStrings(loc);
    const cards = snapshots.map((snap) => {
      const info = snap.state?.deviceInfo;
      const bat = snap.state?.battery;
      const hasBattery = bat != null && typeof bat.percent === 'number' && !Number.isNaN(bat.percent);
      const chargingStr = bat ? chargingLabel(bat.chargingState, loc) : '';
      const hasRssi = typeof snap.state?.rssi === 'number' && !Number.isNaN(snap.state.rssi);
      const knownName =
        this._knownNamesByKey.get(snap.sessionKey) ||
        this._knownNamesByKey.get(snap.deviceId) ||
        (snap.mac ? this._knownNamesByKey.get(snap.mac) : null);
      const name = displayText(
        info?.name,
        displayText(knownName, displayText(info?.mac || snap.mac, displayText(snap.deviceId, loc === 'en' ? 'Unnamed' : '未命名设备'))),
      );
      return {
        sessionKey: snap.sessionKey,
        deviceId: snap.deviceId,
        mac: displayText(info?.mac || snap.mac, snap.deviceId),
        name,
        firmwareVersion: displayText(info?.firmwareVersion, '—'),
        vendor: snap.vendor,
        vendorText: vendorLabel(snap.vendor, loc),
        deviceType: snap.deviceType,
        deviceTypeText: deviceTypeLabel(snap.deviceType, loc),
        phase: snap.state?.phase || WSSessionPhase.idle,
        phaseText: phaseLabel(snap.state?.phase, loc),
        isReady: snap.state?.phase === WSSessionPhase.ready,
        batteryPercent: hasBattery ? bat.percent : null,
        batteryText: hasBattery ? `${bat.percent}%` : '--',
        batteryDetailText: hasBattery ? `${bat.percent}%${chargingStr ? ' ' + chargingStr : ''}` : '—',
        chargingText: chargingStr,
        isCharging: bat ? (bat.chargingState === 'charging' || bat.chargingState === 'full') : false,
        rssi: hasRssi ? snap.state.rssi : null,
        rssiText: hasRssi ? `${snap.state.rssi} dBm` : t.readRssi,
        requiredAuthAction: snap.state?.requiredAuthAction || WSAuthAction.none,
      };
    });

    let currentKey = this.state.currentSessionKey;
    if (!currentKey || !cards.some((c) => c.sessionKey === currentKey)) {
      currentKey = cards.length > 0 ? cards[0].sessionKey : null;
    }

    const activeKeys = new Set(cards.map((c) => c.sessionKey));
    for (const [key, unsubs] of this._sessionUnsubs.entries()) {
      if (!activeKeys.has(key)) {
        unsubs.forEach((fn) => fn());
        this._sessionUnsubs.delete(key);
        this._lastPhaseByKey.delete(key);
        this._portraitLoadedKeys.delete(key);
        this._refreshingPortraitKeys.delete(key);
      }
    }

    for (const snap of snapshots) {
      const session = this._client.getSession(snap.sessionKey);
      if (session) this._observeSession(session);
      this._maybePromptAuth(snap);
    }

    const currentCard = cards.find((c) => c.sessionKey === currentKey) || null;
    this._emit({
      sessions: cards,
      onlineCount: cards.length,
      currentSessionKey: currentKey,
      currentSession: currentCard,
    });
    this._refreshDerivedViews();
  }

  _observeSession(session) {
    if (this._sessionUnsubs.has(session.sessionKey)) return;
    this._lastPhaseByKey.set(session.sessionKey, session.state?.phase);

    const unsubState = session.onStateChanged((st) => {
      const prevPhase = this._lastPhaseByKey.get(session.sessionKey);
      this._lastPhaseByKey.set(session.sessionKey, st.phase);
      if (st.phase !== WSSessionPhase.ready) {
        this._portraitLoadedKeys.delete(session.sessionKey);
      }
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      if (prevPhase !== WSSessionPhase.ready && st.phase === WSSessionPhase.ready) {
        this.refreshPortrait(false, session.sessionKey);
      }
    });

    const unsubSport = session.sport.onSportEvent((ev) => {
      if (session.sessionKey !== this.state.currentSessionKey) return;
      if (ev.type === 'stateChanged' && ev.state) {
        this._applySportState(ev.state);
      } else if (ev.type === 'realtimeUpdated' && ev.data) {
        const dur = ev.data.durationSec ?? ev.data.activeDurationSec ?? this.state.sportDurationSec;
        this._emit({
          sportDurationSec: dur,
          sportDurationText: formatDuration(dur),
          sportHr: typeof ev.data.heartRateBpm === 'number' ? String(ev.data.heartRateBpm) : this.state.sportHr,
          sportSteps: typeof ev.data.steps === 'number' ? String(ev.data.steps) : this.state.sportSteps,
          sportDistanceKm: typeof ev.data.distanceMeters === 'number' ? (ev.data.distanceMeters / 1000).toFixed(2) : this.state.sportDistanceKm,
          sportCalories: typeof ev.data.caloriesKcal === 'number' ? String(Math.round(ev.data.caloriesKcal)) : this.state.sportCalories,
        });
      }
    });

    this._sessionUnsubs.set(session.sessionKey, [unsubState, unsubSport]);
  }

  _maybePromptAuth(snap) {
    if (
      snap.state?.phase === WSSessionPhase.authRejected &&
      snap.state?.requiredAuthAction === WSAuthAction.confirmForceBind
    ) {
      this._emit({
        forceBindPrompt: {
          sessionKey: snap.sessionKey,
          deviceName: displayText(snap.state?.deviceInfo?.name, snap.deviceId),
        },
      });
    } else if (this.state.forceBindPrompt?.sessionKey === snap.sessionKey) {
      this._emit({ forceBindPrompt: null });
    }
  }

  getCurrentSession() {
    if (!this.state.currentSessionKey) return null;
    return this._client.getSession(this.state.currentSessionKey);
  }

  selectSession(sessionKey) {
    const currentCard = this.state.sessions.find((c) => c.sessionKey === sessionKey) || null;
    this._emit({ currentSessionKey: sessionKey, currentSession: currentCard });
    this._refreshDerivedViews();
  }

  _refreshDerivedViews() {
    const loc = this.state.locale;
    const session = this.getCurrentSession();
    const caps = session?.capabilities || session?.state?.capabilities || null;
    const matrix = buildCapabilityMatrix(caps, loc);

    const spotMetrics = SPOT_METRICS.map((m) => ({
      metric: m,
      label: metricLabel(m, loc),
      unit: metricUnit(m, loc),
      supported: canSpotMeasure(caps, m),
    }));

    const bucket = this._healthBySession.get(this.state.currentSessionKey) || emptyHealthBucket();
    const allSleeps = aggregateSleepSessions(bucket.sleeps, bucket.sleepPoints);
    const stepDashboard = buildStepBars(bucket.steps, this.state.healthRange);
    const sleepDashboard = buildSleepChart(allSleeps);
    const hrDashboard = buildHeartRateTrend(bucket.heartRates);
    const vitals = buildLatestVitals(bucket);

    this._emit({
      capabilityMatrix: matrix,
      spotMetrics,
      canControlSport: Boolean(caps?.controlDeviceSport),
      canAlarm: accessState(caps?.alarm, loc),
      canLanguage: accessState(caps?.language, loc),
      canFindDevice: Boolean(caps?.findDevice),
      canCamera: Boolean(caps?.camera),
      canNotifications: Boolean(caps?.notifications),
      syncCommitted: bucket.committed,
      sleepPointsAggregated: bucket.sleepFromPointsCount,
      stepDashboard,
      sleepDashboard,
      hrDashboard,
      vitals,
      recentSports: (bucket.sports || []).slice(0, 5).map((sp) => ({
        sportName: sportLabel(sp.sportType, loc),
        durationText: formatDuration(sp.durationSec),
        calories: Math.round(sp.caloriesKcal || 0),
        distanceKm: ((sp.distanceMeters || 0) / 1000).toFixed(2),
      })),
    });
  }

  _scheduleScanUpdate(devices) {
    this._pendingScanDevices = devices;
    const now = Date.now();
    const elapsed = now - this._lastScanEmitMs;
    const isFirstBatch = this._rawScanDevices.length === 0 && Array.isArray(devices) && devices.length > 0;
    if (isFirstBatch || elapsed >= 450) {
      if (this._scanThrottleTimer) {
        clearTimeout(this._scanThrottleTimer);
        this._scanThrottleTimer = null;
      }
      this._flushScanUpdate();
    } else if (!this._scanThrottleTimer) {
      this._scanThrottleTimer = setTimeout(() => {
        this._scanThrottleTimer = null;
        this._flushScanUpdate();
      }, 450 - elapsed);
    }
  }

  _flushScanUpdate() {
    const incoming = this._pendingScanDevices;
    if (!incoming) return;
    this._pendingScanDevices = null;
    this._lastScanEmitMs = Date.now();
    const merged = mergeStableScanDevices(this._rawScanDevices || [], incoming).slice(0, 40);
    this._rawScanDevices = merged;
    this._rawScanMap.clear();
    const loc = this.state.locale;
    const uiRows = merged.map((d) => {
      this._rawScanMap.set(d.deviceId, d);
      // Do NOT put raw BLE object into setData payload (keeps JSBridge lightweight & smooth)
      return {
        deviceId: d.deviceId,
        mac: displayText(d.mac, d.deviceId),
        name: displayText(d.name, loc === 'en' ? 'Unnamed Device' : '未命名设备'),
        rssi: typeof d.rssi === 'number' ? d.rssi : -99,
        vendor: d.vendor,
        vendorText: vendorLabel(d.vendor, loc),
        deviceType: d.deviceType,
        deviceTypeText: deviceTypeLabel(d.deviceType, loc),
      };
    });
    this._emit({ scanDevices: uiRows });
  }

  // ==================== Tab 1: Device & Connection ====================

  async startScan() {
    if (this._scanThrottleTimer) {
      clearTimeout(this._scanThrottleTimer);
      this._scanThrottleTimer = null;
    }
    this._rawScanDevices = [];
    this._rawScanMap.clear();
    this._pendingScanDevices = null;
    this._lastScanEmitMs = 0;
    this._emit({ scanning: true, scanDevices: [] });
    try {
      await this._client.startScan({ timeoutMs: 15000 });
    } catch (err) {
      this._emit({ scanning: false });
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async stopScan() {
    if (this._scanThrottleTimer) {
      clearTimeout(this._scanThrottleTimer);
      this._scanThrottleTimer = null;
    }
    this._pendingScanDevices = null;
    try {
      await this._client.stopScan();
    } catch (_) {}
    this._emit({ scanning: false });
  }

  async connectDevice(scanDevice) {
    await this.stopScan();
    const raw = this._rawScanMap.get(scanDevice.deviceId) || scanDevice.raw || scanDevice;
    const cleanName = sanitizeText(raw.name) || sanitizeText(scanDevice.name);
    if (cleanName && cleanName !== '未命名设备' && cleanName !== 'Unnamed Device') {
      if (raw.deviceId) this._knownNamesByKey.set(raw.deviceId, cleanName);
      if (raw.mac) this._knownNamesByKey.set(raw.mac, cleanName);
    }
    try {
      const session = await this._client.openSession({
        deviceId: raw.deviceId,
        mac: raw.mac || null,
        vendor: raw.vendor || null,
        deviceType: raw.deviceType || null,
        name: cleanName || null,
      });
      if (cleanName && session?.sessionKey) {
        this._knownNamesByKey.set(session.sessionKey, cleanName);
      }
      this._observeSession(session);
      this._emit({ currentSessionKey: session.sessionKey });
      await session.connect({ userId: this.userId, mode: WSConnectMode.autoReconnect });
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      if (session.state?.phase === WSSessionPhase.ready) {
        await this.refreshPortrait(true, session.sessionKey);
      }
      return session;
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
      return null;
    }
  }

  async confirmForceBind(accept) {
    const prompt = this.state.forceBindPrompt;
    if (!prompt) return;
    const session = this._client.getSession(prompt.sessionKey);
    this._emit({ forceBindPrompt: null });
    if (!session) return;
    const en = this.state.locale === 'en';
    try {
      if (accept) {
        await session.forceBind(this.userId, { confirmed: true });
        this.showToast(en ? 'Force bind succeeded' : '强制绑定成功', 'success');
      } else {
        await session.disconnect();
        this.showToast(en ? 'Force bind cancelled' : '已取消强绑并断开连接', 'info');
      }
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async refreshPortrait(force = false, targetKey = null) {
    const key = targetKey || this.state.currentSessionKey;
    if (!key) return;
    if (this._refreshingPortraitKeys.has(key)) return;
    if (!force && this._portraitLoadedKeys.has(key)) return;
    const session = this._client.getSession(key);
    if (!session || session.state?.phase !== WSSessionPhase.ready) return;

    this._refreshingPortraitKeys.add(key);
    let ok = false;
    try {
      await session.readDeviceInfo();
      await session.readBattery().catch(() => null);
      await session.readCapabilities().catch(() => null);
      ok = true;
    } catch (err) {
      if (force) this.showToast(formatError(err, this.state.locale), 'error');
    } finally {
      this._refreshingPortraitKeys.delete(key);
      if (ok) this._portraitLoadedKeys.add(key);
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
    }
  }

  async readRssi(sessionKey) {
    const session = this._client.getSession(sessionKey || this.state.currentSessionKey);
    if (!session) return;
    try {
      const rssi = await session.readRssi();
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      this.showToast(`RSSI: ${rssi} dBm`, 'info');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async broadcastSyncTime() {
    const en = this.state.locale === 'en';
    try {
      const report = await this._client.broadcast.syncTime();
      const okCount = report?.succeeded?.length ?? 0;
      const skipCount = report?.skipped?.length ?? 0;
      this.showToast(
        en ? `Broadcast time: ${okCount} ok, ${skipCount} skipped` : `广播对时完成：成功 ${okCount} 台，跳过 ${skipCount} 台`,
        'success',
      );
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async disconnectCurrent() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.disconnect();
      this.showToast(this.state.locale === 'en' ? 'Disconnected' : '已断开连接', 'info');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async executeHighRiskAction(action) {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      const opts = { confirmed: true };
      if (action === 'unbind') {
        await session.unbind(opts);
        this._healthBySession.delete(session.sessionKey);
      } else if (action === 'factoryReset') {
        await session.factoryReset(opts);
      } else if (action === 'reboot') {
        await session.reboot(opts);
      } else if (action === 'shutdown') {
        await session.shutdown(opts);
      } else if (action === 'clearData') {
        await session.clearData(opts);
        this._healthBySession.delete(session.sessionKey);
      }
      this.showToast(this.state.locale === 'en' ? 'Command executed' : '操作已执行', 'success');
      this._refreshDerivedViews();
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Tab 2: Health & Sync ====================

  setHealthRange(range) {
    this._emit({ healthRange: range });
    this._refreshDerivedViews();
  }

  async syncHealthData() {
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) {
      this.showToast(en ? 'Connect a device first' : '请先连接设备', 'error');
      return;
    }
    const key = session.sessionKey;
    const prev = this._healthBySession.get(key) || emptyHealthBucket();
    const next = {
      ...prev,
      steps: [...prev.steps],
      sleeps: [...prev.sleeps],
      sleepPoints: [...prev.sleepPoints],
      heartRates: [...prev.heartRates],
      spo2s: [...prev.spo2s],
      bloodPressures: [...prev.bloodPressures],
      temperatures: [...prev.temperatures],
      pressures: [...prev.pressures],
      hrvs: [...prev.hrvs],
      sports: [...prev.sports],
      committed: false,
    };

    const counts = { steps: 0, sleeps: 0, sleepPoints: 0, hr: 0, spo2: 0, bp: 0, hrv: 0, pressure: 0, sports: 0 };
    this._emit({ syncing: true, syncCommitted: false });

    try {
      await session.data.syncHealthData(
        {
          onStepsReceived: (r) => { next.steps.push(...r); counts.steps += r.length; },
          onSleepsReceived: (r) => { next.sleeps.push(...r); counts.sleeps += r.length; },
          onSleepPointsReceived: (r) => { next.sleepPoints.push(...r); counts.sleepPoints += r.length; },
          onHeartRatesReceived: (r) => { next.heartRates.push(...r); counts.hr += r.length; },
          onSpO2sReceived: (r) => { next.spo2s.push(...r); counts.spo2 += r.length; },
          onBloodPressuresReceived: (r) => { next.bloodPressures.push(...r); counts.bp += r.length; },
          onTemperaturesReceived: (r) => { next.temperatures.push(...r); },
          onPressuresReceived: (r) => { next.pressures.push(...r); counts.pressure += r.length; },
          onHrvsReceived: (r) => { next.hrvs.push(...r); counts.hrv += r.length; },
          onSportsReceived: (r) => { next.sports.push(...r); counts.sports += r.length; },
        },
        {
          commit: async () => {
            next.sleepFromPointsCount = counts.sleepPoints > 0
              ? aggregateSleepSessions([], next.sleepPoints).length
              : prev.sleepFromPointsCount;
            next.lastSyncAt = Date.now();
            next.committed = true;
            this._healthBySession.set(key, next);
          },
        },
      );
      if (!next.committed) {
        next.lastSyncAt = Date.now();
        this._healthBySession.set(key, next);
      }
      this._emit({ syncing: false, syncSummary: counts, syncCommitted: next.committed });
      this._refreshDerivedViews();
      this.showToast(en ? 'Sync done & commit() confirmed' : '同步完成并已 commit()', 'success');
    } catch (err) {
      this._emit({ syncing: false });
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async resetSyncCursor() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.data.resetSyncCursor();
      this._healthBySession.delete(session.sessionKey);
      this._refreshDerivedViews();
      this.showToast(this.state.locale === 'en' ? 'Sync cursor reset' : '同步游标已重置', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Tab 3: Measure & Sport ====================

  setMeasureSubTab(subTab) {
    this._emit({ measureSubTab: subTab });
  }

  selectMetric(metric) {
    const accent = metricAccent(metric);
    this._emit({
      selectedMetric: metric,
      measuring: false,
      measureDialState: 'idle',
      measureAccentColor: accent.color,
      measureAccentSoft: accent.soft,
      measureValueText: '--',
      measureUnitText: metricUnit(metric, this.state.locale),
      measureErrorText: '',
      measureStatusText: this.state.t.measureReady,
    });
  }

  _formatMeasureValue(metric, rec) {
    if (!rec) return '--';
    switch (metric) {
      case WSMetricType.heartRate: return rec.bpm != null ? String(rec.bpm) : '--';
      case WSMetricType.spO2: return rec.spo2Percent != null ? String(rec.spo2Percent) : '--';
      case WSMetricType.bloodPressure: return rec.systolicMmHg != null ? `${rec.systolicMmHg}/${rec.diastolicMmHg ?? '--'}` : '--';
      case WSMetricType.temperature: {
        const v = rec.bodyCelsius ?? rec.temperatureCelsius;
        return typeof v === 'number' ? v.toFixed(1) : '--';
      }
      case WSMetricType.pressure: return (rec.stressScore ?? rec.score) != null ? String(rec.stressScore ?? rec.score) : '--';
      case WSMetricType.hrv: return (rec.rmssdMs ?? rec.hrvMs) != null ? String(rec.rmssdMs ?? rec.hrvMs) : '--';
      case WSMetricType.bloodGlucose: {
        const g = rec.glucoseMmolL ?? rec.valueMmolL;
        return typeof g === 'number' ? g.toFixed(1) : '--';
      }
      default: return '--';
    }
  }

  async startSpotMeasure() {
    const session = this.getCurrentSession();
    const loc = this.state.locale;
    const t = getMpStrings(loc);
    if (!session) {
      this.showToast(loc === 'en' ? 'Connect a device first' : '请先连接设备', 'error');
      return;
    }
    const metric = this.state.selectedMetric;
    const accent = metricAccent(metric);
    this._measureGotRealtimeValue = false;
    this._emit({
      measuring: true,
      measureDialState: 'measuring',
      measureAccentColor: accent.color,
      measureAccentSoft: accent.soft,
      measureStatusText: loc === 'en' ? `Measuring ${metricLabel(metric, loc)}...` : `正在测量${metricLabel(metric, loc)}...`,
      measureValueText: '--',
      measureUnitText: metricUnit(metric, loc),
      measureErrorText: '',
    });

    const cb = {
      onRealtimeValue: (rec) => {
        const val = this._formatMeasureValue(metric, rec);
        if (val !== '--') this._measureGotRealtimeValue = true;
        this._emit({
          measureDialState: 'measuring',
          measureValueText: val,
          measureStatusText: loc === 'en' ? 'Measuring (live)...' : '测量中（实时值）',
        });
      },
      onCompleted: (rec) => {
        this._emit({
          measuring: false,
          measureDialState: 'completed',
          measureValueText: this._formatMeasureValue(metric, rec),
          measureStatusText: t.measureDone,
          measureErrorText: '',
        });
      },
      onFailed: (err) => {
        const code = err?.code ?? err?.errorCode;
        // Defensive guard for older SDK binaries: JW sends device-stop frame after emitting valid HR result
        if (
          (code === WSErrorCode.MEASURE_CANCELLED_BY_DEVICE || code === 'MEASURE_CANCELLED_BY_DEVICE') &&
          this._measureGotRealtimeValue
        ) {
          this._emit({
            measuring: false,
            measureDialState: 'completed',
            measureStatusText: t.measureDone,
            measureErrorText: '',
          });
          return;
        }
        this._emit({
          measuring: false,
          measureDialState: 'failed',
          measureStatusText: t.measureFailed,
          measureErrorText: formatError(err, loc),
        });
      },
    };

    try {
      const m = session.measure;
      if (metric === WSMetricType.heartRate) await m.startHeartRateMeasure(cb);
      else if (metric === WSMetricType.spO2) await m.startSpO2Measure(cb);
      else if (metric === WSMetricType.bloodPressure) await m.startBloodPressureMeasure(cb);
      else if (metric === WSMetricType.temperature) await m.startTemperatureMeasure(cb);
      else if (metric === WSMetricType.pressure) await m.startPressureMeasure(cb);
      else if (metric === WSMetricType.hrv) await m.startHrvMeasure(cb);
      else if (metric === WSMetricType.bloodGlucose) await m.startBloodGlucoseMeasure(cb);
    } catch (err) {
      this._emit({
        measuring: false,
        measureDialState: 'failed',
        measureStatusText: t.measureStartFailed,
        measureErrorText: formatError(err, loc),
      });
    }
  }

  async stopSpotMeasure() {
    const session = this.getCurrentSession();
    if (!session) return;
    const metric = this.state.selectedMetric;
    try {
      const m = session.measure;
      if (metric === WSMetricType.heartRate) await m.stopHeartRateMeasure();
      else if (metric === WSMetricType.spO2) await m.stopSpO2Measure();
      else if (metric === WSMetricType.bloodPressure) await m.stopBloodPressureMeasure();
      else if (metric === WSMetricType.temperature) await m.stopTemperatureMeasure();
      else if (metric === WSMetricType.pressure) await m.stopPressureMeasure();
      else if (metric === WSMetricType.hrv) await m.stopHrvMeasure();
      else if (metric === WSMetricType.bloodGlucose) await m.stopBloodGlucoseMeasure();
      this._emit({
        measuring: false,
        measureDialState: 'idle',
        measureStatusText: this.state.t.measureStopped,
      });
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  _formatHrAlert(alert) {
    if (!alert) {
      this._emit({ hrAlert: null, hrAlertText: '' });
      return;
    }
    const t = this.state.t;
    const on = Boolean(alert.highEnabled ?? alert.enabled);
    const highVal = alert.highBpm ?? alert.highThresholdBpm;
    const text = `${t.hrAlertPrefix}: ${on ? t.enabledText : t.disabledText} · ${t.highLimitPrefix} ${highVal != null ? highVal : '—'} bpm`;
    this._emit({ hrAlert: alert, hrAlertText: text });
  }

  async loadAutoMeasures() {
    const session = this.getCurrentSession();
    if (!session) return;
    const loc = this.state.locale;
    try {
      const list = await session.measure.readAllAutoMeasures();
      const alert = await session.measure.readHeartRateAlert().catch(() => null);
      this._emit({
        autoMeasures: (list || []).map((item) => ({
          ...item,
          label: metricLabel(item.metric, loc),
          intervalText: item.intervalMinutes != null ? String(item.intervalMinutes) : '30',
        })),
      });
      this._formatHrAlert(alert);
    } catch (err) {
      this.showToast(formatError(err, loc), 'error');
    }
  }

  async toggleAutoMeasure(metric, enabled, intervalMinutes = 30) {
    const session = this.getCurrentSession();
    if (!session) return;
    const params = { enabled, intervalMinutes };
    try {
      const m = session.measure;
      if (metric === WSMetricType.heartRate) await m.setHeartRateAutoMeasure(params);
      else if (metric === WSMetricType.spO2) await m.setSpO2AutoMeasure(params);
      else if (metric === WSMetricType.bloodPressure) await m.setBloodPressureAutoMeasure(params);
      else if (metric === WSMetricType.temperature) await m.setTemperatureAutoMeasure(params);
      else if (metric === WSMetricType.pressure) await m.setPressureAutoMeasure(params);
      else if (metric === WSMetricType.hrv) await m.setHrvAutoMeasure(params);
      await this.loadAutoMeasures();
      this.showToast(this.state.locale === 'en' ? 'Auto monitor updated' : '自动监测已更新', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  selectSport(sportType) {
    this._emit({ selectedSport: sportType });
  }

  _applySportState(st) {
    const runState = st?.runState || st?.state || WSSportRunState.idle;
    const dur = st?.activeDurationSec ?? st?.durationSec ?? this.state.sportDurationSec;
    this._emit({
      sportRunState: runState,
      sportRunLabel: sportRunStateLabel(runState, this.state.locale),
      sportDurationSec: dur,
      sportDurationText: formatDuration(dur),
    });
  }

  async loadSportCapabilities() {
    const session = this.getCurrentSession();
    if (!session) return;
    const loc = this.state.locale;
    try {
      const list = await session.sport.readSupportedSports();
      if (Array.isArray(list) && list.length > 0) {
        // Deduplicate sport types (multiple vendor codes may map to the same WSSportType)
        const unique = Array.from(new Set(list.filter((st) => st != null && st !== 0 && st !== WSSportType.unknown)));
        const sliced = unique.slice(0, 24);
        if (sliced.length > 0) {
          this._emit({
            supportedSports: sliced,
            sportChips: sliced.map((st) => ({ type: st, label: sportLabel(st, loc) })),
            selectedSport: sliced.includes(this.state.selectedSport) ? this.state.selectedSport : sliced[0],
          });
        }
      }
      if (this.state.canControlSport) {
        const st = await session.sport.querySportState().catch(() => null);
        if (st) this._applySportState(st);
      }
    } catch (err) {
      this.showToast(formatError(err, loc), 'error');
    }
  }

  async startSport() {
    const session = this.getCurrentSession();
    if (!session) return;
    if (!this.state.canControlSport) {
      this.showToast(this.state.t.sportUnsupportedToast, 'error');
      return;
    }
    try {
      await session.sport.startSport(this.state.selectedSport);
      await session.sport.setRealtimeSubscribed(true).catch(() => null);
      this._emit({
        sportRunState: WSSportRunState.running,
        sportRunLabel: sportRunStateLabel(WSSportRunState.running, this.state.locale),
        sportDurationSec: 0,
        sportDurationText: '00:00',
      });
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async pauseSport() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.sport.pauseSport();
      this._emit({ sportRunState: WSSportRunState.paused, sportRunLabel: sportRunStateLabel(WSSportRunState.paused, this.state.locale) });
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async resumeSport() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.sport.resumeSport();
      this._emit({ sportRunState: WSSportRunState.running, sportRunLabel: sportRunStateLabel(WSSportRunState.running, this.state.locale) });
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async stopSport() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.sport.stopSport();
      this._emit({ sportRunState: WSSportRunState.ended, sportRunLabel: sportRunStateLabel(WSSportRunState.ended, this.state.locale) });
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Tab 4: Settings & Interact ====================

  async syncTime() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.settings.syncTime();
      this.showToast(this.state.locale === 'en' ? 'Time synced' : '设备时间同步成功', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async toggleFindDevice() {
    const session = this.getCurrentSession();
    if (!session) return;
    const next = !this.state.findingDevice;
    const en = this.state.locale === 'en';
    try {
      await session.interact.findDevice(next);
      this._emit({ findingDevice: next });
      this.showToast(next ? (en ? 'Device ringing' : '设备正在响铃/震动') : (en ? 'Stopped finding' : '已停止查找设备'), 'info');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async toggleCameraMode() {
    const session = this.getCurrentSession();
    if (!session) return;
    const next = !this.state.cameraModeOpen;
    const en = this.state.locale === 'en';
    try {
      await session.interact.setCameraMode(next);
      this._emit({ cameraModeOpen: next });
      this.showToast(next ? (en ? 'Camera mode on' : '已进入遥控拍照模式') : (en ? 'Camera mode off' : '已退出遥控拍照'), 'info');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async pushTestMessage() {
    const session = this.getCurrentSession();
    if (!session) return;
    const en = this.state.locale === 'en';
    try {
      await session.interact.pushMessage({
        channel: WSAppChannel.wechat,
        title: 'WS Demo',
        content: en ? 'Mini Program test message' : '小程序测试消息推送',
        timestampSec: Math.floor(Date.now() / 1000),
      });
      this.showToast(en ? 'Message pushed' : '测试消息已推送', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async loadSettingsOverview() {
    const session = this.getCurrentSession();
    if (!session) return;
    const loc = this.state.locale;
    const alarms = await session.settings.readAlarms().catch(() => ({ alarms: [] }));
    const goals = await session.settings.readGoals().catch(() => null);
    const language = await session.settings.readLanguage().catch(() => null);
    const channelsRaw = await session.interact.readSupportedMessageChannels().catch(() => []);
    const channels = Array.from(channelsRaw || []);
    const notif = await session.interact.readNotificationConfig().catch(() => null);
    const stepGoal = goals?.stepGoal ?? goals?.steps;
    this._emit({
      alarms: alarms?.alarms || [],
      goals,
      stepGoalText: stepGoal != null ? String(stepGoal) : '—',
      language,
      supportedChannels: channels.map((ch) => ({
        channel: ch,
        label: channelLabel(ch, loc),
        enabled: Boolean(notif?.enabledChannels?.includes?.(ch) || notif?.channels?.[ch]),
      })),
      notificationConfig: notif,
    });
  }

  async setLanguage(lang = WSLanguage.zhHans) {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.settings.setLanguage(lang);
      this._emit({ language: lang });
      this.showToast(this.state.locale === 'en' ? 'Language updated' : '语言设置已下发', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async addQuickAlarm() {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      const nextId = (this.state.alarms.length > 0 ? Math.max(...this.state.alarms.map((a) => a.alarmId || 0)) + 1 : 1);
      await session.settings.addAlarm({
        alarmId: nextId,
        hour: 8,
        minute: 30,
        enabled: true,
        repeatDays: [1, 2, 3, 4, 5],
        label: 'WS Alarm',
      });
      await this.loadSettingsOverview();
      this.showToast(this.state.locale === 'en' ? 'Added 08:30 weekday alarm' : '已新增 08:30 工作日闹钟', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async deleteAlarm(alarmId) {
    const session = this.getCurrentSession();
    if (!session) return;
    try {
      await session.settings.deleteAlarm(alarmId);
      await this.loadSettingsOverview();
      this.showToast(this.state.locale === 'en' ? 'Alarm deleted' : '闹钟已删除', 'info');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async dispose() {
    if (this._scanThrottleTimer) {
      clearTimeout(this._scanThrottleTimer);
      this._scanThrottleTimer = null;
    }
    this._clientUnsubs.forEach((fn) => fn());
    this._clientUnsubs = [];
    for (const unsubs of this._sessionUnsubs.values()) {
      unsubs.forEach((fn) => fn());
    }
    this._sessionUnsubs.clear();
    await this._client.dispose().catch(() => null);
  }
}
