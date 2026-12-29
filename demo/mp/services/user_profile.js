export const PROFILE_STORAGE_KEY = 'fitkeep_user_profile_v1';

export const AVATAR_PRESETS = [
  { id: 'a1', emoji: '🏃', bg: 'linear-gradient(135deg,#3B82F6,#6366F1)' },
  { id: 'a2', emoji: '🧘', bg: 'linear-gradient(135deg,#8B5CF6,#EC4899)' },
  { id: 'a3', emoji: '🚴', bg: 'linear-gradient(135deg,#10B981,#0EA5E9)' },
  { id: 'a4', emoji: '⛰️', bg: 'linear-gradient(135deg,#F59E0B,#EF4444)' },
  { id: 'a5', emoji: '🌊', bg: 'linear-gradient(135deg,#06B6D4,#2563EB)' },
];

export const DEFAULT_USER_PROFILE = Object.freeze({
  nickname: 'Alex',
  gender: 'male',
  birthYear: 1998,
  birthMonth: 1,
  birthDay: 1,
  heightCm: 175,
  weightKg: 67,
  stepGoal: 8000,
  sleepGoalHours: 8,
  calorieGoal: 400,
  avatarType: 'preset',
  avatarPresetId: 'a1',
  avatarPath: '',
  autoSyncOnConnect: true,
  unitMetric: true,
  tempCelsius: true,
  hour24: true,
});

export function normalizeUserProfile(raw = {}) {
  const src = raw && typeof raw === 'object' ? raw : {};
  const presetIds = new Set(AVATAR_PRESETS.map((p) => p.id));
  const nickname = String(src.nickname ?? DEFAULT_USER_PROFILE.nickname).trim() || DEFAULT_USER_PROFILE.nickname;
  const gender = src.gender === 'female' ? 'female' : 'male';
  const birthYear = Math.max(1930, Math.min(2020, Math.round(Number(src.birthYear) || DEFAULT_USER_PROFILE.birthYear)));
  const birthMonth = Math.max(1, Math.min(12, Math.round(Number(src.birthMonth) || 1)));
  const birthDay = Math.max(1, Math.min(31, Math.round(Number(src.birthDay) || 1)));
  const heightCm = Math.max(100, Math.min(230, Math.round(Number(src.heightCm) || DEFAULT_USER_PROFILE.heightCm)));
  const weightKg = Math.max(25, Math.min(200, Math.round(Number(src.weightKg) || DEFAULT_USER_PROFILE.weightKg)));
  const stepGoal = Math.max(1000, Math.min(100000, Math.round(Number(src.stepGoal) || DEFAULT_USER_PROFILE.stepGoal)));
  const sleepGoalHours = Math.max(4, Math.min(12, Number(src.sleepGoalHours) || DEFAULT_USER_PROFILE.sleepGoalHours));
  const calorieGoal = Math.max(100, Math.min(5000, Math.round(Number(src.calorieGoal) || DEFAULT_USER_PROFILE.calorieGoal)));
  const avatarPresetId = presetIds.has(src.avatarPresetId) ? src.avatarPresetId : DEFAULT_USER_PROFILE.avatarPresetId;
  const avatarPath = typeof src.avatarPath === 'string' ? src.avatarPath : '';
  const avatarType = src.avatarType === 'photo' && avatarPath ? 'photo' : 'preset';

  return {
    nickname,
    gender,
    birthYear,
    birthMonth,
    birthDay,
    heightCm,
    weightKg,
    stepGoal,
    sleepGoalHours,
    calorieGoal,
    avatarType,
    avatarPresetId,
    avatarPath,
    autoSyncOnConnect: src.autoSyncOnConnect !== false,
    unitMetric: src.unitMetric !== false,
    tempCelsius: src.tempCelsius !== false,
    hour24: src.hour24 !== false,
  };
}

export function loadStoredUserProfile(storage = null) {
  try {
    const reader = storage?.getStorageSync || (typeof wx !== 'undefined' ? wx.getStorageSync : null);
    if (typeof reader === 'function') {
      const saved = reader(PROFILE_STORAGE_KEY);
      if (saved && typeof saved === 'object') {
        return normalizeUserProfile(saved);
      }
      if (typeof saved === 'string' && saved.trim()) {
        return normalizeUserProfile(JSON.parse(saved));
      }
    }
  } catch (_) {}
  return normalizeUserProfile(DEFAULT_USER_PROFILE);
}

export function saveStoredUserProfile(profile, storage = null) {
  const normalized = normalizeUserProfile(profile);
  try {
    const writer = storage?.setStorageSync || (typeof wx !== 'undefined' ? wx.setStorageSync : null);
    if (typeof writer === 'function') {
      writer(PROFILE_STORAGE_KEY, normalized);
    }
  } catch (_) {}
  return normalized;
}

export function computeProfileDerived(profile, locale = 'zh', currentYear = new Date().getFullYear()) {
  const p = normalizeUserProfile(profile);
  const en = locale === 'en';
  const age = Math.max(6, Math.min(110, currentYear - p.birthYear));
  const hMeter = p.heightCm / 100;
  const bmiNum = hMeter > 0 ? p.weightKg / (hMeter * hMeter) : 21.9;
  const bmi = bmiNum.toFixed(1);

  let bmiStatus = en ? 'Normal' : '标准';
  let bmiTone = 'emerald';
  if (bmiNum < 18.5) {
    bmiStatus = en ? 'Underweight' : '偏瘦';
    bmiTone = 'sky';
  } else if (bmiNum >= 28) {
    bmiStatus = en ? 'Obese' : '偏高';
    bmiTone = 'rose';
  } else if (bmiNum >= 24) {
    bmiStatus = en ? 'Overweight' : '超重';
    bmiTone = 'amber';
  }

  const genderLabel = p.gender === 'female' ? (en ? 'Female' : '女') : (en ? 'Male' : '男');
  const avatarPreset = AVATAR_PRESETS.find((x) => x.id === p.avatarPresetId) || AVATAR_PRESETS[0];
  const summaryText = en
    ? `${genderLabel} · ${age}y · ${p.heightCm}cm · ${p.weightKg}kg`
    : `${genderLabel} · ${age}岁 · ${p.heightCm}cm · ${p.weightKg}kg`;

  return {
    age,
    bmi,
    bmiStatus,
    bmiTone,
    genderLabel,
    avatarPreset,
    summaryText,
  };
}
