import { WSMetricType } from '../../vendor/ws-ble-sdk/index.js';

const METRIC_TIPS = {
  zh: {
    steps: '世界卫生组织建议成年人每日步行 8,000–10,000 步或保持每周 150 分钟中等强度有氧活动，有助于提升心肺耐力。',
    sleep: '成年人建议每晚保持 7–9 小时规律睡眠，深睡占比在 15%–25% 之间通常代表良好的夜间体能恢复。',
    heartRate: '成年人安静状态下的静息心率一般为 60–100 bpm，规律运动人群的静息心率可能略低。',
    spO2: '日常清醒状态下血氧饱和度参考范围一般为 95%–100%。佩戴时保持表带/戒指贴合皮肤可提高采集稳定性。',
    bloodPressure: '日常血压参考范围约为收缩压 90–120 mmHg、舒张压 60–80 mmHg。建议静坐 5 分钟后在安静环境下测量。',
    temperature: '人体正常体表参考体温围绕 36.5°C 上下小幅波动，受昼夜节律、运动及环境温度影响。',
    stress: '压力值 0–29 为放松、30–59 为正常、60–79 为中等、80 以上为偏高。压力偏高时建议进行 3–5 分钟深呼吸放松。',
    hrv: 'HRV（RMSSD）反映自主神经系统调节与恢复状态，数值相对自身基线偏高通常代表恢复良好。',
  },
  en: {
    steps: 'Aiming for 8,000–10,000 daily steps or 150 minutes of moderate weekly activity supports cardiovascular wellness.',
    sleep: 'Most adults benefit from 7–9 hours of consistent sleep per night, with deep sleep supporting physical recovery.',
    heartRate: 'Typical resting heart rate for adults ranges from 60 to 100 bpm, and regular exercise often lowers it.',
    spO2: 'Typical blood oxygen saturation during rest is 95%–100%. Ensure a snug wearable fit during measurement.',
    bloodPressure: 'Typical resting reference is around 90–120 / 60–80 mmHg. Rest quietly for 5 minutes before measuring.',
    temperature: 'Baseline skin/body temperature fluctuates mildly around 36.5°C with circadian rhythm and activity.',
    stress: 'Stress zones: 0–29 Relaxed, 30–59 Normal, 60–79 Medium, 80+ High. Try slow breathing when elevated.',
    hrv: 'Higher HRV (RMSSD) relative to your personal baseline generally indicates stronger recovery and autonomic balance.',
  },
};

