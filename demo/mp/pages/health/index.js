const app = getApp();

Page({
  data: {
    vm: {},
  },

  onLoad() {
    this.ctrl = app.getController();
    this.unsub = this.ctrl.subscribe((snap) => {
      this.setData({ vm: snap });
    });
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
    wx.showModal({
      title: '重置同步游标',
      content: '重置后下次同步将重新拉取全量历史健康数据，是否继续？',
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
