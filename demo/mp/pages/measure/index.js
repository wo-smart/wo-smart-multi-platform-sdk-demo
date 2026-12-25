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
        this.ctrl.syncNavigationBar('measure');
      }
    });
  },

  onShow() {
    this.ctrl?.syncNavigationBar('measure');
  },

  onUnload() {
    if (this.unsub) this.unsub();
  },

  onToggleTheme() { this.ctrl.toggleTheme(); },
  onToggleLocale() { this.ctrl.toggleLocale(); },

  onSwitchSubTab(e) {
    const tab = e.currentTarget.dataset.tab;
    if (!tab) return;
    this.ctrl.setMeasureSubTab(tab);
    if (tab === 'sport') this.ctrl.loadSportCapabilities();
    if (tab === 'auto') this.ctrl.loadAutoMeasures();
  },

  onSelectMetric(e) {
    const metric = e.currentTarget.dataset.metric;
    if (metric) this.ctrl.selectMetric(metric);
  },

  onStartMeasure() { this.ctrl.startSpotMeasure(); },
  onStopMeasure() { this.ctrl.stopSpotMeasure(); },

  onSelectSport(e) {
    const type = e.currentTarget.dataset.type;
    if (type !== undefined && type !== null) this.ctrl.selectSport(type);
  },

  onStartSport() { this.ctrl.startSport(); },
  onPauseSport() { this.ctrl.pauseSport(); },
  onResumeSport() { this.ctrl.resumeSport(); },
  onStopSport() { this.ctrl.stopSport(); },
  onLoadAuto() { this.ctrl.loadAutoMeasures(); },

  onToggleAuto(e) {
    const metric = e.currentTarget.dataset.metric;
    const interval = Number(e.currentTarget.dataset.interval) || 30;
    const enabled = Boolean(e.detail.value);
    this.ctrl.toggleAutoMeasure(metric, enabled, interval);
  },
});