function computeDetailView(metric, s) {
  const en = s.locale === 'en';
  const t = s.t || {};
  const days = s.historyDays || 1;
  let metricTitle = '';
  let metricSubtitle = '';
  let accentClass = 'primary';
  let headlineValue = '--';
  let chartType = 'steps';
  let chartData = null;
  let hasChartData = false;
  let xAxisLabels = [];
  let summaryStats = [];
  let sdkMetric = null;

  if (metric === 'steps') {
    metricTitle = t.chartSteps || '步数';
    metricSubtitle = en ? 'Steps, distance & active calories' : '步数、距离与热量趋势';
    accentClass = 'primary';
    const d = s.stepChart || {};
    headlineValue = String(d.totalSteps || 0);
    chartType = 'steps';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Total Steps' : '总步数', value: String(d.totalSteps || 0) },
      { label: en ? 'Distance' : '距离', value: `${d.totalDistanceKm || '0.00'} km` },
      { label: en ? 'Calories' : '消耗', value: `${d.totalCalories || 0} kcal` },
    ];
  } else if (metric === 'sleep') {
    metricTitle = t.chartSleep || '睡眠分期';
    metricSubtitle = days <= 1 ? (t.chartSleep1dSub || '') : (t.chartSleepMultiSub || '');
    accentClass = 'violet';
    if (days <= 1) {
      const d = s.sleepChart;
      headlineValue = d ? d.totalLabel : '--';
      chartType = 'sleep1d';
      chartData = d;
      hasChartData = Boolean(d && d.hasData);
      xAxisLabels = d ? [d.startTime, d.endTime] : [];
      summaryStats = [
        { label: t.deep || '深睡', value: d ? `${d.deepMinutes}m` : '--' },
        { label: t.light || '浅睡', value: d ? `${d.lightMinutes}m` : '--' },
        { label: t.rem || 'REM', value: d ? `${d.remMinutes}m` : '--' },
      ];
    } else {
      const d = s.sleepDailyBars || {};
      headlineValue = d.avgLabel || '--';
      chartType = 'sleepMulti';
      chartData = d;
      hasChartData = Boolean(d.hasData);
      xAxisLabels = d.xAxisLabels || [];
      const activeBars = (d.bars || []).filter((b) => b.totalMinutes > 0);
      const maxMin = activeBars.length > 0 ? Math.max(...activeBars.map((b) => b.totalMinutes)) : 0;
      summaryStats = [
        { label: en ? 'Avg Sleep' : '日均睡眠', value: d.avgLabel || '--' },
        { label: en ? 'Longest' : '最长睡眠', value: maxMin > 0 ? `${Math.floor(maxMin / 60)}h ${maxMin % 60}m` : '--' },
        { label: en ? 'Nights' : '记录天数', value: `${activeBars.length}` },
      ];
    }
  } else if (metric === 'heartRate') {
    sdkMetric = WSMetricType.heartRate;
    metricTitle = t.chartHr || '心率';
    metricSubtitle = days <= 1 ? (t.chartHr1dSub || '') : (t.chartHrMultiSub || '');
    accentClass = 'rose';
    if (days <= 1) {
      const d = s.hrChart;
      headlineValue = d ? `${d.latestBpm} bpm` : '--';
      chartType = 'hr1d';
      chartData = d;
      hasChartData = Boolean(d && d.hasData);
      xAxisLabels = d?.xAxisLabels || [];
      summaryStats = [
        { label: en ? 'Latest' : '最新', value: d ? `${d.latestBpm}` : '--' },
        { label: en ? 'Max' : '最高', value: d ? `${d.maxBpm}` : '--' },
        { label: en ? 'Min' : '最低', value: d ? `${d.minBpm}` : '--' },
      ];
    } else {
      const d = s.hrDayRanges || {};
      const vals = (d.ranges || []).filter((r) => r.hasValue);
      const maxBpm = vals.length > 0 ? Math.max(...vals.map((r) => r.maxBpm)) : null;
      const minBpm = vals.length > 0 ? Math.min(...vals.map((r) => r.minBpm)) : null;
      headlineValue = d.latestBpm ? `${d.latestBpm} bpm` : '--';
      chartType = 'hrMulti';
      chartData = d;
      hasChartData = Boolean(d.hasData);
      xAxisLabels = d.xAxisLabels || [];
      summaryStats = [
        { label: en ? 'Latest' : '最新', value: d.latestBpm ? `${d.latestBpm}` : '--' },
        { label: en ? 'Max' : '最高', value: maxBpm != null ? `${maxBpm}` : '--' },
        { label: en ? 'Min' : '最低', value: minBpm != null ? `${minBpm}` : '--' },
      ];
    }
  } else if (metric === 'spO2') {
    sdkMetric = WSMetricType.spO2;
    metricTitle = t.chartSpo2 || '血氧饱和度';
    metricSubtitle = t.chartSpo2Sub || '';
    accentClass = 'sky';
    const d = s.spo2Chart || {};
    const vals = (d.points || []).map((p) => Number(p.value)).filter((v) => !Number.isNaN(v));
    headlineValue = d.latestText || '--';
    chartType = 'spo2';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Latest' : '最新', value: d.latestText || '--' },
      { label: en ? 'Lowest' : '最低', value: vals.length ? `${Math.min(...vals)}%` : '--' },
      { label: en ? 'Samples' : '采样数', value: `${vals.length}` },
    ];
  } else if (metric === 'bloodPressure') {
    sdkMetric = WSMetricType.bloodPressure;
    metricTitle = t.chartBp || '血压区间';
    metricSubtitle = t.chartBpSub || '';
    accentClass = 'violet';
    const d = s.bpChart || {};
    const pts = d.points || [];
    const avgSys = pts.length ? Math.round(pts.reduce((a, p) => a + (Number(p.systolic) || 0), 0) / pts.length) : null;
    const avgDia = pts.length ? Math.round(pts.reduce((a, p) => a + (Number(p.diastolic) || 0), 0) / pts.length) : null;
    headlineValue = d.latestText || '--';
    chartType = 'bp';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Latest' : '最新', value: d.latestText || '--' },
      { label: en ? 'Avg Sys' : '平均收缩压', value: avgSys != null ? `${avgSys}` : '--' },
      { label: en ? 'Avg Dia' : '平均舒张压', value: avgDia != null ? `${avgDia}` : '--' },
    ];
  } else if (metric === 'temperature') {
    sdkMetric = WSMetricType.temperature;
    metricTitle = t.chartTemp || '体温趋势';
    metricSubtitle = t.chartTempSub || '';
    accentClass = 'amber';
    const d = s.tempChart || {};
    const vals = (d.points || []).map((p) => Number(p.celsius)).filter((v) => !Number.isNaN(v));
    headlineValue = d.latestText || '--';
    chartType = 'temp';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Latest' : '最新', value: d.latestText || '--' },
      { label: en ? 'Highest' : '最高', value: vals.length ? `${Math.max(...vals).toFixed(1)}°C` : '--' },
      { label: en ? 'Lowest' : '最低', value: vals.length ? `${Math.min(...vals).toFixed(1)}°C` : '--' },
    ];
  } else if (metric === 'stress') {
    sdkMetric = WSMetricType.pressure;
    metricTitle = t.chartStress || '压力分布';
    metricSubtitle = t.chartStressSub || '';
    accentClass = 'violet';
    const d = s.stressChart || {};
    const vals = (d.points || []).map((p) => Number(p.score)).filter((v) => !Number.isNaN(v));
    const avg = vals.length ? Math.round(vals.reduce((a, b) => a + b, 0) / vals.length) : null;
    headlineValue = d.latestText || '--';
    chartType = 'stress';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Latest' : '最新', value: d.latestText || '--' },
      { label: en ? 'Average' : '平均', value: avg != null ? `${avg}` : '--' },
      { label: en ? 'Peak' : '峰值', value: vals.length ? `${Math.max(...vals)}` : '--' },
    ];
  } else if (metric === 'hrv') {
    sdkMetric = WSMetricType.hrv;
    metricTitle = t.chartHrv || 'HRV 恢复趋势';
    metricSubtitle = t.chartHrvSub || '';
    accentClass = 'emerald';
    const d = s.hrvChart || {};
    const vals = (d.points || []).map((p) => Number(p.rmssdMs)).filter((v) => !Number.isNaN(v));
    const avg = vals.length ? Math.round(vals.reduce((a, b) => a + b, 0) / vals.length) : null;
    headlineValue = d.latestText || '--';
    chartType = 'hrv';
    chartData = d;
    hasChartData = Boolean(d.hasData);
    xAxisLabels = d.xAxisLabels || [];
    summaryStats = [
      { label: en ? 'Latest' : '最新', value: d.latestText || '--' },
      { label: en ? 'Average' : '平均', value: avg != null ? `${avg} ms` : '--' },
      { label: en ? 'Max' : '最高', value: vals.length ? `${Math.max(...vals)} ms` : '--' },
    ];
  }

  const autoItem = sdkMetric ? (s.autoMeasures || []).find((a) => a.metric === sdkMetric) || null : null;
  const healthTip = (METRIC_TIPS[s.locale] || METRIC_TIPS.zh)[metric] || '';

  return {
    metricTitle,
    metricSubtitle,
    accentClass,
    headlineValue,
    chartType,
    chartData,
    hasChartData,
    xAxisLabels,
    summaryStats,
    sdkMetric,
    autoItem,
    healthTip,
  };
}

