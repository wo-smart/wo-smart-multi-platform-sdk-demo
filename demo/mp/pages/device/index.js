Page({
  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    bluetoothOn: false,
    bluetoothPillText: '',
    adapterState: 'unknown',
    toastMessage: '',
    toastTone: 'info',
    categoryCards: {},
  },

  onLoad() {
    this._ctrl = getApp().getController();
    this._ctrl.init();
    this._unsub = this._ctrl.subscribe((s) => {
      this.setData({
        theme: s.theme,
        locale: s.locale,
        t: s.t,
        bluetoothOn: s.bluetoothOn,
        bluetoothPillText: s.bluetoothPillText,
        adapterState: s.adapterState,
        toastMessage: s.toastMessage,
        toastTone: s.toastTone,
        categoryCards: s.categoryCards,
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
    });
  },

  onShow() {
    if (this._ctrl) {
      this._ctrl.setActiveTab('device');
      this._ctrl.syncNavigationBar('device');
    }
  },

  onUnload() {
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  onToggleTheme() {
    this._ctrl.toggleTheme();
    this._ctrl.syncNavigationBar('device');
  },

  onToggleLocale() {
    this._ctrl.toggleLocale();
    this._ctrl.syncNavigationBar('device');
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

  onOpenCategory(e) {
    const category = e.currentTarget.dataset.category;
    if (!category) return;
    this._ctrl.selectCategory(category);
    this._ctrl.setActiveTab('workspace');
    wx.switchTab({ url: '/pages/workspace/index' });
  },
});
