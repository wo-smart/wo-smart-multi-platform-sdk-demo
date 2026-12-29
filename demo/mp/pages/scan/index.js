Page({
  data: {
    theme: 'light',
    t: {},
    scanning: false,
    scanDevices: [],
    toastMessage: '',
    toastTone: 'info',
  },

  onLoad() {
    this._ctrl = getApp().getController();
    this._ctrl.init();
    this._unsub = this._ctrl.subscribe((s) => {
      this.setData({
        theme: s.theme,
        t: s.t,
        scanning: s.scanning,
        scanDevices: s.scanDevices,
        toastMessage: s.toastMessage,
        toastTone: s.toastTone,
      });
    });
    this._ctrl.syncNavigationBar('scan');
    this._ctrl.startScan();
  },

  onShow() {
    this._ctrl?.syncNavigationBar('scan');
  },

  onUnload() {
    this._ctrl?.stopScan();
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  onBack() {
    this._ctrl.stopScan();
    wx.navigateBack({
      fail: () => wx.reLaunch({ url: '/pages/device/index' }),
    });
  },

  onToggleScan() {
    if (this.data.scanning) {
      this._ctrl.stopScan();
    } else {
      this._ctrl.startScan();
    }
  },

  async onConnect(e) {
    const idx = Number(e.currentTarget.dataset.index);
    const dev = this.data.scanDevices[idx];
    if (!dev) return;
    this._ctrl.setActiveTab('workspace');
    // Start connection (caches scanned name immediately) and switch to Workspace tab
    this._ctrl.connectDevice(dev);
    wx.navigateBack({
      fail: () => wx.reLaunch({ url: '/pages/device/index' }),
    });
  },
});
