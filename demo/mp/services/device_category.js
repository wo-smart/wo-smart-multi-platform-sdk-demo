import { WSDeviceType } from '../vendor/ws-ble-sdk/index.js';

export const DeviceCategory = Object.freeze({
  watch: 'watch',
  ring: 'ring',
  screenlessBand: 'screenlessBand',
});

export const DEVICE_CATEGORIES = Object.freeze([
  DeviceCategory.watch,
  DeviceCategory.ring,
  DeviceCategory.screenlessBand,
]);

const CATEGORY_META = Object.freeze({
  [DeviceCategory.watch]: {
    id: DeviceCategory.watch,
    image: '/assets/icon_device_type_watch.png',
    singleImage: '/assets/icon_device_single_watch.png',
    emoji: '⌚',
    accent: '#2563EB',
    heroGradient: 'linear-gradient(135deg, #2563EB, #4F46E5)',
    zh: {
      title: '智能手表',
      shortTitle: '手表',
      subtitle: '手表与带屏手环 · 支持同品类多设备',
      subTabs: ['健康数据', '点测监测', '运动', '设置'],
    },
    en: {
      title: 'Smart Watch',
      shortTitle: 'Watch',
      subtitle: 'Watch & Band · Multi-device',
      subTabs: ['Health', 'Measure', 'Sport', 'Settings'],
    },
  },
  [DeviceCategory.ring]: {
    id: DeviceCategory.ring,
    image: '/assets/icon_device_type_ring.png',
    singleImage: '/assets/icon_device_single_ring.png',
    emoji: '💍',
    accent: '#7C3AED',
    heroGradient: 'linear-gradient(135deg, #6D28D9, #2563EB)',
    zh: {
      title: '智能戒指',
      shortTitle: '戒指',
      subtitle: '无感睡眠与 HRV 监测',
      subTabs: ['健康数据', '点测监测', '运动', '戒指设置'],
    },
    en: {
      title: 'Smart Ring',
      shortTitle: 'Ring',
      subtitle: 'Sleep & HRV',
      subTabs: ['Health', 'Measure', 'Sport', 'Settings'],
    },
  },
  [DeviceCategory.screenlessBand]: {
    id: DeviceCategory.screenlessBand,
    image: '/assets/icon_device_type_heat_stress_watch.png',
    singleImage: '/assets/icon_device_single_screenless_band.png',
    emoji: '〰️',
    accent: '#10B981',
    heroGradient: 'linear-gradient(135deg, #0F766E, #0284C7)',
    zh: {
      title: '无屏手环',
      shortTitle: '手环',
      subtitle: '24h 连续体能追踪',
      subTabs: ['健康数据', '运动', '手环设置'],
    },
    en: {
      title: 'Screenless Band',
      shortTitle: 'Band',
      subtitle: '24h Tracking',
      subTabs: ['Health', 'Sport', 'Settings'],
    },
  },
});

export function categoryFromDeviceType(deviceType) {
  switch (deviceType) {
    case WSDeviceType.ring:
    case 'ring':
      return DeviceCategory.ring;
    case WSDeviceType.screenlessBand:
    case 'screenlessBand':
      return DeviceCategory.screenlessBand;
    case WSDeviceType.glasses:
    case 'glasses':
    case WSDeviceType.watch:
    case WSDeviceType.band:
    case 'watch':
    case 'band':
    default:
      return DeviceCategory.watch;
  }
}

export function getCategoryMeta(category, locale = 'zh') {
  const base = CATEGORY_META[category] || CATEGORY_META[DeviceCategory.watch];
  const loc = locale === 'en' ? base.en : base.zh;
  return {
    id: base.id,
    image: base.image,
    singleImage: base.singleImage,
    emoji: base.emoji,
    accent: base.accent,
    heroGradient: base.heroGradient,
    title: loc.title,
    shortTitle: loc.shortTitle,
    subtitle: loc.subtitle,
    subTabs: loc.subTabs,
  };
}
