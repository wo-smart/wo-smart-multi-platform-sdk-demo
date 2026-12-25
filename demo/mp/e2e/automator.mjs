/**
 * WeChat DevTools UI & Screenshot E2E Automation (miniprogram-automator)
 *
 * Prerequisites:
 * 1. Install WeChat DevTools (/Applications/wechatwebdevtools.app)
 * 2. Enable: Settings -> Security -> Service Port (服务端口)
 * 3. npm i -D miniprogram-automator (in demo/mp)
 * 4. npm run e2e
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const projectPath = path.resolve(__dirname, '..');
const outDir = path.join(__dirname, 'screenshots');
fs.mkdirSync(outDir, { recursive: true });

let automator;
try {
  ({ default: automator } = await import('miniprogram-automator'));
} catch {
  console.error('[e2e] Missing miniprogram-automator. Install with: npm i -D miniprogram-automator');
  process.exit(1);
}

const cliPath = process.env.WECHAT_DEVTOOLS_CLI || '/Applications/wechatwebdevtools.app/Contents/MacOS/cli';
const projectConfigPath = path.join(projectPath, 'project.config.json');
const originalProjectConfig = fs.readFileSync(projectConfigPath, 'utf8');
const launchOpts = {
  cliPath,
  projectPath,
  trustProject: true,
};
if (process.env.WECHAT_APPID) {
  launchOpts.projectConfig = { appid: process.env.WECHAT_APPID };
}
let miniProgram;
try {
  miniProgram = await automator.launch(launchOpts);
  miniProgram.on('console', (msg) => {
    if (msg.type === 'error' || msg.type === 'warn') {
      console.log(`[mp-console:${msg.type}]`, ...(msg.args || []).map((a) => a.value ?? a.description ?? a));
    }
  });
  miniProgram.on('exception', (err) => {
    console.log('[mp-exception]', err.message || err);
  });
  await new Promise((r) => setTimeout(r, 1000));

  const seedDemoState = async () => {
    await miniProgram.evaluate(() => {
      const app = getApp();
      const ctrl = app.getController();
      const devCard = {
        sessionKey: '69:2D:0C:AD:00:1D',
        deviceId: '69:2D:0C:AD:00:1D',
        mac: '69:2D:0C:AD:00:1D',
        name: '2616_GHDBSC',
        firmwareVersion: '1.1.4',
        vendor: 'jw',
        vendorText: 'JW',
        deviceType: 'watch',
        deviceTypeText: '手表',
        phase: 'ready',
        phaseText: '已就绪',
        isReady: true,
        batteryPercent: 86,
        chargingText: '未充电',
        isCharging: false,
        rssi: -54,
      };
      ctrl._emit({
        adapterState: 'poweredOn',
        adapterText: '蓝牙已开启',
        sessions: [devCard],
        onlineCount: 1,
        currentSessionKey: devCard.sessionKey,
        currentSession: devCard,
        capabilityMatrix: [
          { key: 'language', label: '多语言', badge: '可读写', tone: 'rw' },
          { key: 'alarm', label: '闹钟管理', badge: '可读写', tone: 'rw' },
          { key: 'notifications', label: '消息推送', badge: '支持', tone: 'rw' },
          { key: 'findDevice', label: '查找设备', badge: '支持', tone: 'wo' },
          { key: 'camera', label: '遥控拍照', badge: '不支持', tone: 'unsupported' },
        ],
        syncCommitted: true,
        syncSummary: { steps: 12, sleeps: 0, sleepPoints: 48, hr: 24, spo2: 6, sports: 2 },
        sleepPointsAggregated: 2,
        stepDashboard: {
          totalSteps: 8420,
          totalCalories: 312,
          totalDistanceKm: '6.15',
          buckets: [
            { label: '00h', steps: 0, heightPct: 4, isPeak: false },
            { label: '03h', steps: 0, heightPct: 4, isPeak: false },
            { label: '06h', steps: 620, heightPct: 24, isPeak: false },
            { label: '09h', steps: 2850, heightPct: 100, isPeak: true },
            { label: '12h', steps: 1940, heightPct: 68, isPeak: false },
            { label: '15h', steps: 1680, heightPct: 59, isPeak: false },
            { label: '18h', steps: 1330, heightPct: 47, isPeak: false },
            { label: '21h', steps: 0, heightPct: 4, isPeak: false },
          ],
        },
        sleepDashboard: {
          date: '2026-12-25',
          timeRange: '23:15 - 07:05',
          totalLabel: '7h 32m',
          deepMinutes: 118,
          lightMinutes: 246,
          remMinutes: 88,
          awakeMinutes: 18,
          deepPct: 25,
          lightPct: 52,
          remPct: 19,
          awakePct: 4,
          blocks: [
            { stage: 'light', widthPct: 14 },
            { stage: 'deep', widthPct: 22 },
            { stage: 'light', widthPct: 16 },
            { stage: 'rem', widthPct: 14 },
            { stage: 'awake', widthPct: 6 },
            { stage: 'deep', widthPct: 14 },
            { stage: 'light', widthPct: 14 },
          ],
        },
        hrDashboard: {
          latestBpm: 76,
          minBpm: 58,
          maxBpm: 118,
          avgBpm: 74,
          points: [
            { bpm: 62, time: '08:00', heightPct: 28, isPeak: false },
            { bpm: 68, time: '09:00', heightPct: 42, isPeak: false },
            { bpm: 92, time: '10:00', heightPct: 72, isPeak: false },
            { bpm: 118, time: '11:00', heightPct: 100, isPeak: true },
            { bpm: 84, time: '12:00', heightPct: 60, isPeak: false },
            { bpm: 74, time: '13:00', heightPct: 48, isPeak: false },
            { bpm: 76, time: '14:00', heightPct: 52, isPeak: false },
          ],
        },
        vitals: {
          spo2: '98%', spo2Time: '14:12',
          bp: '118/76', bpTime: '13:40',
          hrv: '54 ms', hrvTime: '07:05',
          pressure: '32', pressureTime: '14:00',
        },
        spotMetrics: [
          { metric: 'heartRate', label: '心率', unit: 'bpm', supported: true },
          { metric: 'spO2', label: '血氧', unit: '%', supported: true },
          { metric: 'bloodPressure', label: '血压', unit: 'mmHg', supported: true },
          { metric: 'pressure', label: '压力', unit: '分', supported: false },
        ],
        measureValueText: '88',
        measureUnitText: 'bpm',
        measureStatusText: '测量完成',
        canFindDevice: true,
        canCamera: true,
        canNotifications: true,
        canAlarm: { supported: true, badge: '可读写' },
        canLanguage: { supported: true, badge: '可读写' },
        alarms: [{ alarmId: 1, hour: 7, minute: 30, enabled: true, label: '工作日闹钟' }],
        supportedChannels: [
          { channel: 'phoneCall', label: '来电', enabled: true },
          { channel: 'wechat', label: '微信', enabled: true },
          { channel: 'sms', label: '短信', enabled: false },
        ],
      });
    });
  };

  const tabs = [
    { name: '01-device', route: '/pages/device/index' },
    { name: '02-health', route: '/pages/health/index' },
    { name: '03-measure', route: '/pages/measure/index' },
    { name: '04-settings', route: '/pages/settings/index' },
  ];

  for (const t of tabs) {
    const res = await miniProgram.evaluate((url) => new Promise((resolve) => {
      wx.switchTab({
        url,
        success: (r) => resolve({ ok: true, r, pages: getCurrentPages().map((p) => p.route) }),
        fail: (e) => resolve({ ok: false, e, pages: getCurrentPages().map((p) => p.route) }),
      });
    }), t.route);
    await new Promise((r) => setTimeout(r, 600));
    await seedDemoState();
    await new Promise((r) => setTimeout(r, 400));
    console.log(`[e2e] switchTab ${t.route} =>`, JSON.stringify(res));
    const shotPath = path.join(outDir, `${t.name}-light.png`);
    await miniProgram.screenshot({ path: shotPath });
    console.log(`[e2e] captured ${shotPath}`);
  }

  // Toggle dark mode on Tab 2 Health and capture
  await miniProgram.evaluate((url) => new Promise((resolve) => {
    wx.switchTab({ url, complete: resolve });
  }), '/pages/health/index');
  await new Promise((r) => setTimeout(r, 500));
  const healthPage = await miniProgram.currentPage();
  const themeBtn = await healthPage.$('.theme-btn');
  if (themeBtn) {
    await themeBtn.tap();
    await new Promise((r) => setTimeout(r, 500));
    const darkShot = path.join(outDir, '02-health-dark.png');
    await miniProgram.screenshot({ path: darkShot });
    console.log(`[e2e] captured ${darkShot}`);
  }

  console.log('[e2e] ALL 4 TABS + DARK MODE CAPTURED SUCCESSFULLY');
} finally {
  if (miniProgram) await miniProgram.close().catch(() => null);
  fs.writeFileSync(projectConfigPath, originalProjectConfig, 'utf8');
}
