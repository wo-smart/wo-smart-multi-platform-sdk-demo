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
  formatDateTimeShort,
} from './display_labels.js';
import {
  DeviceCategory,
  DEVICE_CATEGORIES,
  categoryFromDeviceType,
  getCategoryMeta,
} from './device_category.js';
import { buildCapabilityMatrix, canSpotMeasure, accessState } from './capability_gate.js';
import { resolveCmRingCapabilities } from './cm_ring_capabilities.js';
import {
  aggregateSleepSessions,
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
} from './health_dashboard.js';
import {
  ALL_SPORT_CODES,
  getSportCategories,
  buildSportPickerItems,
} from './sport_names.js';
import { getMpStrings } from './i18n.js';
import {
  AVATAR_PRESETS,
  loadStoredUserProfile,
  saveStoredUserProfile,
  computeProfileDerived,
} from './user_profile.js';

export const SPOT_METRICS = [
  WSMetricType.heartRate,
  WSMetricType.spO2,
  WSMetricType.pressure,
  WSMetricType.hrv,
  WSMetricType.temperature,
  WSMetricType.bloodPressure,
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
    syncSummary: null,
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
    this.userId = options.userId || 'fitkeep_user';
    this._storage = options.storage || null;
    this._client = options.client || createWSBleClient(options.runtime ? { runtime: options.runtime } : undefined);
    this._transport = options.transport || null;
    this._initConfig = options.initConfig || { logLevel: 'info' };
    this._listeners = new Set();
    this._clientUnsubs = [];
    this._sessionUnsubs = new Map();
    this._lastPhaseByKey = new Map();
    this._refreshingPortraitKeys = new Set();
    this._portraitLoadedKeys = new Set();
    this._autoTimeSyncedKeys = new Set();
    this._autoProfileSyncedKeys = new Set();
    this._autoHealthSyncedKeys = new Set();
    this._healthBySession = new Map();
    this._measureGotRealtimeByMetric = new Map();
    this._measureStateByMetric = new Map();
    this._activeMeasureMetric = null;
    this._rawScanDevices = [];
    this._rawScanMap = new Map();
    this._knownNamesByKey = new Map();
    this._pendingScanDevices = null;
    this._lastScanEmitMs = 0;
    this._scanThrottleTimer = null;

    const locale = options.locale === 'en' ? 'en' : 'zh';
    const t = getMpStrings(locale);
    const defaultCategory = DeviceCategory.watch;
    const catMeta = getCategoryMeta(defaultCategory, locale);
    const initialProfile = loadStoredUserProfile(this._storage);
    const initialProfileDerived = computeProfileDerived(initialProfile, locale);

    this.state = {
      sdkVersion: String(WS_SDK_VERSION || '1.1.5').split('+')[0],
      theme: 'light',
      locale,
      t,
      initialized: false,
      adapterState: WSBleAdapterState.unknown,
      adapterText: adapterLabel(WSBleAdapterState.unknown, locale),
      bluetoothOn: false,
      bluetoothPillText: adapterLabel(WSBleAdapterState.unknown, locale),

      // V2 2-Tab & Multi-Category Navigation
      activeTab: 'device',
      overlayOpen: false,
      activeCategory: defaultCategory,
      categorySubTabs: {
        [DeviceCategory.watch]: 0,
        [DeviceCategory.ring]: 0,
        [DeviceCategory.screenlessBand]: 0,
      },
      activeSubTab: 0,
      workspaceCategoryMeta: catMeta,
      categoryCards: this._buildCategoryCards([], defaultCategory, locale),
      tab2Title: catMeta.title,
      tab2Sub: t.offlinePreview,
      tab2Online: false,
      tab2Emoji: catMeta.emoji,

      // Scan & Sessions
      scanning: false,
      scanDevices: [],
      sessions: [],
      workspaceSessions: [],
      onlineCount: 0,
      currentSessionKey: null,
      currentSession: null,
      capabilities: null,
      capabilityMatrix: [],
      forceBindPrompt: null,
      toastMessage: '',
      toastTone: 'info',

      // Health Data Sub-Tab (Scheme 1: 8-Chart Single-Page Stream)
      historyDays: 1,
      historyOffset: 0,
      windowLabel: formatWindowLabel(1, 0, locale),
      canStepForward: false,
      syncing: false,
      syncCommitted: false,
      syncSummary: null,
      sleepPointsAggregated: 0,
      stepChart: buildStepChart([], 1, 0),
      sleepChart: null,
      sleepDailyBars: buildSleepDailyBars([], 1, 0),
      hrChart: null,
      hrDayRanges: buildHeartRateDayRanges([], 1, 0),
      spo2Chart: buildSpo2Chart([], 1, 0),
      bpChart: buildBloodPressureChart([], 1, 0),
      tempChart: buildTemperatureChart([], 1, 0),
      stressChart: buildStressChart([], 1, 0),
      hrvChart: buildHrvChart([], 1, 0),
      vitals: buildLatestVitals({}),
      showBp: true,
      showTemp: true,
      showStress: true,
      showHrv: false,

      // Spot Measure & Auto Monitor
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
      autoMeasures: [],
      hrAlert: null,
      hrAlertText: '',

      // Sport Sub-Tab & 8-Category Picker & History
      supportedSports: [...ALL_SPORT_CODES],
      sportCategories: getSportCategories(locale),
      selectedSport: WSSportType.running || 7,
      selectedSportName: sportLabel(WSSportType.running || 7, locale),
      sportRunState: WSSportRunState.idle,
      sportRunLabel: sportRunStateLabel(WSSportRunState.idle, locale),
      sportDurationSec: 0,
      sportDurationText: '00:00',
      sportHr: '--',
      sportSteps: '0',
      sportDistanceKm: '0.00',
      sportCalories: '0',
      canControlSport: false,
      sportHistory: [],

      // Settings & Interact
      watchFaceCount: 0,
      activeWatchFaceIndex: 0,
      findingDevice: false,
      cameraModeOpen: false,
      lastInteractNotice: '',
      alarms: [],
      supportedChannels: [],
      notificationConfig: null,
      goals: { steps: initialProfile.stepGoal },
      stepGoalText: String(initialProfile.stepGoal),
      userProfile: initialProfile,
      profileDerived: initialProfileDerived,
      userProfileText: initialProfileDerived.summaryText,
      avatarPresets: AVATAR_PRESETS,
      profileLastSyncedText: '',
      devicePrefs: {
        wearingWrist: 'left',
        raiseToWake: true,
        screenDurationSec: 5,
        sedentaryEnabled: true,
        drinkWaterEnabled: false,
        dndEnabled: false,
      },
      language: null,
      canAlarm: accessState(null, locale),
      canLanguage: accessState(null, locale),
      canFindDevice: false,
      canCamera: false,
      canNotifications: false,
      alarmSupported: false,
      showWatchAlarm: true,
      showFindDevice: true,
      showCamera: true,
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
    if (typeof wx !== 'undefined' && message) {
      wx.showToast?.({
        title: String(message).slice(0, 32),
        icon: tone === 'success' ? 'success' : 'none',
        duration: 2400,
      });
    }
  }

  clearToast() {
    if (this.state.toastMessage) {
      this._emit({ toastMessage: '' });
    }
  }

  setActiveTab(tab) {
    if (tab !== 'device' && tab !== 'workspace' && tab !== 'me') return;
    if (this.state.activeTab !== tab) {
      this._emit({ activeTab: tab });
    }
  }

  setOverlayOpen(open) {
    const next = Boolean(open);
    if (this.state.overlayOpen !== next) {
      this._emit({ overlayOpen: next });
    }
  }

  selectCategory(category) {
    if (!DEVICE_CATEGORIES.includes(category)) return;
    const catSessions = this.state.sessions.filter((s) => s.category === category);
    const currentInCat = catSessions.find((s) => s.sessionKey === this.state.currentSessionKey);
    const nextSession = currentInCat || catSessions.find((s) => s.isReady) || catSessions[0] || null;
    const activeSubTab = this.state.categorySubTabs[category] ?? 0;

    this.state = {
      ...this.state,
      activeCategory: category,
      activeSubTab,
      currentSessionKey: nextSession ? nextSession.sessionKey : null,
      currentSession: nextSession,
    };
    this._refreshDerivedViews();
  }

  setCategorySubTab(index) {
    const cat = this.state.activeCategory;
    const nextMap = { ...this.state.categorySubTabs, [cat]: index };
    this._emit({ categorySubTabs: nextMap, activeSubTab: index });

    if (cat === DeviceCategory.watch || cat === DeviceCategory.ring) {
      if (index === 1) this.loadAutoMeasures(false);
      else if (index === 2) this.loadSportCapabilities(false);
      else if (index === 3) this.loadSettingsOverview();
    } else if (cat === DeviceCategory.screenlessBand) {
      if (index === 1) this.loadSportCapabilities(false);
      else if (index === 2) this.loadSettingsOverview();
    }
  }

  toggleTheme() {
    const next = this.state.theme === 'dark' ? 'light' : 'dark';
    this._emit({ theme: next });
  }

  toggleLocale() {
    const next = this.state.locale === 'en' ? 'zh' : 'en';
    const t = getMpStrings(next);
    const derived = computeProfileDerived(this.state.userProfile, next);
    this._emit({
      locale: next,
      t,
      profileDerived: derived,
      userProfileText: derived.summaryText,
      adapterText: adapterLabel(this.state.adapterState, next),
      measureUnitText: metricUnit(this.state.selectedMetric, next),
      sportRunLabel: sportRunStateLabel(this.state.sportRunState, next),
      sportCategories: getSportCategories(next),
      selectedSportName: sportLabel(this.state.selectedSport, next),
      windowLabel: formatWindowLabel(this.state.historyDays, this.state.historyOffset, next),
    });
    this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
    this._formatHrAlert(this.state.hrAlert);
  }

  syncNavigationBar(pageKey, customTitle = '') {
    if (typeof wx === 'undefined') return;
    const t = this.state.t || getMpStrings(this.state.locale);
    const titleMap = {
      device: t.navDevice,
      workspace: this.state.workspaceCategoryMeta?.title || t.navWorkspace,
      me: t.navMe || t.tabMe,
      scan: t.navScan,
      sportDetail: t.navSportDetail,
      healthDetail: t.navHealthDetail,
      settingsDetail: t.navSettingsDetail,
      meDetail: t.navMe || t.tabMe,
    };
    const title = customTitle || titleMap[pageKey];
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
        this._emit({
          adapterState,
          adapterText: adapterLabel(adapterState, this.state.locale),
          bluetoothOn: adapterState === WSBleAdapterState.poweredOn,
          bluetoothPillText: this._formatBluetoothPill(adapterState, this.state.onlineCount, this.state.locale),
        });
      }),
      this._client.onScanResults((devices) => {
        this._scheduleScanUpdate(devices);
      }),
      this._client.onScanError((err) => {
        this._emit({ scanning: false });
        this.showToast(formatError(err, this.state.locale), 'error');
      }),
      this._client.onSessionsChanged(() => {
        this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      }),
      this._client.onAnyDeviceInteractEvent((env) => {
        const ev = env?.event;
        if (!ev) return;
        const en = this.state.locale === 'en';
        const notice = ev.type === 'cameraShutter'
          ? (en ? 'Remote camera shutter triggered' : '收到设备遥控快门触发')
          : ev.type === 'findPhoneStart'
            ? (en ? 'Device is finding phone' : '设备正在查找手机')
            : `${en ? 'Event' : '设备交互'}: ${ev.type}`;
        this._emit({ lastInteractNotice: notice });
      }),
    );

    const adapterState = this._client.adapterState || WSBleAdapterState.unknown;
    this._emit({
      initialized: true,
      adapterState,
      adapterText: adapterLabel(adapterState, this.state.locale),
      bluetoothOn: adapterState === WSBleAdapterState.poweredOn,
      bluetoothPillText: this._formatBluetoothPill(adapterState, 0, this.state.locale),
    });
    this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
  }

  _formatBluetoothPill(adapterState, onlineCount, locale) {
    const en = locale === 'en';
    if (adapterState === WSBleAdapterState.poweredOn) {
      return en ? `Bluetooth On · ${onlineCount} Online` : `蓝牙已开启 · ${onlineCount} 台在线`;
    }
    return adapterLabel(adapterState, locale);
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

  _buildCategoryCards(sessionCards, activeCategory, locale) {
    const t = getMpStrings(locale);
    const en = locale === 'en';
    const result = {};
    for (const cat of DEVICE_CATEGORIES) {
      const meta = getCategoryMeta(cat, locale);
      const list = sessionCards.filter((s) => s.category === cat);
      const readyList = list.filter((s) => s.isReady);
      const primary = readyList[0] || list[0] || null;
      const summaryText = readyList.length > 0
        ? readyList.slice(0, 2).map((c) => `${c.name}${c.batteryPercent != null ? ` (${c.batteryPercent}%)` : ''}`).join(' · ')
        : '';
      let actionLabel = t.openModule;
      if (readyList.length > 1) {
        actionLabel = en ? `${readyList.length} Online ›` : `${readyList.length} 台在线 ›`;
      } else if (primary) {
        actionLabel = `${primary.name} ›`;
      }
      const badgeText = readyList.length > 1
        ? String(readyList.length)
        : (primary?.batteryPercent != null ? `${primary.batteryPercent}%` : (readyList.length > 0 ? '●' : ''));

      result[cat] = {
        ...meta,
        selected: cat === activeCategory,
        onlineCount: readyList.length,
        hasOnline: readyList.length > 0,
        primaryName: primary ? primary.name : '',
        primaryBattery: primary?.batteryText || '',
        summaryText,
        actionLabel,
        badgeText,
        placeholderHint: t.notConnectedPreview,
      };
    }
    return result;
  }

  _syncSessions(snapshots = []) {
    const loc = this.state.locale;
    const t = getMpStrings(loc);
    const cards = snapshots.map((rawSnap) => {
      const liveSession = rawSnap?.sessionKey ? this._client.getSession(rawSnap.sessionKey) : null;
      const snap = rawSnap?.state ? rawSnap : (liveSession ? this._sessionToSnapshot(liveSession) : rawSnap);
      const state = snap.state || {};
      const phase = state.phase || snap.phase || WSSessionPhase.idle;
      const info = state.deviceInfo;
      const bat = state.battery;
      const hasBattery = bat != null && typeof bat.percent === 'number' && !Number.isNaN(bat.percent);
      const fallbackBattery = !hasBattery && typeof snap.batteryPercentage === 'number' && !Number.isNaN(snap.batteryPercentage)
        ? snap.batteryPercentage
        : null;
      const batteryPercent = hasBattery ? bat.percent : fallbackBattery;
      const chargingStr = bat ? chargingLabel(bat.chargingState, loc) : '';
      const hasRssi = typeof state.rssi === 'number' && !Number.isNaN(state.rssi);
      const knownName =
        this._knownNamesByKey.get(snap.sessionKey) ||
        this._knownNamesByKey.get(snap.deviceId) ||
        (snap.mac ? this._knownNamesByKey.get(snap.mac) : null);
      const name = displayText(
        info?.name,
        displayText(knownName, displayText(info?.mac || snap.mac, displayText(snap.deviceId, loc === 'en' ? 'Unnamed' : '未命名设备'))),
      );
      const category = categoryFromDeviceType(snap.deviceType || info?.deviceType);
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
        category,
        phase,
        phaseText: phaseLabel(phase, loc),
        isReady: phase === WSSessionPhase.ready,
        batteryPercent,
        batteryText: batteryPercent != null ? `${batteryPercent}%` : '--',
        batteryDetailText: batteryPercent != null ? `${batteryPercent}%${chargingStr ? ' ' + chargingStr : ''}` : '—',
        chargingText: chargingStr,
        isCharging: bat ? (bat.chargingState === 'charging' || bat.chargingState === 'full') : false,
        rssi: hasRssi ? state.rssi : null,
        rssiText: hasRssi ? `${state.rssi} dBm` : t.readRssi,
        requiredAuthAction: state.requiredAuthAction || WSAuthAction.none,
      };
    });

    const activeCategory = this.state.activeCategory;
    const catCards = cards.filter((c) => c.category === activeCategory);
    let currentKey = this.state.currentSessionKey;
    if (!currentKey || !catCards.some((c) => c.sessionKey === currentKey)) {
      const preferred = catCards.find((c) => c.isReady) || catCards[0] || null;
      currentKey = preferred ? preferred.sessionKey : null;
    }

    const activeKeys = new Set(cards.map((c) => c.sessionKey));
    for (const [key, unsubs] of this._sessionUnsubs.entries()) {
      if (!activeKeys.has(key)) {
        unsubs.forEach((fn) => fn());
        this._sessionUnsubs.delete(key);
        this._lastPhaseByKey.delete(key);
        this._portraitLoadedKeys.delete(key);
        this._refreshingPortraitKeys.delete(key);
        this._autoTimeSyncedKeys.delete(key);
        this._autoProfileSyncedKeys.delete(key);
        this._autoHealthSyncedKeys.delete(key);
      }
    }

    for (const rawSnap of snapshots) {
      const session = rawSnap?.sessionKey ? this._client.getSession(rawSnap.sessionKey) : null;
      if (session) {
        this._observeSession(session);
        this._maybePromptAuth(this._sessionToSnapshot(session));
      } else {
        this._maybePromptAuth(rawSnap);
      }
    }

    const readyCount = cards.filter((c) => c.isReady).length;
    const currentCard = catCards.find((c) => c.sessionKey === currentKey) || null;
    // Stage base session fields on state without emitting yet; _refreshDerivedViews() emits once atomically to avoid double setData flashing.
    this.state = {
      ...this.state,
      sessions: cards,
      workspaceSessions: catCards,
      onlineCount: readyCount,
      bluetoothPillText: this._formatBluetoothPill(this.state.adapterState, readyCount, loc),
      currentSessionKey: currentKey,
      currentSession: currentCard,
    };
    this._refreshDerivedViews();
  }

  _observeSession(session) {
    if (this._sessionUnsubs.has(session.sessionKey)) return;
    this._lastPhaseByKey.set(session.sessionKey, session.state?.phase);

    const handleReadyTransition = () => {
      const key = session.sessionKey;
      this._applyCmRingCapabilitiesIfNeeded(session);
      const shouldAutoInit = !this._autoTimeSyncedKeys.has(key);
      if (shouldAutoInit) {
        this._autoTimeSyncedKeys.add(key);
      }
      const shouldAutoProfile = Boolean(this.state.userProfile?.autoSyncOnConnect) && !this._autoProfileSyncedKeys.has(key);
      if (shouldAutoProfile) {
        this._autoProfileSyncedKeys.add(key);
      }
      Promise.resolve().then(async () => {
        if (shouldAutoInit) {
          await session.settings?.syncTime?.().catch(() => null);
        }
        if (shouldAutoProfile) {
          await this._pushProfileToSession(session);
        }
        await this.refreshPortrait(false, key);
        if (key === this.state.currentSessionKey) {
          await this._probeActiveSportState(session);
        }
        if (!this._autoHealthSyncedKeys.has(key) && session.state?.phase === WSSessionPhase.ready) {
          this._autoHealthSyncedKeys.add(key);
          if (key === this.state.currentSessionKey && !this.state.syncing) {
            await this.syncHealthData({ silent: true });
          }
        }
      });
    };

    if (session.state?.phase === WSSessionPhase.ready) {
      handleReadyTransition();
    }

    const unsubState = session.onStateChanged((st) => {
      const prevPhase = this._lastPhaseByKey.get(session.sessionKey);
      this._lastPhaseByKey.set(session.sessionKey, st.phase);
      if (st.phase !== WSSessionPhase.ready) {
        this._portraitLoadedKeys.delete(session.sessionKey);
        this._autoTimeSyncedKeys.delete(session.sessionKey);
        this._autoProfileSyncedKeys.delete(session.sessionKey);
        this._autoHealthSyncedKeys.delete(session.sessionKey);
      }
      // Note: WSSession._updateState immediately triggers client.onSessionsChanged right after onStateChanged,
      // so we avoid calling _syncSessions twice per transition (eliminates rapid UI flashing).
      if (prevPhase !== WSSessionPhase.ready && st.phase === WSSessionPhase.ready) {
        handleReadyTransition();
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
    const targetCard = this.state.sessions.find((c) => c.sessionKey === sessionKey) || null;
    const patch = {
      currentSessionKey: targetCard ? sessionKey : null,
      currentSession: targetCard,
    };
    if (targetCard && targetCard.category !== this.state.activeCategory) {
      patch.activeCategory = targetCard.category;
      patch.activeSubTab = this.state.categorySubTabs[targetCard.category] ?? 0;
    }
    this.state = { ...this.state, ...patch };
    this._refreshDerivedViews();
  }

  _refreshDerivedViews() {
    const loc = this.state.locale;
    const t = getMpStrings(loc);
    const cat = this.state.activeCategory;
    const catMeta = getCategoryMeta(cat, loc);
    const workspaceSessions = this.state.sessions.filter((s) => s.category === cat);
    const currentCard = workspaceSessions.find((s) => s.sessionKey === this.state.currentSessionKey)
      || workspaceSessions.find((s) => s.isReady)
      || workspaceSessions[0]
      || null;
    const currentKey = currentCard ? currentCard.sessionKey : null;

    const session = currentKey ? this._client.getSession(currentKey) : null;
    const caps = session?.capabilities || session?.state?.capabilities || null;
    const matrix = buildCapabilityMatrix(caps, loc);
    const alarmSupported = Boolean(
      caps && (caps.alarm?.read || caps.alarm?.write || caps.alarm?.readable || caps.alarm?.writable),
    );
    const showWatchAlarm = !caps || alarmSupported;
    const showFindDevice = !caps || Boolean(caps.findDevice);
    const showCamera = !caps || Boolean(caps.camera);

    const spotMetrics = SPOT_METRICS
      .filter((m) => {
        if (m === WSMetricType.bloodPressure || m === WSMetricType.bloodGlucose) {
          return canSpotMeasure(caps, m);
        }
        return true;
      })
      .map((m) => ({
        metric: m,
        label: metricLabel(m, loc),
        unit: metricUnit(m, loc),
        supported: canSpotMeasure(caps, m),
      }));

    const days = this.state.historyDays;
    const offset = this.state.historyOffset;
    const isCurrentReady = Boolean(currentCard && currentCard.isReady);
    const bucket = (isCurrentReady && currentKey && this._healthBySession.get(currentKey)) || emptyHealthBucket();
    const allSleeps = aggregateSleepSessions(bucket.sleeps, bucket.sleepPoints);

    const stepChart = buildStepChart(bucket.steps, days, offset, this.state.userProfile?.stepGoal || 8000);
    const sleepChart = buildSleepChart(allSleeps, days, offset);
    const sleepDailyBars = buildSleepDailyBars(allSleeps, days, offset);
    const hrChart = buildHeartRateChart(bucket.heartRates, days, offset);
    const hrDayRanges = buildHeartRateDayRanges(bucket.heartRates, days, offset);
    const spo2Chart = buildSpo2Chart(bucket.spo2s, days, offset);
    const bpChart = buildBloodPressureChart(bucket.bloodPressures, days, offset);
    const tempChart = buildTemperatureChart(bucket.temperatures, days, offset);
    const stressChart = buildStressChart(bucket.pressures, days, offset);
    const hrvChart = buildHrvChart(bucket.hrvs, days, offset);
    const vitals = buildLatestVitals(bucket);

    const capEnabled = (c) => Boolean(c && (c.enabled ?? c.supported));
    const showBp = (caps != null && capEnabled(caps.bloodPressure)) || bpChart.hasData;
    const showTemp = caps == null || capEnabled(caps.temperature) || tempChart.hasData;
    const showStress = caps == null || capEnabled(caps.pressure) || stressChart.hasData;
    const showHrv = cat !== DeviceCategory.watch || capEnabled(caps?.hrv) || hrvChart.hasData;

    const categoryCards = this._buildCategoryCards(this.state.sessions, cat, loc);
    const tab2Title = currentCard ? `${catMeta.shortTitle} · ${currentCard.name}` : catMeta.title;
    const tab2Online = Boolean(currentCard && currentCard.isReady);
    const tab2Sub = tab2Online
      ? `${t.onlineText}${currentCard.batteryPercent != null ? ` · ${currentCard.batteryPercent}%` : ''}`
      : (currentCard && currentCard.phase && currentCard.phase !== WSSessionPhase.idle && currentCard.phase !== WSSessionPhase.disconnected
          ? currentCard.phaseText
          : t.offlinePreview);

    const sportHistory = [...(bucket.sports || [])]
      .sort((a, b) => (b.startTimeSec || 0) - (a.startTimeSec || 0))
      .map((sp, idx) => {
        const dur = (sp.sportsTimeSec > 0 ? sp.sportsTimeSec : null)
          ?? (sp.totalTimeSec > 0 ? sp.totalTimeSec : null)
          ?? (sp.durationSec > 0 ? sp.durationSec : null)
          ?? Math.max(0, (sp.endTimeSec || 0) - (sp.startTimeSec || 0));
        return {
          sportId: sp.sportId || `${sp.startTimeSec || 0}_${idx}`,
          sportName: sportLabel(sp.sportType, loc),
          startTimeText: formatDateTimeShort(sp.startTimeSec),
          durationText: formatDuration(dur),
          calories: Math.round(sp.caloriesKcal || 0),
          distanceKm: ((sp.distanceMeters || 0) / 1000).toFixed(2),
          avgHr: sp.avgHeartRateBpm || 0,
        };
      });

    this._emit({
      currentSessionKey: currentKey,
      currentSession: currentCard,
      workspaceSessions,
      workspaceCategoryMeta: catMeta,
      categoryCards,
      tab2Title,
      tab2Sub,
      tab2Online,
      tab2Emoji: catMeta.emoji,
      capabilities: caps,
      capabilityMatrix: matrix,
      spotMetrics,
      canControlSport: Boolean(caps?.controlDeviceSport),
      canAlarm: accessState(caps?.alarm, loc),
      canLanguage: accessState(caps?.language, loc),
      canFindDevice: Boolean(caps?.findDevice),
      canCamera: Boolean(caps?.camera),
      canNotifications: Boolean(caps?.notifications),
      alarmSupported,
      showWatchAlarm,
      showFindDevice,
      showCamera,
      syncCommitted: bucket.committed,
      syncSummary: isCurrentReady ? (bucket.syncSummary || null) : null,
      sleepPointsAggregated: bucket.sleepFromPointsCount,
      windowLabel: formatWindowLabel(days, offset, loc),
      canStepForward: offset < 0,
      stepChart,
      sleepChart,
      sleepDailyBars,
      hrChart,
      hrDayRanges,
      spo2Chart,
      bpChart,
      tempChart,
      stressChart,
      hrvChart,
      vitals,
      showBp,
      showTemp,
      showStress,
      showHrv,
      sportHistory,
    });
  }

  getWorkoutDetail(sportId) {
    if (!this.state.currentSession?.isReady) return null;
    const bucket = (this.state.currentSessionKey && this._healthBySession.get(this.state.currentSessionKey)) || null;
    if (!bucket || !Array.isArray(bucket.sports)) return null;
    const found = bucket.sports.find((sp, idx) => (sp.sportId || `${sp.startTimeSec || 0}_${idx}`) === sportId)
      || bucket.sports[0]
      || null;
    const deviceName = this.state.currentSession?.name || this.state.workspaceCategoryMeta?.title || '';
    return buildWorkoutDetail(found, deviceName, this.state.locale);
  }

  getSportPickerItems(category = 'all') {
    return buildSportPickerItems(this.state.supportedSports, category, this.state.locale);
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
    const merged = mergeStableScanDevices(this._rawScanDevices || [], incoming).slice(0, 120);
    this._rawScanDevices = merged;
    this._rawScanMap.clear();
    const loc = this.state.locale;
    const uiRows = merged.map((d) => {
      this._rawScanMap.set(d.deviceId, d);
      const cat = categoryFromDeviceType(d.deviceType);
      const catMeta = getCategoryMeta(cat, loc);
      const cleanName = sanitizeText(d.name);
      return {
        deviceId: d.deviceId,
        mac: displayText(d.mac, d.deviceId),
        name: cleanName || (loc === 'en' ? 'Unnamed Device' : '未命名设备'),
        hasName: Boolean(cleanName),
        rssi: typeof d.rssi === 'number' ? d.rssi : -99,
        vendor: d.vendor,
        vendorText: vendorLabel(d.vendor, loc),
        deviceType: d.deviceType,
        deviceTypeText: deviceTypeLabel(d.deviceType, loc),
        category: cat,
        categoryImage: catMeta.singleImage,
      };
    });
    this._emit({ scanDevices: uiRows });
  }

  // ==================== Scan & Connection ====================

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
      await this._client.startScan({ timeoutMs: 15000, allowDuplicates: false });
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
    const raw = this._rawScanMap.get(scanDevice.deviceId) || scanDevice.raw || scanDevice;
    const cleanName = sanitizeText(raw.name) || sanitizeText(scanDevice.name);
    if (cleanName && cleanName !== '未命名设备' && cleanName !== 'Unnamed Device') {
      if (raw.deviceId) this._knownNamesByKey.set(raw.deviceId, cleanName);
      if (raw.mac) this._knownNamesByKey.set(raw.mac, cleanName);
    }
    const targetCategory = categoryFromDeviceType(raw.deviceType || scanDevice.deviceType);
    // Switch category immediately before any async await so Workspace tab opens on the right category
    this.state = {
      ...this.state,
      activeCategory: targetCategory,
      activeSubTab: 0,
    };
    this._refreshDerivedViews();

    await this.stopScan();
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
      this.state = {
        ...this.state,
        activeCategory: targetCategory,
        activeSubTab: 0,
        currentSessionKey: session.sessionKey,
      };
      // Immediately reflect cached device name in banner while connecting (never flash MAC/deviceId)
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      await session.connect({ userId: this.userId, mode: WSConnectMode.autoReconnect });
      this._syncSessions(this._client.sessions.map((s) => this._sessionToSnapshot(s)));
      if (session.state?.phase === WSSessionPhase.ready) {
        await this.refreshPortrait(false, session.sessionKey);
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

  _applyCmRingCapabilitiesIfNeeded(session) {
    if (!session || typeof session.overrideCapabilities !== 'function') return false;
    const key = session.sessionKey;
    const deviceName =
      session.state?.deviceInfo?.name ||
      session.name ||
      (key ? this._knownNamesByKey.get(key) : null) ||
      (session.deviceId ? this._knownNamesByKey.get(session.deviceId) : null) ||
      (session.mac ? this._knownNamesByKey.get(session.mac) : null);
    const overrideCaps = resolveCmRingCapabilities(
      session.vendor || session.state?.vendor,
      session.deviceType || session.state?.deviceType,
      deviceName,
    );
    if (!overrideCaps) return false;
    session.overrideCapabilities(overrideCaps);
    if (key && key === this.state.currentSessionKey) {
      this._emit({ capabilities: overrideCaps });
      this._refreshDerivedViews();
    }
    return true;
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
      this._applyCmRingCapabilitiesIfNeeded(session);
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
      this.showToast(this.state.locale === 'en' ? 'Action completed' : '操作已执行', 'success');
      this._refreshDerivedViews();
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Health Data Sub-Tab ====================

  setHistoryDays(days) {
    const d = days === 30 ? 30 : days === 7 ? 7 : 1;
    this._emit({ historyDays: d, historyOffset: 0 });
    this._refreshDerivedViews();
  }

  stepHistoryDate(delta) {
    const nextOffset = Math.min(0, this.state.historyOffset + delta);
    if (nextOffset === this.state.historyOffset) return;
    this._emit({ historyOffset: nextOffset });
    this._refreshDerivedViews();
  }

  async syncHealthData(options = {}) {
    if (this.state.syncing) return;
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) {
      if (!options.silent) {
        this.showToast(en ? 'Connect a device first' : '请先连接设备', 'error');
      }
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

    const counts = { steps: 0, sleeps: 0, sleepPoints: 0, hr: 0, spo2: 0, bp: 0, temp: 0, hrv: 0, pressure: 0, sports: 0 };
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
          onTemperaturesReceived: (r) => { next.temperatures.push(...r); counts.temp += r.length; },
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
            next.syncSummary = counts;
            this._healthBySession.set(key, next);
          },
        },
      );
      if (!next.committed) {
        next.lastSyncAt = Date.now();
        next.syncSummary = counts;
        this._healthBySession.set(key, next);
      }
      this._emit({ syncing: false, syncSummary: counts, syncCommitted: next.committed });
      this._refreshDerivedViews();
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
      await this.syncHealthData();
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Measure & Auto Monitor ====================

  _defaultMeasureView(metric) {
    const accent = metricAccent(metric);
    return {
      measuring: false,
      measureDialState: 'idle',
      measureAccentColor: accent.color,
      measureAccentSoft: accent.soft,
      measureValueText: '--',
      measureUnitText: metricUnit(metric, this.state.locale),
      measureErrorText: '',
      measureStatusText: this.state.t.measureReady,
    };
  }

  _updateMetricView(metric, patch) {
    const prev = this._measureStateByMetric.get(metric) || this._defaultMeasureView(metric);
    const next = { ...prev, ...patch };
    this._measureStateByMetric.set(metric, next);
    if (this.state.selectedMetric === metric) {
      this._emit(next);
    }
  }

  selectMetric(metric) {
    const saved = this._measureStateByMetric.get(metric) || this._defaultMeasureView(metric);
    this._emit({
      selectedMetric: metric,
      ...saved,
      measureUnitText: metricUnit(metric, this.state.locale),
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
    if (this.state.syncing || session.state?.isSyncingHealth) {
      this.showToast(
        loc === 'en'
          ? 'Syncing data, please wait until sync finishes'
          : '正在同步数据，请等待同步完成后再进行点测',
      );
      return;
    }
    const metric = this.state.selectedMetric;
    const accent = metricAccent(metric);
    this._measureGotRealtimeByMetric.set(metric, false);
    this._updateMetricView(metric, {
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
        if (val !== '--') this._measureGotRealtimeByMetric.set(metric, true);
        this._updateMetricView(metric, {
          measuring: true,
          measureDialState: 'measuring',
          measureValueText: val,
          measureStatusText: loc === 'en' ? 'Measuring (live)...' : '测量中（实时值）',
        });
      },
      onCompleted: (rec) => {
        if (this._activeMeasureMetric === metric) this._activeMeasureMetric = null;
        this._updateMetricView(metric, {
          measuring: false,
          measureDialState: 'completed',
          measureValueText: this._formatMeasureValue(metric, rec),
          measureStatusText: t.measureDone,
          measureErrorText: '',
        });
      },
      onFailed: (err) => {
        if (this._activeMeasureMetric === metric) this._activeMeasureMetric = null;
        const code = err?.code ?? err?.errorCode;
        if (
          (code === WSErrorCode.MEASURE_CANCELLED_BY_DEVICE || code === 'MEASURE_CANCELLED_BY_DEVICE') &&
          this._measureGotRealtimeByMetric.get(metric)
        ) {
          this._updateMetricView(metric, {
            measuring: false,
            measureDialState: 'completed',
            measureStatusText: t.measureDone,
            measureErrorText: '',
          });
          return;
        }
        this._updateMetricView(metric, {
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
      this._activeMeasureMetric = metric;
    } catch (err) {
      const msg = formatError(err, loc);
      this._updateMetricView(metric, {
        measuring: false,
        measureDialState: 'failed',
        measureStatusText: t.measureStartFailed,
        measureErrorText: msg,
      });
      this.showToast(msg, 'error');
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
      if (this._activeMeasureMetric === metric) this._activeMeasureMetric = null;
      this._updateMetricView(metric, {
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

  async loadAutoMeasures(notifyIfMissing = true) {
    const session = this.getCurrentSession();
    if (!session) {
      if (notifyIfMissing) {
        this.showToast(this.state.locale === 'en' ? 'Connect a device first' : '请先连接设备', 'error');
      }
      return;
    }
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
      if (notifyIfMissing) this.showToast(formatError(err, loc), 'error');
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
      await this.loadAutoMeasures(false);
      this.showToast(this.state.locale === 'en' ? 'Auto monitor updated' : '自动监测已更新', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  // ==================== Sport Sub-Tab ====================

  selectSport(sportType) {
    this._emit({
      selectedSport: sportType,
      selectedSportName: sportLabel(sportType, this.state.locale),
    });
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

  async _probeActiveSportState(session) {
    if (!session || !session.sport?.querySportState) return;
    try {
      const st = await session.sport.querySportState();
      if (st && session.sessionKey === this.state.currentSessionKey) {
        this._applySportState(st);
        if (st.runState === WSSportRunState.running || st.runState === WSSportRunState.paused) {
          await session.sport.setRealtimeSubscribed?.(true).catch(() => null);
        }
      }
    } catch (_) {
      // Device does not support querying live sport state; ignore silently.
    }
  }

  async loadSportCapabilities(notifyIfMissing = true) {
    const session = this.getCurrentSession();
    if (!session) return;
    const loc = this.state.locale;
    try {
      const list = await session.sport.readSupportedSports();
      if (Array.isArray(list) && list.length > 0) {
        const unique = Array.from(new Set(list.filter((st) => st != null && st !== 0 && st !== WSSportType.unknown)));
        if (unique.length > 0) {
          const nextSelected = unique.includes(this.state.selectedSport) ? this.state.selectedSport : unique[0];
          this._emit({
            supportedSports: unique,
            selectedSport: nextSelected,
            selectedSportName: sportLabel(nextSelected, loc),
          });
        }
      }
      await this._probeActiveSportState(session);
    } catch (err) {
      if (notifyIfMissing) this.showToast(formatError(err, loc), 'error');
    }
  }

  async startSport(sportType = null) {
    const session = this.getCurrentSession();
    const loc = this.state.locale;
    if (!session) {
      this.showToast(loc === 'en' ? 'Connect a device first' : '请先连接设备', 'error');
      return;
    }
    if (this.state.sportRunState === WSSportRunState.running || this.state.sportRunState === WSSportRunState.paused) {
      this.showToast(loc === 'en' ? 'A workout is already in progress on the device' : '设备当前正在运动中，请先结束当前运动', 'error');
      return;
    }
    const caps = session.capabilities || session.state?.capabilities || null;
    if (caps && caps.controlDeviceSport === false) {
      this.showToast(
        loc === 'en' ? 'This device does not support remote sport start' : '当前设备不支持 App 遥控开启运动',
        'error',
      );
      return;
    }
    const targetSport = sportType ?? this.state.selectedSport;
    try {
      await session.sport.startSport(targetSport);
      await session.sport.setRealtimeSubscribed(true).catch(() => null);
      this._emit({
        selectedSport: targetSport,
        selectedSportName: sportLabel(targetSport, loc),
        sportRunState: WSSportRunState.running,
        sportRunLabel: sportRunStateLabel(WSSportRunState.running, loc),
        sportDurationSec: 0,
        sportDurationText: '00:00',
      });
    } catch (err) {
      this.showToast(formatError(err, loc), 'error');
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

  // ==================== Settings & Interact ====================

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

  async selectBuiltInWatchFace(index) {
    const session = this.getCurrentSession();
    if (!session || !session.watchFace?.setBuiltInWatchFace) return;
    try {
      await session.watchFace.setBuiltInWatchFace(index);
      this._emit({ activeWatchFaceIndex: index });
      this.showToast(this.state.locale === 'en' ? `Switched to face #${index + 1}` : `已切换至内置表盘 #${index + 1}`, 'success');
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

  async pushMessage(body, title = 'FitKeep') {
    const session = this.getCurrentSession();
    if (!session) return;
    const en = this.state.locale === 'en';
    const cleanTitle = sanitizeText(title) || 'FitKeep';
    const cleanBody = sanitizeText(body) || (en ? 'Time to drink water and stay hydrated' : '记得按时喝水，保持活力');
    try {
      await session.interact.pushMessage({
        channel: WSAppChannel.wechat,
        title: cleanTitle,
        content: cleanBody,
        timestampSec: Math.floor(Date.now() / 1000),
      });
      this.showToast(en ? 'Message sent to watch' : '消息已推送至手表', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  promptAndPushMessage() {
    const en = this.state.locale === 'en';
    const defaultBody = en ? 'Time to drink water and stay hydrated' : '记得按时喝水，保持活力';
    if (typeof wx !== 'undefined' && typeof wx.showModal === 'function') {
      wx.showModal({
        title: en ? 'Message Push' : '消息推送',
        editable: true,
        content: defaultBody,
        placeholderText: en ? 'Enter message for watch' : '输入要推送到手表的提醒内容',
        confirmText: en ? 'Send' : '发送',
        cancelText: en ? 'Cancel' : '取消',
        success: (res) => {
          if (res.confirm) {
            const text = (res.content || '').trim() || defaultBody;
            this.pushMessage(text);
          }
        },
      });
    } else {
      this.pushMessage(defaultBody);
    }
  }

  _formatRepeatDaysMask(mask, locale = 'zh') {
    const en = locale === 'en';
    const m = (Number(mask) || 0) & 0x7f;
    if (m === 0) return en ? 'Once' : '仅一次';
    if (m === 0x7f) return en ? 'Every day' : '每天';
    if (m === 0x3e) return en ? 'Weekdays' : '工作日';
    if (m === 0x41) return en ? 'Weekends' : '周末';
    const order = [
      { bit: 1, zh: '周一', en: 'Mon' },
      { bit: 2, zh: '周二', en: 'Tue' },
      { bit: 3, zh: '周三', en: 'Wed' },
      { bit: 4, zh: '周四', en: 'Thu' },
      { bit: 5, zh: '周五', en: 'Fri' },
      { bit: 6, zh: '周六', en: 'Sat' },
      { bit: 0, zh: '周日', en: 'Sun' },
    ];
    return order
      .filter((d) => (m & (1 << d.bit)) !== 0)
      .map((d) => (en ? d.en : d.zh))
      .join(en ? ', ' : '、');
  }

  _formatUserProfileText(p, locale = 'zh') {
    const en = locale === 'en';
    if (!p) return '—';
    const g = p.gender === 'female' ? (en ? 'Female' : '女') : (en ? 'Male' : '男');
    return `${g} · ${p.birthYear || 1995} · ${p.heightCm || 175}cm · ${p.weightKg || 68}kg`;
  }

  _normalizeAlarmList(res) {
    const loc = this.state.locale;
    const rawList = Array.isArray(res)
      ? res
      : (Array.isArray(res?.items) ? res.items : (Array.isArray(res?.alarms) ? res.alarms : []));
    return rawList.map((a, idx) => {
      const id = a.id ?? a.alarmId ?? idx;
      const h = Math.max(0, Math.min(23, Number(a.hour) || 0));
      const m = Math.max(0, Math.min(59, Number(a.minute) || 0));
      const mask = (a.repeatDaysMask ?? a.repeatMask ?? 0) & 0x7f;
      const repeatText = this._formatRepeatDaysMask(mask, loc);
      return {
        ...a,
        id,
        alarmId: id,
        hour: h,
        minute: m,
        timeText: `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`,
        enabled: a.enabled !== false,
        repeatDaysMask: mask,
        repeatText,
        label: a.label || '',
      };
    });
  }

  _daysToRepeatMask(repeatDays = []) {
    let mask = 0;
    for (const d of repeatDays) {
      const n = Number(d);
      if (n === 7 || n === 0) mask |= 1 << 0; // Sunday = bit0
      else if (n >= 1 && n <= 6) mask |= 1 << n; // Mon..Sat = bit1..bit6
    }
    return mask & 0x7f;
  }

  async loadSettingsOverview() {
    const session = this.getCurrentSession();
    if (!session) return;
    const loc = this.state.locale;
    const caps = session.capabilities || session.state?.capabilities || null;
    const canReadAlarm = !caps || Boolean(caps.alarm?.read || caps.alarm?.readable);
    const canReadNotifications = !caps || Boolean(caps.notifications);
    const alarmsRes = canReadAlarm
      ? await session.settings?.readAlarms?.().catch(() => [])
      : [];
    const goals = await session.settings?.readGoals?.().catch(() => null);
    const language = await session.settings?.readLanguage?.().catch(() => null);
    const channelsRaw = canReadNotifications
      ? await session.interact?.readSupportedMessageChannels?.().catch(() => [])
      : [];
    const channels = Array.from(channelsRaw || []);
    const notif = canReadNotifications
      ? await session.interact?.readNotificationConfig?.().catch(() => null)
      : null;
    const wfState = await session.watchFace?.readWatchFaceState?.().catch(() => null);
    const stepGoal = goals?.stepGoal ?? goals?.steps;
    this._emit({
      alarms: this._normalizeAlarmList(alarmsRes),
      goals,
      stepGoalText: stepGoal != null ? String(stepGoal) : '—',
      language,
      watchFaceCount: wfState?.builtInCount ?? wfState?.totalSlots ?? 0,
      activeWatchFaceIndex: wfState?.activeBuiltInIndex ?? wfState?.currentSlotIndex ?? 0,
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

  async setStepGoal(steps) {
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) {
      this.showToast(en ? 'Connect a device first' : '请先连接设备', 'error');
      return;
    }
    const targetSteps = Math.max(1000, Math.min(100000, Math.round(Number(steps) || 8000)));
    try {
      const prev = this.state.goals || {};
      const payload = {
        ...prev,
        steps: targetSteps,
      };
      await session.settings.setGoals(payload);
      this._emit({
        goals: payload,
        stepGoalText: String(targetSteps),
      });
      this.showToast(en ? `Step goal set to ${targetSteps}` : `每日步数目标已设为 ${targetSteps} 步`, 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async readAlarms() {
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) {
      this.showToast(en ? 'Connect a device first' : '请先连接设备', 'error');
      return;
    }
    try {
      const res = await session.settings.readAlarms();
      const list = this._normalizeAlarmList(res);
      this._emit({ alarms: list });
      this.showToast(
        list.length > 0
          ? (en ? `Loaded ${list.length} alarm(s)` : `已读取 ${list.length} 条闹钟`)
          : (en ? 'No alarms on device' : '设备暂无闹钟'),
        'info',
      );
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async addAlarm({ hour = 8, minute = 30, repeatDays = [1, 2, 3, 4, 5], label = 'WS Alarm' } = {}) {
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) {
      this.showToast(en ? 'Connect a device first' : '请先连接设备', 'error');
      return false;
    }
    const h = Math.max(0, Math.min(23, Number(hour) || 0));
    const m = Math.max(0, Math.min(59, Number(minute) || 0));
    const timeStr = `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
    const repeatDaysMask = this._daysToRepeatMask(Array.isArray(repeatDays) ? repeatDays : [1, 2, 3, 4, 5]);
    try {
      const used = new Set(this.state.alarms.map((a) => a.id ?? a.alarmId));
      let nextId = 0;
      while (used.has(nextId) && nextId < 16) nextId += 1;
      await session.settings.addAlarm({
        id: nextId,
        hour: h,
        minute: m,
        enabled: true,
        repeatDaysMask,
        label: String(label || 'WS Alarm').trim() || 'WS Alarm',
      });
      await this.loadSettingsOverview();
      this.showToast(en ? `Added alarm ${timeStr}` : `已新增 ${timeStr} 闹钟`, 'success');
      return true;
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
      return false;
    }
  }

  async addQuickAlarm() {
    return this.addAlarm({ hour: 8, minute: 30, repeatDays: [1, 2, 3, 4, 5], label: 'WS Alarm' });
  }

  async _pushProfileToSession(session) {
    if (!session || !session.settings) return false;
    const p = this.state.userProfile;
    if (!p) return false;
    let pushed = false;
    if (typeof session.settings.setUserProfile === 'function') {
      await session.settings.setUserProfile({
        gender: p.gender === 'female' ? 'female' : 'male',
        birthYear: p.birthYear,
        birthMonth: p.birthMonth || 1,
        birthDay: p.birthDay || 1,
        heightCm: p.heightCm,
        weightKg: p.weightKg,
      }).then(() => { pushed = true; }).catch(() => null);
    }
    if (typeof session.settings.setGoals === 'function') {
      await session.settings.setGoals({
        steps: p.stepGoal || 8000,
        caloriesKcal: p.calorieGoal || 400,
      }).then(() => { pushed = true; }).catch(() => null);
    }
    if (pushed) {
      const en = this.state.locale === 'en';
      const now = new Date();
      const hh = String(now.getHours()).padStart(2, '0');
      const mm = String(now.getMinutes()).padStart(2, '0');
      this._emit({
        profileLastSyncedText: en ? `Synced at ${hh}:${mm}` : `最近同步 ${hh}:${mm}`,
      });
    }
    return pushed;
  }

  async updateUserProfile(patch = {}, { syncToDevice = true } = {}) {
    const merged = saveStoredUserProfile({ ...this.state.userProfile, ...patch }, this._storage);
    const derived = computeProfileDerived(merged, this.state.locale);
    this._emit({
      userProfile: merged,
      profileDerived: derived,
      userProfileText: derived.summaryText,
      stepGoalText: String(merged.stepGoal),
      goals: { ...(this.state.goals || {}), steps: merged.stepGoal },
    });
    this._refreshDerivedViews();

    if (syncToDevice) {
      await this.syncProfileToAllReadyDevices({ silentNoDevice: true });
    }
    return merged;
  }

  async syncProfileToAllReadyDevices({ silentNoDevice = false } = {}) {
    const en = this.state.locale === 'en';
    const readySessions = (this._client.sessions || []).filter(
      (s) => s && (s.state?.phase === WSSessionPhase.ready),
    );
    if (readySessions.length === 0) {
      if (!silentNoDevice) {
        this.showToast(en ? 'Saved locally (no device online)' : '已保存在本地（当前无在线设备）', 'info');
      }
      return 0;
    }
    let okCount = 0;
    for (const s of readySessions) {
      const ok = await this._pushProfileToSession(s);
      if (ok) okCount += 1;
    }
    const now = new Date();
    const hh = String(now.getHours()).padStart(2, '0');
    const mm = String(now.getMinutes()).padStart(2, '0');
    const text = en
      ? `Synced to ${okCount} device(s) at ${hh}:${mm}`
      : `已同步至 ${okCount} 台设备 (${hh}:${mm})`;
    this._emit({ profileLastSyncedText: text });
    this.showToast(
      en ? `Synced profile to ${okCount} device(s)` : `资料与目标已下发至 ${okCount} 台设备`,
      'success',
    );
    return okCount;
  }

  async setUserProfile(profile = {}) {
    await this.updateUserProfile(profile, { syncToDevice: true });
    return true;
  }

  async setWearingWrist(wrist = 'left') {
    const next = wrist === 'right' ? 'right' : 'left';
    this._emit({ devicePrefs: { ...this.state.devicePrefs, wearingWrist: next } });
    const session = this.getCurrentSession();
    if (!session?.settings?.setWearingWrist) return;
    try {
      await session.settings.setWearingWrist(next);
      this.showToast(this.state.locale === 'en' ? 'Wearing wrist updated' : '佩戴手设置已同步', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async setRaiseToWake(enabled) {
    const on = Boolean(enabled);
    this._emit({ devicePrefs: { ...this.state.devicePrefs, raiseToWake: on } });
    const session = this.getCurrentSession();
    if (!session?.settings?.setRaiseToWake) return;
    try {
      await session.settings.setRaiseToWake({ enabled: on, startHour: 7, startMinute: 0, endHour: 22, endMinute: 0 });
      this.showToast(this.state.locale === 'en' ? 'Raise to wake updated' : '抬腕亮屏已更新', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async setScreenDuration(seconds) {
    const sec = Math.max(3, Math.min(30, Number(seconds) || 5));
    this._emit({ devicePrefs: { ...this.state.devicePrefs, screenDurationSec: sec } });
    const session = this.getCurrentSession();
    if (!session?.settings?.setScreenDuration) return;
    try {
      await session.settings.setScreenDuration(sec);
      this.showToast(this.state.locale === 'en' ? `Screen timeout ${sec}s` : `亮屏时长已设为 ${sec} 秒`, 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async setReminderToggle(type, enabled) {
    const on = Boolean(enabled);
    const keyMap = { sedentary: 'sedentaryEnabled', drinkWater: 'drinkWaterEnabled', dnd: 'dndEnabled' };
    const prefKey = keyMap[type];
    if (prefKey) {
      this._emit({ devicePrefs: { ...this.state.devicePrefs, [prefKey]: on } });
    }
    const session = this.getCurrentSession();
    if (!session?.settings) return;
    try {
      if (type === 'dnd' && session.settings.setDoNotDisturb) {
        await session.settings.setDoNotDisturb({ enabled: on, startHour: 22, startMinute: 0, endHour: 7, endMinute: 0 });
      } else if (session.settings.setIntervalReminder) {
        await session.settings.setIntervalReminder({
          type,
          enabled: on,
          intervalMinutes: type === 'drinkWater' ? 60 : 45,
          startHour: 9,
          startMinute: 0,
          endHour: 21,
          endMinute: 0,
        });
      }
      this.showToast(this.state.locale === 'en' ? 'Reminder updated' : '提醒设置已更新', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async toggleNotificationChannel(channel, enabled) {
    const nextList = this.state.supportedChannels.map((c) =>
      c.channel === channel ? { ...c, enabled: Boolean(enabled) } : c,
    );
    this._emit({ supportedChannels: nextList });
    const session = this.getCurrentSession();
    if (!session?.interact?.setNotificationConfig) return;
    try {
      const enabledChannels = nextList.filter((c) => c.enabled).map((c) => c.channel);
      await session.interact.setNotificationConfig({
        ...(this.state.notificationConfig || {}),
        enabledChannels,
      });
      this.showToast(this.state.locale === 'en' ? 'Notification updated' : '通知渠道已更新', 'success');
    } catch (err) {
      this.showToast(formatError(err, this.state.locale), 'error');
    }
  }

  async toggleAlarm(alarmId, nextEnabled = null) {
    const session = this.getCurrentSession();
    const en = this.state.locale === 'en';
    if (!session) return;
    const target = this.state.alarms.find((a) => (a.id ?? a.alarmId) === alarmId);
    if (!target) return;
    const enabled = nextEnabled != null ? Boolean(nextEnabled) : !target.enabled;
    try {
      await session.settings.modifyAlarm({
        id: target.id,
        hour: target.hour,
        minute: target.minute,
        enabled,
        repeatDaysMask: target.repeatDaysMask ?? 0,
        label: target.label || null,
      });
      await this.loadSettingsOverview();
      this.showToast(
        enabled
          ? (en ? `Alarm ${target.timeText} enabled` : `已开启 ${target.timeText} 闹钟`)
          : (en ? `Alarm ${target.timeText} disabled` : `已关闭 ${target.timeText} 闹钟`),
        'info',
      );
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
