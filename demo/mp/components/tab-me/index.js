Component({
  options: {
    styleIsolation: 'apply-shared',
  },

  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    toastMessage: '',
    toastTone: 'info',
    userProfile: {},
    profileDerived: {
      age: 28,
      bmi: '21.9',
      bmiStatus: '标准',
      bmiTone: 'emerald',
      genderLabel: '男',
      avatarPreset: { id: 'a1', emoji: '🏃', bg: 'linear-gradient(135deg,#3B82F6,#6366F1)' },
    },
    profileLastSyncedText: '',
  },

  lifetimes: {
    attached() {
      this._ctrl = getApp().getController();
      this._ctrl.init();
      this._unsub = this._ctrl.subscribe((s) => {
        this.setData({
          theme: s.theme,
          locale: s.locale,
          t: s.t,
          toastMessage: s.toastMessage,
          toastTone: s.toastTone,
          userProfile: s.userProfile,
          profileDerived: s.profileDerived,
          profileLastSyncedText: s.profileLastSyncedText,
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
    onToggleTheme() {
      this._ctrl.toggleTheme();
    },

    onToggleLocale() {
      this._ctrl.toggleLocale();
    },

    onSyncProfileNow() {
      this._ctrl.syncProfileToAllReadyDevices({ silentNoDevice: false });
    },

    onOpenMeDetail(e) {
      const section = e.currentTarget.dataset.section;
      if (!section) return;
      wx.navigateTo({ url: `/pages/me-detail/index?section=${encodeURIComponent(section)}` });
    },
  },
});
