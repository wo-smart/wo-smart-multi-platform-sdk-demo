const app = getApp();

Page({
  data: {
    vm: {},
  },

  onLoad() {
    this.ctrl = app.getController();
    this.unsub = this.ctrl.subscribe((snap) => {
      const chromeChanged = this._lastLocale !== snap.locale || this._lastTheme !== snap.theme;
      this._lastLocale = snap.locale;
      this._lastTheme = snap.theme;
      this.setData({ vm: snap });
      if (chromeChanged) {
        this.ctrl.syncNavigationBar('health');
      }
    });
  },

  onShow() {
    this.ctrl?.syncNavigationBar('health');
  },

  onUnload() {
    if (this.unsub) this.unsub();
  },

  onToggleTheme() {
    this.ctrl.toggleTheme();
  },

  onToggleLocale() {
    this.ctrl.toggleLocale();
  },

  onSyncHealth() {
    this.ctrl.syncHealthData();
  },

  onResetCursor() {
    const en = this.data.vm?.locale === 'en';
    wx.showModal({
      title: en ? 'Reset Sync Cursor' : '重置同步游标',
      content: en
        ? 'The next sync will re-fetch all historical health data from the device. Continue?'
        : '重置后下次同步将重新拉取全量历史健康数据，是否继续？',
      confirmColor: '#F43F5E',
      success: (res) => {
        if (res.confirm) this.ctrl.resetSyncCursor();
      },
    });
  },

  onSwitchRange(e) {
    const range = e.currentTarget.dataset.range;
    if (range) this.ctrl.setHealthRange(range);
  },
});
