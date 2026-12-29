Page({
  data: {
    activeTab: 'device',
    navTitle: 'FitKeep',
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
    this._isVisible = true;
    this._ctrl = getApp().getController();
    this._ctrl.init();
    this._unsub = this._ctrl.subscribe((s) => {
      if (!this._isVisible) {
        if (s.theme !== this.data.theme) {
          this.setData({ theme: s.theme });
        }
        this._pendingState = s;
        return;
      }
      this._applyState(s);
    });
  },

  _applyState(s) {
    const t = s.t || {};
    const tab = s.activeTab || 'device';
    const navTitle = tab === 'workspace'
      ? ((s.workspaceCategoryMeta && s.workspaceCategoryMeta.title) || t.navWorkspace || 'FitKeep')
      : tab === 'me'
        ? (t.navMe || t.tabMe || 'FitKeep')
        : (t.navDevice || 'FitKeep');
    this.setData({
      activeTab: tab,
      navTitle,
      theme: s.theme,
      locale: s.locale,
      t,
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
  },

  onShow() {
    this._isVisible = true;
    if (this._pendingState) {
      const s = this._pendingState;
      this._pendingState = null;
      this._applyState(s);
    }
  },

  onHide() {
    this._isVisible = false;
  },

  onUnload() {
    this._isVisible = false;
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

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

  onOpenCategory(e) {
    const category = e.currentTarget.dataset.category;
    if (!category) return;
    this._ctrl.selectCategory(category);
    this._ctrl.setActiveTab('workspace');
    wx.pageScrollTo?.({ scrollTop: 0, duration: 0 });
  },
});
