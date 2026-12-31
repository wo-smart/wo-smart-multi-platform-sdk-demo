function matchesDeviceType(filterKey, deviceType) {
  if (filterKey === 'all') return true;
  if (filterKey === 'watch') return deviceType === 'watch' || deviceType === 'band';
  return deviceType === filterKey;
}

function filterScanList(devices, { typeFilter, nameQuery, hideUnnamed }) {
  const q = String(nameQuery || '').trim().toLowerCase();
  return (devices || []).filter((dev) => {
    if (hideUnnamed && !dev.hasName) return false;
    if (!matchesDeviceType(typeFilter, dev.deviceType)) return false;
    if (q) {
      const nameHit = dev.hasName && String(dev.name || '').toLowerCase().includes(q);
      const macHit = String(dev.mac || '').toLowerCase().includes(q);
      const idHit = String(dev.deviceId || '').toLowerCase().includes(q);
      if (!nameHit && !macHit && !idHit) return false;
    }
    return true;
  });
}

function buildTypeFilterChips(devices, { nameQuery, hideUnnamed, locale, currentTypeFilter }) {
  const en = locale === 'en';
  const hasGlasses = (devices || []).some((d) => d.deviceType === 'glasses');
  const defs = [
    { key: 'all', icon: '', label: en ? 'All' : '全部' },
    { key: 'watch', icon: '⌚', label: en ? 'Watch' : '手表' },
    { key: 'ring', icon: '💍', label: en ? 'Ring' : '戒指' },
    { key: 'screenlessBand', icon: '〰️', label: en ? 'Band' : '无屏手环' },
  ];
  if (hasGlasses || currentTypeFilter === 'glasses') {
    defs.push({ key: 'glasses', icon: '👓', label: en ? 'Glasses' : '眼镜' });
  }
  return defs.map((item) => ({
    ...item,
    count: filterScanList(devices, { typeFilter: item.key, nameQuery, hideUnnamed }).length,
  }));
}

Page({
  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    scanning: false,
    scanDevices: [],
    filteredDevices: [],
    typeFilterChips: [],
    typeFilter: 'all',
    nameQuery: '',
    hideUnnamed: true,
    toastMessage: '',
    toastTone: 'info',
  },

  onLoad() {
    this._ctrl = getApp().getController();
    this._ctrl.init();
    this._unsub = this._ctrl.subscribe((s) => {
      const filterState = {
        typeFilter: this.data.typeFilter,
        nameQuery: this.data.nameQuery,
        hideUnnamed: this.data.hideUnnamed,
      };
      this.setData({
        theme: s.theme,
        locale: s.locale,
        t: s.t,
        scanning: s.scanning,
        scanDevices: s.scanDevices,
        filteredDevices: filterScanList(s.scanDevices, filterState),
        typeFilterChips: buildTypeFilterChips(s.scanDevices, {
          ...filterState,
          locale: s.locale,
          currentTypeFilter: filterState.typeFilter,
        }),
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

  _applyFilter(patch) {
    const next = {
      typeFilter: this.data.typeFilter,
      nameQuery: this.data.nameQuery,
      hideUnnamed: this.data.hideUnnamed,
      ...patch,
    };
    this.setData({
      ...next,
      filteredDevices: filterScanList(this.data.scanDevices, next),
      typeFilterChips: buildTypeFilterChips(this.data.scanDevices, {
        ...next,
        locale: this.data.locale,
        currentTypeFilter: next.typeFilter,
      }),
    });
  },

  onSearchInput(e) {
    this._applyFilter({ nameQuery: e.detail.value || '' });
  },

  onClearSearch() {
    this._applyFilter({ nameQuery: '' });
  },

  onSelectTypeFilter(e) {
    const key = e.currentTarget.dataset.key || 'all';
    this._applyFilter({ typeFilter: key });
  },

  onToggleHideUnnamed() {
    this._applyFilter({ hideUnnamed: !this.data.hideUnnamed });
  },

  onResetFilters() {
    this._applyFilter({ typeFilter: 'all', nameQuery: '', hideUnnamed: false });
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
    const dev = this.data.filteredDevices[idx];
    if (!dev) return;
    this._ctrl.setActiveTab('workspace');
    this._ctrl.connectDevice(dev);
    wx.navigateBack({
      fail: () => wx.reLaunch({ url: '/pages/device/index' }),
    });
  },
});
