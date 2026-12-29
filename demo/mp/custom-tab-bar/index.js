Component({
  data: {
    hidden: false,
    activeTab: 'device',
    theme: 'light',
    tabDevice: '设备',
    tabMe: '我的',
    tab2Title: '智能手表',
    tab2Sub: '未连接 · 点击查看',
    tab2Online: false,
    tab2Emoji: '⌚',
  },

  lifetimes: {
    attached() {
      const app = getApp();
      this._ctrl = app.getController();
      this._unsub = this._ctrl.subscribe((s) => {
        const t = s.t || {};
        const next = {
          hidden: Boolean(s.overlayOpen),
          activeTab: s.activeTab || 'device',
          theme: s.theme || 'light',
          tabDevice: t.tabDevice || '设备',
          tabMe: t.tabMe || '我的',
          tab2Title: s.tab2Title || '',
          tab2Sub: s.tab2Sub || '',
          tab2Online: Boolean(s.tab2Online),
          tab2Emoji: s.tab2Emoji || '⌚',
        };
        const patch = {};
        let changed = false;
        Object.keys(next).forEach((k) => {
          if (this.data[k] !== next[k]) {
            patch[k] = next[k];
            changed = true;
          }
        });
        if (changed) {
          this.setData(patch);
        }
      });
    },
    detached() {
      if (this._unsub) {
        this._unsub();
        this._unsub = null;
      }
    },
  },

  methods: {
    onTapTab(e) {
      const tab = e.currentTarget.dataset.tab;
      if (!tab || tab === this.data.activeTab) return;
      if (this._ctrl) {
        this._ctrl.setActiveTab(tab);
      }
      wx.pageScrollTo?.({ scrollTop: 0, duration: 0 });
    },
  },
});
