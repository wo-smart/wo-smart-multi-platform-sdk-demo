import { WSLanguage } from '../../vendor/ws-ble-sdk/index.js';

const SECTION_TITLES = {
  zh: {
    alarms: '闹钟管理',
    display: '屏幕与显示设置',
    reminders: '健康与生活提醒',
    notifications: '消息通知与交互',
    lifecycle: '设备管理',
  },
  en: {
    alarms: 'Alarms',
    display: 'Display & Screen',
    reminders: 'Health & Life Reminders',
    notifications: 'Notifications',
    lifecycle: 'Device Management',
  },
};

Page({
  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    section: 'alarms',
    toastMessage: '',
    toastTone: 'info',
    currentSession: null,
    alarms: [],
    supportedChannels: [],
    devicePrefs: {
      wearingWrist: 'left',
      raiseToWake: true,
      screenDurationSec: 5,
      sedentaryEnabled: true,
      drinkWaterEnabled: false,
      dndEnabled: false,
    },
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
  },

  onLoad(options) {
    const section = options?.section || 'alarms';
    this._ctrl = getApp().getController();
    this.setData({ section });
    this._unsub = this._ctrl.subscribe((s) => {
      const en = s.locale === 'en';
      const dayLabels = en ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'] : ['一', '二', '三', '四', '五', '六', '日'];
      const alarmDayOptions = this.data.alarmDayOptions.map((d, i) => ({ ...d, label: dayLabels[i] }));
      const title = (SECTION_TITLES[s.locale] || SECTION_TITLES.zh)[this.data.section] || '';
      this.setData({
        theme: s.theme,
        locale: s.locale,
        t: s.t,
        toastMessage: s.toastMessage,
        toastTone: s.toastTone,
        currentSession: s.currentSession,
        alarms: s.alarms,
        supportedChannels: s.supportedChannels,
        devicePrefs: s.devicePrefs || this.data.devicePrefs,
        alarmDayOptions,
      });
      this._ctrl.syncNavigationBar('settingsDetail', title);
    });
    if (section === 'alarms' || section === 'notifications') {
      this._ctrl.loadSettingsOverview();
    }
  },

  onUnload() {
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  // Alarms CRUD
  onReadAlarms() {
    this._ctrl.readAlarms();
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
    await this._ctrl.addAlarm({
      hour: Number(hh),
      minute: Number(mm),
      repeatDays,
      label: this.data.alarmLabelInput,
    });
  },

  onToggleAlarm(e) {
    const id = Number(e.currentTarget.dataset.id);
    if (!Number.isNaN(id)) this._ctrl.toggleAlarm(id, Boolean(e.detail.value));
  },

  onDeleteAlarm(e) {
    const id = Number(e.currentTarget.dataset.id);
    if (!Number.isNaN(id)) this._ctrl.deleteAlarm(id);
  },

  // Display
  onSetLangZh() {
    this._ctrl.setLanguage(WSLanguage.zhHans);
  },

  onSetLangEn() {
    this._ctrl.setLanguage(WSLanguage.en);
  },

  onToggleRaiseToWake(e) {
    this._ctrl.setRaiseToWake(Boolean(e.detail.value));
  },

  onPickWrist(e) {
    const wrist = e.currentTarget.dataset.wrist;
    if (wrist) this._ctrl.setWearingWrist(wrist);
  },

  onPickScreenSec(e) {
    const sec = Number(e.currentTarget.dataset.sec);
    if (!Number.isNaN(sec)) this._ctrl.setScreenDuration(sec);
  },

  // Reminders
  onToggleReminder(e) {
    const type = e.currentTarget.dataset.type;
    if (type) this._ctrl.setReminderToggle(type, Boolean(e.detail.value));
  },

  // Notifications
  onRefreshSettings() {
    this._ctrl.loadSettingsOverview();
  },

  onToggleChannel(e) {
    const channel = e.currentTarget.dataset.channel;
    if (channel) this._ctrl.toggleNotificationChannel(channel, Boolean(e.detail.value));
  },

  onPushTestMessage() {
    this._ctrl.promptAndPushMessage();
  },

  // Lifecycle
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
});
