import { WSLanguage } from '../../vendor/ws-ble-sdk/index.js';
import { languageLabel } from '../../services/display_labels.js';

const app = getApp();

Page({
  data: {
    vm: {},
    languageText: '—',
  },

  onLoad() {
    this.ctrl = app.getController();
    this.unsub = this.ctrl.subscribe((snap) => {
      const chromeChanged = this._lastLocale !== snap.locale || this._lastTheme !== snap.theme;
      this._lastLocale = snap.locale;
      this._lastTheme = snap.theme;
      this.setData({
        vm: snap,
        languageText: snap.language ? languageLabel(snap.language, snap.locale) : '—',
      });
      if (chromeChanged) {
        this.ctrl.syncNavigationBar('settings');
      }
    });
  },

  onShow() {
    this.ctrl?.syncNavigationBar('settings');
  },

  onUnload() {
    if (this.unsub) this.unsub();
  },

  onToggleTheme() { this.ctrl.toggleTheme(); },
  onToggleLocale() { this.ctrl.toggleLocale(); },
  onSyncTime() { this.ctrl.syncTime(); },
  onToggleFind() { this.ctrl.toggleFindDevice(); },
  onToggleCamera() { this.ctrl.toggleCameraMode(); },
  onPushMessage() { this.ctrl.pushTestMessage(); },
  onLoadOverview() { this.ctrl.loadSettingsOverview(); },
  onSetZh() { this.ctrl.setLanguage(WSLanguage.zhHans); },
  onSetEn() { this.ctrl.setLanguage(WSLanguage.en); },
  onAddAlarm() { this.ctrl.addQuickAlarm(); },

  onDeleteAlarm(e) {
    const id = Number(e.currentTarget.dataset.id);
    if (!Number.isNaN(id)) this.ctrl.deleteAlarm(id);
  },
});
