Page({
  data: {
    theme: 'light',
    t: {},
    detail: null,
    activeHrIdx: -1,
    activeHrText: '',
  },

  onLoad(options) {
    this._sportId = options?.sportId || '';
    this._ctrl = getApp().getController();
    this._unsub = this._ctrl.subscribe((s) => {
      const detail = this._ctrl.getWorkoutDetail(this._sportId);
      this.setData({
        theme: s.theme,
        t: s.t,
        detail,
      });
    });
    this._ctrl.syncNavigationBar('sportDetail');
  },

  onShow() {
    this._ctrl?.syncNavigationBar('sportDetail');
  },

  onUnload() {
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  onBack() {
    wx.navigateBack({
      fail: () => wx.reLaunch({ url: '/pages/device/index' }),
    });
  },

  onTapHrPoint(e) {
    const rawIdx = e.detail && typeof e.detail.index === 'number' ? e.detail.index : e.currentTarget.dataset.index;
    const idx = Number(rawIdx);
    if (Number.isNaN(idx) || idx < 0) {
      this.setData({ activeHrIdx: -1, activeHrText: '' });
      return;
    }
    const pt = this.data.detail?.hrCurve?.[idx];
    if (!pt) {
      this.setData({ activeHrIdx: -1, activeHrText: '' });
      return;
    }
    this.setData({
      activeHrIdx: idx,
      activeHrText: `#${idx + 1} · ${pt.bpm} bpm`,
    });
  },
});