Page({
  data: {
    theme: 'light',
    locale: 'zh',
    t: {},
    metric: 'steps',
    historyDays: 1,
    windowLabel: '今天',
    canStepForward: false,
    metricTitle: '',
    metricSubtitle: '',
    accentClass: 'primary',
    headlineValue: '--',
    chartType: 'steps',
    chartData: null,
    hasChartData: false,
    xAxisLabels: [],
    summaryStats: [],
    sdkMetric: null,
    autoItem: null,
    healthTip: '',
    stepGoal: 8000,
    sleepGoalHours: 8,
    selectedIndex: -1,
    tooltipText: '',
  },

  onLoad(options) {
    const metric = options?.metric || 'steps';
    this._metric = metric;
    this._ctrl = getApp().getController();
    this._unsub = this._ctrl.subscribe((s) => {
      const view = computeDetailView(this._metric, s);
      this.setData({
        metric: this._metric,
        theme: s.theme,
        locale: s.locale,
        t: s.t,
        historyDays: s.historyDays,
        windowLabel: s.windowLabel,
        canStepForward: s.canStepForward,
        stepGoal: s.userProfile?.stepGoal || 8000,
        sleepGoalHours: s.userProfile?.sleepGoalHours || 8,
        ...view,
      });
      this._ctrl.syncNavigationBar('healthDetail', view.metricTitle);
    });
  },

  onUnload() {
    if (this._unsub) {
      this._unsub();
      this._unsub = null;
    }
  },

  onSelectDays(e) {
    const days = Number(e.currentTarget.dataset.days);
    this.setData({ selectedIndex: -1, tooltipText: '' });
    this._ctrl.setHistoryDays(days);
  },

  onStepDate(e) {
    const delta = Number(e.currentTarget.dataset.delta);
    this.setData({ selectedIndex: -1, tooltipText: '' });
    this._ctrl.stepHistoryDate(delta);
  },

  onSelectChartPoint(e) {
    const idx = Number(e.detail?.index);
    if (Number.isNaN(idx) || idx < 0) {
      this.setData({ selectedIndex: -1, tooltipText: '' });
      return;
    }
    const { chartType, chartData, t } = this.data;
    let text = '';
    if (chartType === 'steps') {
      const b = chartData?.buckets?.[idx];
      if (b) text = `${b.tooltipTitle} · ${b.steps}`;
    } else if (chartType === 'sleep1d') {
      const blk = chartData?.blocks?.[idx];
      if (blk) text = `${t[blk.stage] || blk.stage} · ${blk.durationMin}m (${blk.timeLabel})`;
    } else if (chartType === 'sleepMulti') {
      const b = chartData?.bars?.[idx];
      if (b) text = `${b.label} · ${b.totalLabel}`;
    } else if (chartType === 'hr1d') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.bpm} bpm`;
    } else if (chartType === 'hrMulti') {
      const r = chartData?.ranges?.[idx];
      if (r && r.hasValue) text = `${r.label} · ${r.minBpm}–${r.maxBpm} bpm`;
    } else if (chartType === 'spo2') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.value}%`;
    } else if (chartType === 'bp') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.systolic}/${pt.diastolic} mmHg`;
    } else if (chartType === 'temp') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.label}`;
    } else if (chartType === 'stress') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.score}`;
    } else if (chartType === 'hrv') {
      const pt = chartData?.points?.[idx];
      if (pt) text = `${pt.time} · ${pt.rmssdMs} ms`;
    }
    this.setData({ selectedIndex: idx, tooltipText: text });
  },

  onToggleMetricAuto(e) {
    if (!this.data.sdkMetric) return;
    this._ctrl.toggleAutoMeasure(this.data.sdkMetric, Boolean(e.detail.value), 30);
  },

  onOpenGoals() {
    wx.navigateTo({ url: '/pages/me-detail/index?section=goals' });
  },

  onGoToMeasure() {
    if (this.data.sdkMetric) {
      this._ctrl.selectMetric(this.data.sdkMetric);
    }
    this._ctrl.setCategorySubTab(1);
    wx.navigateBack({ fail: () => wx.reLaunch({ url: '/pages/device/index' }) });
  },
});
