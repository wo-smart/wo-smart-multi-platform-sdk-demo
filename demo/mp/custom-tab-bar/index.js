Component({
  data: {
    hidden: false,
    activeTab: 'device',
    theme: 'light',
    onlineCount: 0,
    tabDevice: '设备',
    hubSub: '3 类 · 0 在线',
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
        this.setData({
          hidden: Boolean(s.overlayOpen),
          activeTab: s.activeTab || 'device',
          theme: s.theme || 'light',
          onlineCount: s.onlineCount || 0,
          tabDevice: t.tabDevice || '设备',
          hubSub: `${t.hubTabSubPrefix || '3 类'} · ${s.onlineCount || 0} ${t.onlineUnit || '在线'}`,
          tab2Title: s.tab2Title || '',
          tab2Sub: s.tab2Sub || '',
          tab2Online: Boolean(s.tab2Online),
          tab2Emoji: s.tab2Emoji || '⌚',
        });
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
      if (!tab) return;
      if (this._ctrl) {
        this._ctrl.setActiveTab(tab);
      }
      const url = tab === 'device' ? '/pages/device/index' : '/pages/workspace/index';
      wx.switchTab({ url });
    },
  },
});
