import { WSLanguage } from '../../vendor/ws-ble-sdk/index.js';


Component({
  options: {
    styleIsolation: 'apply-shared',
  },

  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    bluetoothOn: false,
    bluetoothPillText: '',
    adapterState: 'unknown',
    toastMessage: '',
    toastTone: 'info',

    activeCategory: 'watch',
    activeSubTab: 0,
    workspaceCategoryMeta: {},
    workspaceSessions: [],
    currentSessionKey: null,
    currentSession: null,

    // Health Data
    historyDays: 1,
    windowLabel: '今天',
    canStepForward: false,
    syncing: false,
    stepChart: { hasData: false, totalSteps: 0, totalDistanceKm: '0.00', totalCalories: 0, buckets: [], xAxisLabels: [] },
    sleepChart: null,
    sleepDailyBars: { hasData: false, bars: [], xAxisLabels: [], avgLabel: '--' },
    hrChart: null,
    hrDayRanges: { hasData: false, ranges: [], xAxisLabels: [], latestBpm: null },
    spo2Chart: { hasData: false, latestText: '--', points: [], xAxisLabels: [] },
    bpChart: { hasData: false, latestText: '--', points: [], xAxisLabels: [] },
    tempChart: { hasData: false, latestText: '--', baselinePct: 39, points: [], xAxisLabels: [] },
    stressChart: { hasData: false, latestText: '--', points: [], xAxisLabels: [] },
    hrvChart: { hasData: false, latestText: '--', points: [], xAxisLabels: [] },
    showBp: true,
    showTemp: true,
    showStress: true,
    showHrv: false,

    // Fixed-height tooltip states per chart (never jumps layout)
    tooltips: {
      steps: '',
      sleep: '',
      hr: '',
      spo2: '',
      bp: '',
      temp: '',
      stress: '',
      hrv: '',
    },
    activeIdx: {
      steps: -1,
      sleep: -1,
      hr: -1,
      spo2: -1,
      bp: -1,
      temp: -1,
      stress: -1,
      hrv: -1,
    },

    // Spot Measure & Auto
    selectedMetric: 'heartRate',
    spotMetrics: [],
    measuring: false,
    measureDialState: 'idle',
    measureAccentColor: '#F43F5E',
    measureAccentSoft: 'rgba(244, 63, 94, 0.14)',
    measureStatusText: '',
    measureValueText: '--',
    measureUnitText: 'bpm',
    measureErrorText: '',
    autoMeasures: [],
    hrAlertText: '',

    // Sport Console & Fixed-Height Picker Bottom Sheet
    sportRunState: 'idle',
    sportRunLabel: '待机',
    sportDurationText: '00:00',
    sportHr: '--',
    sportSteps: '0',
    sportDistanceKm: '0.00',
    selectedSport: 7,
    selectedSportName: '',
    sportHistory: [],
    sportPickerOpen: false,
    sportCategories: [],
    activeSportCat: 'all',
    pickerItems: [],
    pickedSportType: 7,
    pickedSportLabel: '',

    // Settings
    watchFaceCount: 0,
    activeWatchFaceIndex: 0,
    watchFaceIndices: [],
    findingDevice: false,
    cameraModeOpen: false,
    lastInteractNotice: '',
    alarms: [],
    userProfileText: '男 · 1995 · 175cm · 68kg',
    profileSheetOpen: false,
    profileGender: 'male',
    profileBirthYear: '1995',
    profileHeightCm: '175',
    profileWeightKg: '68',
    alarmSheetOpen: false,
    alarmTimeValue: '08:30',
    alarmLabelInput: '起床',
    alarmDayOptions: [
      { day: 1, label: '一', selected: true },
      { day: 2, label: '二', selected: true },
      { day: 3, label: '三', selected: true },
      { day: 4, label: '四', selected: true },
      { day: 5, label: '五', selected: true },
      { day: 6, label: '六', selected: false },
      { day: 7, label: '日', selected: false },
    ],
    supportedChannels: [],
    stepGoalText: '—',
    language: null,
    canAlarm: {},
    canLanguage: {},
    canFindDevice: false,
    canCamera: false,
    canNotifications: false,
    alarmSupported: false,
    showWatchAlarm: true,
    showFindDevice: true,
    showCamera: true,
  },

  lifetimes: {
    attached() {
      this._ctrl = getApp().getController();
      this._ctrl.init();
      this._unsub = this._ctrl.subscribe((s) => {
        this._applyState(s);
      });
    },
    detached() {
      this._ctrl?.setOverlayOpen(false);
      if (this._unsub) {
        this._unsub();
        this._unsub = null;
      }
    },
  },

  methods: {
  _applyState(s) {
      const wfCount = Math.min(8, Number(s.watchFaceCount) || 0);
      const wfIndices = Array.from({ length: wfCount }, (_, i) => i);
      const pickerItems = this._ctrl.getSportPickerItems(this.data.activeSportCat || 'all');
      const pickedType = this.data.sportPickerOpen ? this.data.pickedSportType : s.selectedSport;
      const pickedEntry = pickerItems.find((p) => p.type === pickedType)
        || this._ctrl.getSportPickerItems('all').find((p) => p.type === pickedType);

      this.setData({
        theme: s.theme,
        locale: s.locale,
        t: s.t,
        bluetoothOn: s.bluetoothOn,
        bluetoothPillText: s.bluetoothPillText,
        adapterState: s.adapterState,
        toastMessage: s.toastMessage,
        toastTone: s.toastTone,
        activeCategory: s.activeCategory,
        activeSubTab: s.activeSubTab,
        workspaceCategoryMeta: s.workspaceCategoryMeta,
        workspaceSessions: s.workspaceSessions,
        currentSessionKey: s.currentSessionKey,
        currentSession: s.currentSession,
        historyDays: s.historyDays,
        windowLabel: s.windowLabel,
        canStepForward: s.canStepForward,
        syncing: s.syncing,
        stepChart: s.stepChart,
        sleepChart: s.sleepChart,
        sleepDailyBars: s.sleepDailyBars,
        hrChart: s.hrChart,
        hrDayRanges: s.hrDayRanges,
        spo2Chart: s.spo2Chart,
        bpChart: s.bpChart,
        tempChart: s.tempChart,
        stressChart: s.stressChart,
        hrvChart: s.hrvChart,
        showBp: s.showBp,
        showTemp: s.showTemp,
        showStress: s.showStress,
        showHrv: s.showHrv,
        selectedMetric: s.selectedMetric,
        spotMetrics: s.spotMetrics,
        measuring: s.measuring,
        measureDialState: s.measureDialState,
        measureAccentColor: s.measureAccentColor,
        measureAccentSoft: s.measureAccentSoft,
        measureStatusText: s.measureStatusText,
        measureValueText: s.measureValueText,
        measureUnitText: s.measureUnitText,
        measureErrorText: s.measureErrorText,
        autoMeasures: s.autoMeasures,
        hrAlertText: s.hrAlertText,
        sportRunState: s.sportRunState,
        sportRunLabel: s.sportRunLabel,
        sportDurationText: s.sportDurationText,
        sportHr: s.sportHr,
        sportSteps: s.sportSteps,
        sportDistanceKm: s.sportDistanceKm,
        selectedSport: s.selectedSport,
        selectedSportName: s.selectedSportName,
        sportHistory: s.sportHistory,
        sportCategories: s.sportCategories,
        pickerItems: pickerItems.slice(0, 120),
        pickedSportType: pickedType,
        pickedSportLabel: pickedEntry ? pickedEntry.label : s.selectedSportName,
        watchFaceCount: wfCount,
        activeWatchFaceIndex: s.activeWatchFaceIndex,
        watchFaceIndices: wfIndices,
        findingDevice: s.findingDevice,
        cameraModeOpen: s.cameraModeOpen,
        lastInteractNotice: s.lastInteractNotice,
        alarms: s.alarms,
        userProfileText: s.userProfileText,
        supportedChannels: s.supportedChannels,
        stepGoalText: s.stepGoalText,
        language: s.language,
        canAlarm: s.canAlarm,
        canLanguage: s.canLanguage,
        canFindDevice: s.canFindDevice,
        canCamera: s.canCamera,
        canNotifications: s.canNotifications,
        alarmSupported: s.alarmSupported,
        showWatchAlarm: s.showWatchAlarm,
        showFindDevice: s.showFindDevice,
        showCamera: s.showCamera,
      });

      if (s.forceBindPrompt && !this._forceBindShowing) {
        this._forceBindShowing = true;
        const en = s.locale === 'en';
        wx.showModal({
          title: en ? 'Force Bind Required' : '需要强制绑定',
          content: en
            ? `${s.forceBindPrompt.deviceName} is bound to another account. Confirming will clear the previous binding and bind to the current user.`
            : `${s.forceBindPrompt.deviceName} 已被其他账号绑定。确认后将清除原绑定并绑定当前用户。`,
          confirmText: en ? 'Force Bind' : '确认强绑',
          cancelText: en ? 'Cancel' : '取消并断开',
          success: (res) => {
            this._forceBindShowing = false;
            this._ctrl.confirmForceBind(Boolean(res.confirm));
          },
          fail: () => {
            this._forceBindShowing = false;
          },
        });
      }
  },

  // ==================== Top Bar & Banner ====================

  onToggleTheme() {
    this._ctrl.toggleTheme();
  },

  onToggleLocale() {
    this._ctrl.toggleLocale();
  },

  onTapBluetooth() {
    if (this.data.adapterState === 'unauthorized') {
      wx.openSetting?.({});
      return;
    }
    this._ctrl.showToast(this.data.bluetoothPillText, this.data.bluetoothOn ? 'success' : 'error');
  },

  onOpenScan() {
    wx.navigateTo({ url: '/pages/scan/index' });
  },

  onSelectSession(e) {
    const key = e.currentTarget.dataset.key;
    if (key) {
      this._clearTooltips();
      this._ctrl.selectSession(key);
    }
  },

  onSelectSubTab(e) {
    const idx = Number(e.currentTarget.dataset.index);
    if (!Number.isNaN(idx)) {
      this._ctrl.setCategorySubTab(idx);
    }
  },

  // ==================== Health Data Sub-Tab ====================

  _clearTooltips() {
    this.setData({
      tooltips: { steps: '', sleep: '', hr: '', spo2: '', bp: '', temp: '', stress: '', hrv: '' },
      activeIdx: { steps: -1, sleep: -1, hr: -1, spo2: -1, bp: -1, temp: -1, stress: -1, hrv: -1 },
    });
  },

  onSyncHealth() {
    if (this.data.syncing) return;
    this._ctrl.syncHealthData();
  },

  onRequestResetCursor() {
    if (this.data.syncing) return;
    const t = this.data.t || {};
    wx.showModal({
      title: t.resetCursorTitle || '全量同步',
      content: t.resetCursorConfirm || '将清除本地同步进度并立即重新拉取全部历史数据，是否继续？',
      success: (res) => {
        if (res.confirm) {
          this._clearTooltips();
          this._ctrl.resetSyncCursor();
        }
      },
    });
  },

  onSelectDays(e) {
    const days = Number(e.currentTarget.dataset.days);
    this._clearTooltips();
    this._ctrl.setHistoryDays(days);
  },

  onStepDate(e) {
    const delta = Number(e.currentTarget.dataset.delta);
    this._clearTooltips();
    this._ctrl.stepHistoryDate(delta);
  },

  onTapChartItem(e) {
    const chart = e.currentTarget.dataset.chart;
    const rawIdx = e.detail && typeof e.detail.index === 'number' ? e.detail.index : e.currentTarget.dataset.index;
    const idx = Number(rawIdx);
    if (!chart || Number.isNaN(idx)) return;
    if (idx < 0) {
      this.setData({
        [`tooltips.${chart}`]: '',
        [`activeIdx.${chart}`]: -1,
      });
      return;
    }
    let text = '';
    if (chart === 'steps') {
      const b = this.data.stepChart?.buckets?.[idx];
      if (b) text = `${b.tooltipTitle} · ${b.steps}`;
    } else if (chart === 'sleep') {
      if (this.data.historyDays <= 1) {
        const blk = this.data.sleepChart?.blocks?.[idx];
        const stageName = blk ? (this.data.t[blk.stage] || blk.stage) : '';
        if (blk) text = `${stageName} · ${blk.durationMin}m (${blk.timeLabel})`;
      } else {
        const b = this.data.sleepDailyBars?.bars?.[idx];
        if (b) text = `${b.label} · ${b.totalLabel}`;
      }
    } else if (chart === 'hr') {
      if (this.data.historyDays <= 1) {
        const pt = this.data.hrChart?.points?.[idx];
        if (pt) text = `${pt.time} · ${pt.bpm} bpm`;
      } else {
        const r = this.data.hrDayRanges?.ranges?.[idx];
        if (r && r.hasValue) text = `${r.label} · ${r.minBpm}–${r.maxBpm} bpm`;
      }
    } else if (chart === 'spo2') {
      const pt = this.data.spo2Chart?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.value}%`;
    } else if (chart === 'bp') {
      const pt = this.data.bpChart?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.systolic}/${pt.diastolic} mmHg`;
    } else if (chart === 'temp') {
      const pt = this.data.tempChart?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.label}`;
    } else if (chart === 'stress') {
      const pt = this.data.stressChart?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.score}`;
    } else if (chart === 'hrv') {
      const pt = this.data.hrvChart?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.rmssdMs} ms`;
    }
    this.setData({
      [`tooltips.${chart}`]: text,
      [`activeIdx.${chart}`]: idx,
    });
  },

  onOpenHealthDetail(e) {
    const metric = e.currentTarget.dataset.metric;
    if (!metric) return;
    wx.navigateTo({ url: `/pages/health-detail/index?metric=${encodeURIComponent(metric)}` });
  },

  onOpenSettingsDetail(e) {
    const section = e.currentTarget.dataset.section;
    if (!section) return;
    wx.navigateTo({ url: `/pages/settings-detail/index?section=${encodeURIComponent(section)}` });
  },

  onOpenMeProfile() {
    wx.navigateTo({ url: '/pages/me-detail/index?section=profile' });
  },

  // ==================== Measure & Auto ====================

  onSelectMetric(e) {
    const metric = e.currentTarget.dataset.metric;
    if (metric) this._ctrl.selectMetric(metric);
  },

  onToggleMeasure() {
    if (this.data.measuring) {
      this._ctrl.stopSpotMeasure();
    } else {
      if (this.data.syncing) return;
      this._ctrl.startSpotMeasure();
    }
  },

  onRefreshAutoMeasures() {
    this._ctrl.loadAutoMeasures(true);
  },

  onToggleAutoSwitch(e) {
    const metric = e.currentTarget.dataset.metric;
    const enabled = Boolean(e.detail.value);
    this._ctrl.toggleAutoMeasure(metric, enabled, 30);
  },

  // ==================== Sport Console & Picker ====================

  onOpenSportPicker() {
    if (this.data.sportRunState === 'running' || this.data.sportRunState === 'paused') {
      return;
    }
    this._ctrl.loadSportCapabilities(false);
    this._ctrl.setOverlayOpen(true);
    const items = this._ctrl.getSportPickerItems('all');
    const picked = items.find((i) => i.type === this.data.selectedSport) || items[0];
    this.setData({
      sportPickerOpen: true,
      activeSportCat: 'all',
      pickerItems: items.slice(0, 120),
      pickedSportType: picked ? picked.type : this.data.selectedSport,
      pickedSportLabel: picked ? picked.label : this.data.selectedSportName,
    });
  },

  onCloseSportPicker() {
    this._ctrl.setOverlayOpen(false);
    this.setData({ sportPickerOpen: false });
  },

  onSelectSportCategory(e) {
    const cat = e.currentTarget.dataset.cat;
    if (!cat) return;
    const items = this._ctrl.getSportPickerItems(cat);
    this.setData({
      activeSportCat: cat,
      pickerItems: items.slice(0, 120),
    });
  },

  onPickSportItem(e) {
    const type = Number(e.currentTarget.dataset.type);
    const label = e.currentTarget.dataset.label || '';
    this.setData({
      pickedSportType: type,
      pickedSportLabel: label,
    });
  },

  onConfirmStartSport() {
    const target = this.data.pickedSportType;
    this._ctrl.setOverlayOpen(false);
    this.setData({ sportPickerOpen: false });
    this._ctrl.startSport(target);
  },

  onPauseSport() {
    this._ctrl.pauseSport();
  },

  onResumeSport() {
    this._ctrl.resumeSport();
  },

  onStopSport() {
    this._ctrl.stopSport();
  },

  onOpenSportDetail(e) {
    const sportId = e.currentTarget.dataset.id;
    if (!sportId) return;
    wx.navigateTo({ url: `/pages/sport-detail/index?sportId=${encodeURIComponent(sportId)}` });
  },

  // ==================== Settings & Lifecycle ====================

  onSelectWatchFace(e) {
    const idx = Number(e.currentTarget.dataset.index);
    if (!Number.isNaN(idx)) {
      this._ctrl.selectBuiltInWatchFace(idx);
    }
  },

  onSyncTime() {
    this._ctrl.syncTime();
  },

  onToggleFindDevice() {
    this._ctrl.toggleFindDevice();
  },

  onToggleCamera() {
    this._ctrl.toggleCameraMode();
  },

  onPushTestMessage() {
    this._ctrl.promptAndPushMessage();
  },

  onReadSettings() {
    this._ctrl.loadSettingsOverview();
  },

  onReadAlarms() {
    this._ctrl.readAlarms();
  },

  onOpenAlarmSheet() {
    const en = this.data.locale === 'en';
    const dayLabels = en ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'] : ['一', '二', '三', '四', '五', '六', '日'];
    const opts = this.data.alarmDayOptions.map((d, i) => ({ ...d, label: dayLabels[i] }));
    this._ctrl.setOverlayOpen(true);
    this.setData({
      alarmSheetOpen: true,
      alarmDayOptions: opts,
      alarmLabelInput: this.data.alarmLabelInput || (en ? 'Wake up' : '起床'),
    });
  },

  onCloseAlarmSheet() {
    this._ctrl.setOverlayOpen(false);
    this.setData({ alarmSheetOpen: false });
  },

  onAlarmTimeChange(e) {
    this.setData({ alarmTimeValue: e.detail.value || '08:30' });
  },

  onToggleAlarmDay(e) {
    const day = Number(e.currentTarget.dataset.day);
    const next = this.data.alarmDayOptions.map((d) => (d.day === day ? { ...d, selected: !d.selected } : d));
    this.setData({ alarmDayOptions: next });
  },

  onAlarmLabelInput(e) {
    this.setData({ alarmLabelInput: e.detail.value || '' });
  },

  async onConfirmAddAlarm() {
    const [hh, mm] = String(this.data.alarmTimeValue || '08:30').split(':');
    const repeatDays = this.data.alarmDayOptions.filter((d) => d.selected).map((d) => d.day);
    this._ctrl.setOverlayOpen(false);
    this.setData({ alarmSheetOpen: false });
    await this._ctrl.addAlarm({
      hour: Number(hh),
      minute: Number(mm),
      repeatDays,
      label: this.data.alarmLabelInput,
    });
  },

  onSetStepGoalPreset(e) {
    const steps = Number(e.currentTarget.dataset.steps);
    if (!Number.isNaN(steps)) {
      this._ctrl.setStepGoal(steps);
    }
  },

  onOpenGoalModal() {
    const en = this.data.locale === 'en';
    wx.showModal({
      title: en ? 'Daily Step Goal' : '设置每日步数目标',
      editable: true,
      placeholderText: en ? 'e.g. 10000' : '输入目标步数（如 10000）',
      content: this.data.stepGoalText && this.data.stepGoalText !== '—' ? this.data.stepGoalText : '8000',
      success: (res) => {
        if (res.confirm && res.content) {
          const val = parseInt(String(res.content).replace(/[^0-9]/g, ''), 10);
          if (!Number.isNaN(val) && val > 0) {
            this._ctrl.setStepGoal(val);
          }
        }
      },
    });
  },

  onToggleAlarm(e) {
    const id = Number(e.currentTarget.dataset.id);
    const enabled = Boolean(e.detail.value);
    if (!Number.isNaN(id)) this._ctrl.toggleAlarm(id, enabled);
  },

  onDeleteAlarm(e) {
    const id = Number(e.currentTarget.dataset.id);
    if (!Number.isNaN(id)) this._ctrl.deleteAlarm(id);
  },

  onOpenProfileSheet() {
    const p = this._ctrl.state.userProfile || { gender: 'male', birthYear: 1995, heightCm: 175, weightKg: 68 };
    this._ctrl.setOverlayOpen(true);
    this.setData({
      profileSheetOpen: true,
      profileGender: p.gender === 'female' ? 'female' : 'male',
      profileBirthYear: String(p.birthYear || 1995),
      profileHeightCm: String(p.heightCm || 175),
      profileWeightKg: String(p.weightKg || 68),
    });
  },

  onCloseProfileSheet() {
    this._ctrl.setOverlayOpen(false);
    this.setData({ profileSheetOpen: false });
  },

  onPickProfileGender(e) {
    const gender = e.currentTarget.dataset.gender;
    if (gender === 'male' || gender === 'female') {
      this.setData({ profileGender: gender });
    }
  },

  onProfileInput(e) {
    const field = e.currentTarget.dataset.field;
    if (field) this.setData({ [field]: e.detail.value || '' });
  },

  async onConfirmSaveProfile() {
    this._ctrl.setOverlayOpen(false);
    this.setData({ profileSheetOpen: false });
    await this._ctrl.setUserProfile({
      gender: this.data.profileGender,
      birthYear: Number(this.data.profileBirthYear) || 1995,
      heightCm: Number(this.data.profileHeightCm) || 175,
      weightKg: Number(this.data.profileWeightKg) || 68,
    });
  },

  onSetLangZh() {
    this._ctrl.setLanguage(WSLanguage.zhHans);
  },

  onSetLangEn() {
    this._ctrl.setLanguage(WSLanguage.en);
  },

  onDisconnect() {
    this._ctrl.disconnectCurrent();
  },

  onHighRiskAction(e) {
    const action = e.currentTarget.dataset.action;
    const en = this.data.locale === 'en';
    const labels = {
      reboot: en ? 'Reboot Device' : '重启设备',
      unbind: en ? 'Unbind Device' : '解除绑定',
      factoryReset: en ? 'Factory Reset' : '恢复出厂设置',
      shutdown: en ? 'Shutdown Device' : '关机',
      clearData: en ? 'Clear Device Data' : '清空设备数据',
    };
    const title = labels[action] || action;
    wx.showModal({
      title,
      content: en ? `Confirm to execute "${title}"?` : `确认执行「${title}」？此操作不可撤销。`,
      confirmColor: '#F43F5E',
      success: (res) => {
        if (res.confirm) {
          this._ctrl.executeHighRiskAction(action);
        }
      },
    });
  },
  },
});
