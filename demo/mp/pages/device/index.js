const app = getApp();

Page({
  data: {
    vm: {},
    scanOpen: false,
  },

  onLoad() {
    this.ctrl = app.getController();
    this._scanOpenTimer = null;
    this._lastScanRef = null;
    this.unsub = this.ctrl.subscribe((snap) => {
      // Fast-path partial setData when scan modal is open and only scan list changed
      if (this.data.scanOpen && this.data.vm && this.data.vm.t === snap.t && this.data.vm.theme === snap.theme && this._lastScanRef !== snap.scanDevices) {
        this._lastScanRef = snap.scanDevices;
        this.setData({
          'vm.scanDevices': snap.scanDevices,
          'vm.scanning': snap.scanning,
        });
        return;
      }
      this._lastScanRef = snap.scanDevices;
      const chromeChanged = this._lastLocale !== snap.locale || this._lastTheme !== snap.theme;
      this._lastLocale = snap.locale;
      this._lastTheme = snap.theme;
      this.setData({ vm: snap });
      if (chromeChanged) {
        this.ctrl.syncNavigationBar('device');
      }
      if (snap.forceBindPrompt) {
        const en = snap.locale === 'en';
        wx.showModal({
          title: en ? 'Force Bind Required' : '需要强制绑定',
          content: en
            ? `Device ${snap.forceBindPrompt.deviceName} is bound to another account. Force bind anyway?`
            : `设备 ${snap.forceBindPrompt.deviceName} 已被其他账号绑定，是否强制绑定？`,
          confirmText: en ? 'Force Bind' : '强制绑定',
          cancelText: en ? 'Cancel' : '取消并断开',
          success: (res) => this.ctrl.confirmForceBind(Boolean(res.confirm)),
        });
      }
    });
  },

  onShow() {
    this.ctrl?.syncNavigationBar('device');
  },

  onUnload() {
    if (this._scanOpenTimer) clearTimeout(this._scanOpenTimer);
    if (this.unsub) this.unsub();
  },

  onToggleTheme() {
    this.ctrl.toggleTheme();
  },

  onToggleLocale() {
    this.ctrl.toggleLocale();
  },

  async onEnsureInit() {
    try {
      await this.ctrl.init();
    } catch (_) {}
  },

  async onOpenScan() {
    await this.ctrl.init().catch(() => null);
    this.setData({ scanOpen: true });
    if (this._scanOpenTimer) clearTimeout(this._scanOpenTimer);
    // Defer BLE scan start slightly so sheet open animation stays silky smooth
    this._scanOpenTimer = setTimeout(() => {
      this._scanOpenTimer = null;
      if (this.data.scanOpen) this.ctrl.startScan();
    }, 180);
  },

  onCloseScan() {
    if (this._scanOpenTimer) {
      clearTimeout(this._scanOpenTimer);
      this._scanOpenTimer = null;
    }
    this.ctrl.stopScan();
    this.setData({ scanOpen: false });
  },

  async onConnectDevice(e) {
    const idx = e.currentTarget.dataset.index;
    const device = this.data.vm.scanDevices?.[idx];
    if (!device) return;
    this.setData({ scanOpen: false });
    await this.ctrl.connectDevice(device);
  },

  onSelectSession(e) {
    const key = e.currentTarget.dataset.key;
    if (key) this.ctrl.selectSession(key);
  },

  onReadRssi(e) {
    const key = e.currentTarget.dataset.key;
    this.ctrl.readRssi(key);
  },

  onRefreshPortrait() {
    this.ctrl.refreshPortrait(true);
  },

  onBroadcastSyncTime() {
    this.ctrl.broadcastSyncTime();
  },

  onDisconnect() {
    this.ctrl.disconnectCurrent();
  },

  onHighRisk(e) {
    const action = e.currentTarget.dataset.action;
    const en = this.data.vm?.locale === 'en';
    const labels = en
      ? {
          unbind: 'Unbind Device',
          factoryReset: 'Factory Reset',
          reboot: 'Reboot Device',
          shutdown: 'Shutdown',
          clearData: 'Clear Device Data',
        }
      : {
          unbind: '解除绑定',
          factoryReset: '恢复出厂设置',
          reboot: '重启设备',
          shutdown: '关机',
          clearData: '清空设备数据',
        };
    const title = labels[action] || (en ? 'High-Risk Action' : '高危操作');
    wx.showModal({
      title: en ? `Confirm ${title}` : `确认${title}`,
      content: en
        ? 'This action will be sent directly to the connected device (confirmed = true). Continue?'
        : '该操作将直接下发至当前设备（confirmed = true），是否继续？',
      confirmColor: '#F43F5E',
      success: (res) => {
        if (res.confirm) this.ctrl.executeHighRiskAction(action);
      },
    });
  },
});
