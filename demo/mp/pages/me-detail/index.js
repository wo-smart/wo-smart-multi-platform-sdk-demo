import { AVATAR_PRESETS } from '../../services/user_profile.js';

const TITLES = {
  zh: {
    profile: '个人资料与头像',
    goals: '每日健康目标',
    preferences: '单位与同步偏好',
    privacy: '隐私政策与健康声明',
    about: '关于 FitKeep',
  },
  en: {
    profile: 'Profile & Avatar',
    goals: 'Daily Health Goals',
    preferences: 'Units & Sync Preferences',
    privacy: 'Privacy & Disclaimer',
    about: 'About FitKeep',
  },
};

Page({
  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    section: 'profile',
    avatarPresets: AVATAR_PRESETS,
    activePreset: AVATAR_PRESETS[0],
    avatarType: 'preset',
    avatarPresetId: 'a1',
    avatarPath: '',
    nickname: 'Alex',
    gender: 'male',
    birthYear: '1998',
    heightCm: '175',
    weightKg: '67',
    stepGoal: '8000',
    sleepGoalHours: '8',
    calorieGoal: '400',
    autoSyncOnConnect: true,
    unitMetric: true,
    tempCelsius: true,
    hour24: true,
  },

  onLoad(options) {
    const section = options?.section || 'profile';
    this._ctrl = getApp().getController();
    const s = this._ctrl.getSnapshot();
    const p = s.userProfile || {};
    const activePreset = AVATAR_PRESETS.find((x) => x.id === p.avatarPresetId) || AVATAR_PRESETS[0];

    this.setData({
      section,
      theme: s.theme,
      locale: s.locale,
      t: s.t,
      activePreset,
      avatarType: p.avatarType || 'preset',
      avatarPresetId: p.avatarPresetId || 'a1',
      avatarPath: p.avatarPath || '',
      nickname: p.nickname || 'Alex',
      gender: p.gender === 'female' ? 'female' : 'male',
      birthYear: String(p.birthYear || 1998),
      heightCm: String(p.heightCm || 175),
      weightKg: String(p.weightKg || 67),
      stepGoal: String(p.stepGoal || 8000),
      sleepGoalHours: String(p.sleepGoalHours || 8),
      calorieGoal: String(p.calorieGoal || 400),
      autoSyncOnConnect: p.autoSyncOnConnect !== false,
      unitMetric: p.unitMetric !== false,
      tempCelsius: p.tempCelsius !== false,
      hour24: p.hour24 !== false,
    });

    this._unsub = this._ctrl.subscribe((snap) => {
      const title = (TITLES[snap.locale] || TITLES.zh)[this.data.section] || '';
      this.setData({ theme: snap.theme, locale: snap.locale, t: snap.t });
      this._ctrl.syncNavigationBar('meDetail', title);
    });
  },

  onUnload() {
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  onInput(e) {
    const field = e.currentTarget.dataset.field;
    if (field) this.setData({ [field]: e.detail.value });
  },

  onPickGender(e) {
    const gender = e.currentTarget.dataset.gender;
    if (gender === 'male' || gender === 'female') {
      this.setData({ gender });
    }
  },

  onPickAvatarPreset(e) {
    const id = e.currentTarget.dataset.id;
    const preset = AVATAR_PRESETS.find((x) => x.id === id) || AVATAR_PRESETS[0];
    this.setData({
      avatarType: 'preset',
      avatarPresetId: preset.id,
      activePreset: preset,
    });
  },

  onChooseLocalPhoto() {
    const handleTempPath = (tempPath) => {
      if (!tempPath) return;
      const fs = wx.getFileSystemManager?.();
      if (fs && typeof fs.saveFile === 'function') {
        fs.saveFile({
          tempFilePath: tempPath,
          success: (res) => {
            this.setData({ avatarType: 'photo', avatarPath: res.savedFilePath || tempPath });
          },
          fail: () => {
            this.setData({ avatarType: 'photo', avatarPath: tempPath });
          },
        });
      } else {
        this.setData({ avatarType: 'photo', avatarPath: tempPath });
      }
    };

    if (typeof wx.chooseMedia === 'function') {
      wx.chooseMedia({
        count: 1,
        mediaType: ['image'],
        sourceType: ['album', 'camera'],
        success: (res) => {
          const path = res?.tempFiles?.[0]?.tempFilePath;
          handleTempPath(path);
        },
      });
    } else if (typeof wx.chooseImage === 'function') {
      wx.chooseImage({
        count: 1,
        sourceType: ['album', 'camera'],
        success: (res) => {
          const path = res?.tempFilePaths?.[0];
          handleTempPath(path);
        },
      });
    }
  },

  async onSaveProfile() {
    await this._ctrl.updateUserProfile({
      nickname: this.data.nickname,
      gender: this.data.gender,
      birthYear: Number(this.data.birthYear) || 1998,
      heightCm: Number(this.data.heightCm) || 175,
      weightKg: Number(this.data.weightKg) || 67,
      avatarType: this.data.avatarType,
      avatarPresetId: this.data.avatarPresetId,
      avatarPath: this.data.avatarPath,
    }, { syncToDevice: true });
    this._ctrl.showToast(this.data.locale === 'en' ? 'Profile saved' : '个人资料已保存', 'success');
    wx.navigateBack({ fail: () => {} });
  },

  onPickStepPreset(e) {
    const val = e.currentTarget.dataset.val;
    if (val) this.setData({ stepGoal: String(val) });
  },

  async onSaveGoals() {
    await this._ctrl.updateUserProfile({
      stepGoal: Number(this.data.stepGoal) || 8000,
      sleepGoalHours: Number(this.data.sleepGoalHours) || 8,
      calorieGoal: Number(this.data.calorieGoal) || 400,
    }, { syncToDevice: true });
    this._ctrl.showToast(this.data.locale === 'en' ? 'Goals saved' : '每日目标已保存', 'success');
    wx.navigateBack({ fail: () => {} });
  },

  async onTogglePref(e) {
    const key = e.currentTarget.dataset.key;
    const val = Boolean(e.detail.value);
    if (!key) return;
    this.setData({ [key]: val });
    await this._ctrl.updateUserProfile({ [key]: val }, { syncToDevice: false });
  },
});
