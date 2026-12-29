import { WSSleepCalculator } from '../vendor/ws-ble-sdk/index.js';
import { formatTimeShort, formatDateTimeShort, formatDuration, sportLabel } from './display_labels.js';

/**
 * Pure health dashboard aggregation helpers for Mini Program (no SQLite).
 * Demonstrates WSSleepCalculator.aggregatePoints for discrete JW sleep points,
 * and builds all 8 V2 chart models + workout detail analytics.
 */

export function aggregateSleepSessions(directSleeps = [], sleepPoints = [], options = null) {
  const sessions = Array.isArray(directSleeps) ? [...directSleeps] : [];
  if (Array.isArray(sleepPoints) && sleepPoints.length > 0) {
    const calculated = WSSleepCalculator.aggregatePoints(sleepPoints, options);
    sessions.push(...calculated);
  }
  sessions.sort((a, b) => (b.sleepEndSec || 0) - (a.sleepEndSec || 0));
  return sessions;
}

export function startOfDaySec(tsSec) {
  const d = new Date(tsSec * 1000);
  return Math.floor(new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() / 1000);
}

export function formatShortDate(tsSec) {
  const d = new Date(tsSec * 1000);
  return `${d.getMonth() + 1}/${d.getDate()}`;
}

export function formatSleepMinutes(minutes) {
  const total = Math.max(0, Math.round(Number(minutes) || 0));
  const h = Math.floor(total / 60);
  const m = total % 60;
  return h > 0 ? `${h}h ${String(m).padStart(2, '0')}m` : `${m}m`;
}

/**
 * Computes [startSec, endSec] Unix seconds for (days, offset).
 * offset = 0 is current window; offset = -1 is previous day/week/month.
 */
export function timeWindowSec(days = 1, offset = 0, nowMs = Date.now()) {
  const now = new Date(nowMs);
  const endDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 0);
  const dCount = days <= 1 ? 1 : days;
  endDate.setDate(endDate.getDate() + offset * dCount);
  const endSec = Math.floor(endDate.getTime() / 1000);
  const startSec = endSec - dCount * 86400 + 1;
  return { startSec, endSec };
}

export function formatWindowLabel(days = 1, offset = 0, locale = 'zh', nowMs = Date.now()) {
  const en = locale === 'en';
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  if (days <= 1) {
    if (offset === 0) return en ? 'Today' : '今天';
    if (offset === -1) return en ? 'Yesterday' : '昨天';
    return formatShortDate(endSec);
  }
  return `${formatShortDate(startSec)}-${formatShortDate(endSec)}`;
}

/**
 * Produces at most maxLabels evenly spaced axis labels (including first & last)
 * so 7D / 30D X-axis dates never overlap.
 */
export function sparseAxisLabels(labels = [], maxLabels = 5) {
  if (!Array.isArray(labels) || labels.length === 0) return [];
  if (labels.length <= maxLabels) return [...labels];
  const count = Math.max(2, maxLabels);
  const indices = new Set();
  for (let i = 0; i < count; i++) {
    const idx = Math.round((i * (labels.length - 1)) / (count - 1));
    indices.add(idx);
  }
  return [...indices].sort((a, b) => a - b).map((idx) => labels[idx]);
}

function downsample(sorted, maxPoints) {
  if (sorted.length <= maxPoints) return sorted;
  const step = (sorted.length - 1) / (maxPoints - 1);
  const out = [];
  for (let i = 0; i < maxPoints; i++) {
    const idx = Math.min(sorted.length - 1, Math.round(i * step));
    out.push(sorted[idx]);
  }
  return out;
}

function inWindow(tsSec, startSec, endSec) {
  const t = Number(tsSec) || 0;
  return t >= startSec && t <= endSec;
}

// ==================== 1. Steps Chart ====================

export function buildStepChart(stepRecords = [], days = 1, offset = 0, goalSteps = 8000, nowMs = Date.now()) {
  const records = Array.isArray(stepRecords) ? stepRecords : [];
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);

  let totalSteps = 0;
  let totalCalories = 0;
  let totalDistance = 0;
  let buckets = [];

  if (days <= 1) {
    buckets = Array.from({ length: 8 }, (_, idx) => ({
      index: idx,
      label: `${String(idx * 3).padStart(2, '0')}h`,
      tooltipTitle: `${String(idx * 3).padStart(2, '0')}:00–${String((idx + 1) * 3).padStart(2, '0')}:00`,
      steps: 0,
      heightPct: 4,
      isPeak: false,
    }));
    for (const r of records) {
      const ts = Number(r.bucketStartSec) || 0;
      if (!inWindow(ts, startSec, endSec)) continue;
      const hour = Math.floor((ts - startSec) / 3600);
      const idx = Math.max(0, Math.min(7, Math.floor(hour / 3)));
      const st = Number(r.steps) || 0;
      buckets[idx].steps += st;
      totalSteps += st;
      totalCalories += Number(r.caloriesKcal) || 0;
      totalDistance += Number(r.distanceMeters) || 0;
    }
  } else {
    const count = days === 30 ? 30 : 7;
    const endDay = startOfDaySec(endSec);
    const firstDay = endDay - (count - 1) * 86400;
    buckets = Array.from({ length: count }, (_, i) => {
      const dayStart = firstDay + i * 86400;
      const shortLbl = formatShortDate(dayStart);
      return {
        index: i,
        dayStart,
        label: shortLbl,
        tooltipTitle: shortLbl,
        steps: 0,
        heightPct: 4,
        isPeak: false,
      };
    });
    for (const r of records) {
      const ts = Number(r.bucketStartSec) || 0;
      const idx = Math.floor((ts - firstDay) / 86400);
      if (idx >= 0 && idx < count) {
        const st = Number(r.steps) || 0;
        buckets[idx].steps += st;
        totalSteps += st;
        totalCalories += Number(r.caloriesKcal) || 0;
        totalDistance += Number(r.distanceMeters) || 0;
      }
    }
  }

  const maxVal = Math.max(1, ...buckets.map((b) => b.steps));
  for (const b of buckets) {
    b.heightPct = b.steps > 0 ? Math.max(10, Math.round((b.steps / maxVal) * 100)) : 4;
    b.isPeak = b.steps > 0 && b.steps === maxVal;
  }

  return {
    hasData: totalSteps > 0,
    totalSteps,
    totalCalories: Math.round(totalCalories),
    totalDistanceKm: (totalDistance / 1000).toFixed(2),
    goalSteps,
    goalPercent: goalSteps > 0 ? Math.min(999, Math.round((totalSteps / goalSteps) * 100)) : 0,
    buckets,
    xAxisLabels: sparseAxisLabels(buckets.map((b) => b.label), days <= 1 ? 8 : 5),
  };
}

/** Backwards-compatible helper */
export function buildStepBars(stepRecords = [], range = 'today', nowMs = Date.now()) {
  const days = range === '30d' ? 30 : range === '7d' ? 7 : 1;
  return buildStepChart(stepRecords, days, 0, 8000, nowMs);
}

// ==================== 2. Sleep Chart (1D Hypnogram + 7D/30D Stacked) ====================

export function buildSleepChart(sessions = [], days = 1, offset = 0, nowMs = Date.now()) {
  if (!Array.isArray(sessions) || sessions.length === 0) return null;
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = sessions.filter((s) => inWindow(s.sleepEndSec || s.sleepStartSec, startSec, endSec));
  const targetList = filtered.length > 0 ? filtered : (offset === 0 ? sessions : []);
  if (targetList.length === 0) return null;

  const latest = [...targetList].sort((a, b) => (b.sleepEndSec || 0) - (a.sleepEndSec || 0))[0];
  const deep = Number(latest.deepMinutes) || 0;
  const light = Number(latest.lightMinutes) || 0;
  const rem = Number(latest.remMinutes) || 0;
  const awake = Number(latest.awakeMinutes) || 0;
  const totalSpan = Math.max(1, deep + light + rem + awake);

  const rawStages = Array.isArray(latest.stages) && latest.stages.length > 0
    ? latest.stages
    : [
        ...(light > 0 ? [{ stage: 'light', durationMin: Math.round(light * 0.4) }] : []),
        ...(deep > 0 ? [{ stage: 'deep', durationMin: deep }] : []),
        ...(rem > 0 ? [{ stage: 'rem', durationMin: rem }] : []),
        ...(light > 0 ? [{ stage: 'light', durationMin: Math.max(1, light - Math.round(light * 0.4)) }] : []),
        ...(awake > 0 ? [{ stage: 'awake', durationMin: awake }] : []),
      ];

  const STAGE_ROW = { awake: 0, rem: 1, light: 2, deep: 3 };
  let cursorPct = 0;
  const blocks = rawStages.map((seg, idx) => {
    const durMin = seg.durationMin != null
      ? Number(seg.durationMin)
      : Math.max(1, Math.round(((seg.endSec || 0) - (seg.startSec || 0)) / 60));
    const widthPct = Math.max(3, Math.round((durMin / totalSpan) * 100));
    const leftPct = Math.min(97, cursorPct);
    cursorPct = Math.min(100, cursorPct + widthPct);
    const stage = seg.stage || 'light';
    const timeLabel = seg.startSec ? `${formatTimeShort(seg.startSec)}–${formatTimeShort(seg.endSec)}` : `${durMin}m`;
    return {
      index: idx,
      stage,
      rowIndex: STAGE_ROW[stage] ?? 2,
      leftPct,
      widthPct,
      durationMin: durMin,
      timeLabel,
    };
  });

  const totalMin = Number(latest.totalSleepMinutes) || (deep + light + rem);
  return {
    hasData: totalMin > 0 || blocks.length > 0,
    date: latest.date || formatShortDate(latest.sleepEndSec || Math.floor(nowMs / 1000)),
    startTime: formatTimeShort(latest.sleepStartSec),
    endTime: formatTimeShort(latest.sleepEndSec),
    timeRange: `${formatTimeShort(latest.sleepStartSec)} - ${formatTimeShort(latest.sleepEndSec)}`,
    totalMinutes: totalMin,
    totalLabel: formatSleepMinutes(totalMin),
    sessionCount: targetList.length,
    deepMinutes: deep,
    lightMinutes: light,
    remMinutes: rem,
    awakeMinutes: awake,
    deepPct: Math.round((deep / totalSpan) * 100),
    lightPct: Math.round((light / totalSpan) * 100),
    remPct: Math.round((rem / totalSpan) * 100),
    awakePct: Math.round((awake / totalSpan) * 100),
    blocks,
  };
}

export function buildSleepDailyBars(sessions = [], days = 7, offset = 0, nowMs = Date.now()) {
  if (!Array.isArray(sessions) || days <= 1) {
    return { hasData: false, bars: [], xAxisLabels: [], avgLabel: '--' };
  }
  const { endSec } = timeWindowSec(days, offset, nowMs);
  const count = days === 30 ? 30 : 7;
  const endDay = startOfDaySec(endSec);
  const firstDay = endDay - (count - 1) * 86400;

  const byDay = new Map();
  for (const s of sessions) {
    const dKey = startOfDaySec(s.sleepEndSec || s.sleepStartSec || 0);
    if (!byDay.has(dKey)) byDay.set(dKey, { total: 0, deep: 0, light: 0, rem: 0 });
    const acc = byDay.get(dKey);
    acc.total += Number(s.totalSleepMinutes) || ((Number(s.deepMinutes) || 0) + (Number(s.lightMinutes) || 0) + (Number(s.remMinutes) || 0));
    acc.deep += Number(s.deepMinutes) || 0;
    acc.light += Number(s.lightMinutes) || 0;
    acc.rem += Number(s.remMinutes) || 0;
  }

  const rawBars = Array.from({ length: count }, (_, i) => {
    const dayStart = firstDay + i * 86400;
    const item = byDay.get(dayStart) || { total: 0, deep: 0, light: 0, rem: 0 };
    return {
      index: i,
      label: formatShortDate(dayStart),
      totalMinutes: item.total,
      deepMinutes: item.deep,
      lightMinutes: item.light,
      remMinutes: item.rem,
      totalLabel: item.total > 0 ? formatSleepMinutes(item.total) : '--',
    };
  });

  const maxTotal = Math.max(1, ...rawBars.map((b) => b.totalMinutes));
  const nonZero = rawBars.filter((b) => b.totalMinutes > 0);
  const avgMin = nonZero.length > 0 ? Math.round(nonZero.reduce((a, b) => a + b.totalMinutes, 0) / nonZero.length) : 0;

  const bars = rawBars.map((b) => {
    const totalPct = b.totalMinutes > 0 ? Math.max(12, Math.round((b.totalMinutes / maxTotal) * 100)) : 4;
    const deepPctOfBar = b.totalMinutes > 0 ? Math.round((b.deepMinutes / b.totalMinutes) * 100) : 0;
    const remPctOfBar = b.totalMinutes > 0 ? Math.round((b.remMinutes / b.totalMinutes) * 100) : 0;
    return {
      ...b,
      totalPct,
      deepPctOfBar,
      remPctOfBar,
      lightPctOfBar: Math.max(0, 100 - deepPctOfBar - remPctOfBar),
    };
  });

  return {
    hasData: nonZero.length > 0,
    bars,
    xAxisLabels: sparseAxisLabels(bars.map((b) => b.label), 5),
    avgLabel: avgMin > 0 ? formatSleepMinutes(avgMin) : '--',
  };
}

// ==================== 3. Heart Rate Chart (1D Curve + 7D/30D Min-Max Range) ====================

export function buildHeartRateChart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 20) {
  if (!Array.isArray(records) || records.length === 0) return null;
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return null;

  const sorted = [...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0));
  const sampled = downsample(sorted, maxPoints);
  const bpms = sampled.map((r) => Number(r.bpm) || 0).filter((v) => v > 0);
  if (bpms.length === 0) return null;

  const minBpm = Math.min(...bpms);
  const maxBpm = Math.max(...bpms);
  const avgBpm = Math.round(bpms.reduce((a, b) => a + b, 0) / bpms.length);
  const span = Math.max(12, maxBpm - minBpm);

  const points = sampled.map((r, idx) => {
    const bpm = Number(r.bpm) || minBpm;
    const heightPct = Math.max(14, Math.min(96, Math.round(((bpm - minBpm) / span) * 76 + 16)));
    return {
      index: idx,
      bpm,
      time: formatTimeShort(r.timestampSec),
      heightPct,
      isPeak: bpm === maxBpm,
    };
  });

  return {
    hasData: true,
    latestBpm: bpms[bpms.length - 1],
    minBpm,
    maxBpm,
    avgBpm,
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

export function buildHeartRateDayRanges(records = [], days = 7, offset = 0, nowMs = Date.now()) {
  if (!Array.isArray(records) || days <= 1) {
    return { hasData: false, ranges: [], xAxisLabels: [], latestBpm: null };
  }
  const { endSec } = timeWindowSec(days, offset, nowMs);
  const count = days === 30 ? 30 : 7;
  const endDay = startOfDaySec(endSec);
  const firstDay = endDay - (count - 1) * 86400;

  const byDay = new Map();
  for (const r of records) {
    const bpm = Number(r.bpm) || 0;
    if (bpm <= 0) continue;
    const dKey = startOfDaySec(r.timestampSec || 0);
    if (!byDay.has(dKey)) byDay.set(dKey, []);
    byDay.get(dKey).push(bpm);
  }

  let globalMin = 999;
  let globalMax = 0;
  let latestBpm = null;
  const raw = Array.from({ length: count }, (_, i) => {
    const dayStart = firstDay + i * 86400;
    const list = byDay.get(dayStart) || [];
    if (list.length === 0) {
      return { index: i, label: formatShortDate(dayStart), minBpm: 0, maxBpm: 0, avgBpm: 0, hasValue: false };
    }
    const minBpm = Math.min(...list);
    const maxBpm = Math.max(...list);
    const avgBpm = Math.round(list.reduce((a, b) => a + b, 0) / list.length);
    if (minBpm < globalMin) globalMin = minBpm;
    if (maxBpm > globalMax) globalMax = maxBpm;
    latestBpm = avgBpm;
    return { index: i, label: formatShortDate(dayStart), minBpm, maxBpm, avgBpm, hasValue: true };
  });

  const hasData = raw.some((r) => r.hasValue);
  const scaleMin = hasData ? Math.max(40, globalMin - 8) : 50;
  const scaleMax = hasData ? Math.max(scaleMin + 20, globalMax + 8) : 140;
  const scaleSpan = scaleMax - scaleMin;

  const ranges = raw.map((r) => {
    if (!r.hasValue) {
      return { ...r, bottomPct: 0, heightPct: 0 };
    }
    const bottomPct = Math.max(4, Math.min(90, Math.round(((r.minBpm - scaleMin) / scaleSpan) * 100)));
    const topPct = Math.max(bottomPct + 8, Math.min(98, Math.round(((r.maxBpm - scaleMin) / scaleSpan) * 100)));
    return { ...r, bottomPct, heightPct: topPct - bottomPct };
  });

  return {
    hasData,
    latestBpm,
    ranges,
    xAxisLabels: sparseAxisLabels(ranges.map((r) => r.label), 5),
  };
}

/** Backwards-compatible helper */
export function buildHeartRateTrend(records = [], maxPoints = 16) {
  if (!Array.isArray(records) || records.length === 0) return null;
  const sorted = [...records].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0));
  const sampled = downsample(sorted, maxPoints);
  const bpms = sampled.map((r) => Number(r.bpm) || 0).filter((v) => v > 0);
  if (bpms.length === 0) return null;
  const minBpm = Math.min(...bpms);
  const maxBpm = Math.max(...bpms);
  const avgBpm = Math.round(bpms.reduce((a, b) => a + b, 0) / bpms.length);
  const span = Math.max(10, maxBpm - minBpm);
  return {
    latestBpm: bpms[bpms.length - 1],
    minBpm,
    maxBpm,
    avgBpm,
    points: sampled.map((r, idx) => {
      const bpm = Number(r.bpm) || minBpm;
      return {
        index: idx,
        bpm,
        time: formatTimeShort(r.timestampSec),
        heightPct: Math.max(15, Math.min(100, Math.round(((bpm - minBpm) / span) * 75 + 20))),
        isPeak: bpm === maxBpm,
      };
    }),
  };
}

// ==================== 4. SpO2 Chart (90%-100% Focused) ====================

export function buildSpo2Chart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 18) {
  if (!Array.isArray(records) || records.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };

  const sorted = downsample([...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0)), maxPoints);
  const points = sorted.map((r, idx) => {
    const val = Number(r.spo2Percent ?? r.percent) || 0;
    const clamped = Math.max(90, Math.min(100, val));
    const bottomPct = Math.round(((clamped - 90) / 10) * 80 + 10);
    return {
      index: idx,
      value: val,
      time: days <= 1 ? formatTimeShort(r.timestampSec) : formatShortDate(r.timestampSec),
      bottomPct,
    };
  });
  const vals = points.map((p) => p.value).filter((v) => v > 0);
  const latest = vals[vals.length - 1];
  return {
    hasData: vals.length > 0,
    latest,
    latestText: latest != null ? `${latest}%` : '--',
    min: vals.length > 0 ? Math.min(...vals) : null,
    max: vals.length > 0 ? Math.max(...vals) : null,
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

// ==================== 5. Blood Pressure Dumbbell Chart ====================

export function buildBloodPressureChart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 14) {
  if (!Array.isArray(records) || records.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };

  const sorted = downsample([...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0)), maxPoints);
  const points = sorted.map((r, idx) => {
    const sys = Number(r.systolicMmHg ?? r.systolic) || 0;
    const dia = Number(r.diastolicMmHg ?? r.diastolic) || 0;
    const bottomPct = Math.max(4, Math.min(84, Math.round(((dia - 50) / 130) * 100)));
    const topPct = Math.max(bottomPct + 10, Math.min(96, Math.round(((sys - 50) / 130) * 100)));
    return {
      index: idx,
      systolic: sys,
      diastolic: dia,
      time: days <= 1 ? formatTimeShort(r.timestampSec) : formatShortDate(r.timestampSec),
      bottomPct,
      heightPct: topPct - bottomPct,
    };
  });
  const last = points[points.length - 1];
  return {
    hasData: points.length > 0,
    latestText: last ? `${last.systolic}/${last.diastolic}` : '--',
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

// ==================== 6. Temperature Chart (36.5°C Baseline) ====================

export function buildTemperatureChart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 18) {
  if (!Array.isArray(records) || records.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };

  const sorted = downsample([...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0)), maxPoints);
  const points = sorted.map((r, idx) => {
    const c = Number(r.bodyCelsius ?? r.temperatureCelsius ?? r.celsius) || 36.5;
    const clamped = Math.max(35.0, Math.min(39.0, c));
    const bottomPct = Math.round(((clamped - 35.0) / 4.0) * 84 + 8);
    return {
      index: idx,
      celsius: Number(c.toFixed(1)),
      label: `${c.toFixed(1)}°C`,
      time: days <= 1 ? formatTimeShort(r.timestampSec) : formatShortDate(r.timestampSec),
      bottomPct,
    };
  });
  const last = points[points.length - 1];
  return {
    hasData: points.length > 0,
    latestText: last ? `${last.celsius.toFixed(1)}°C` : '--',
    baselinePct: Math.round(((36.5 - 35.0) / 4.0) * 84 + 8),
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

// ==================== 7. Stress 4-Zone Chart ====================

export function buildStressChart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 18) {
  if (!Array.isArray(records) || records.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };

  const sorted = downsample([...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0)), maxPoints);
  const points = sorted.map((r, idx) => {
    const score = Math.max(0, Math.min(100, Number(r.stressScore ?? r.score ?? r.stress) || 0));
    const zone = score < 30 ? 'relaxed' : score < 60 ? 'normal' : score < 80 ? 'medium' : 'high';
    return {
      index: idx,
      score,
      zone,
      time: days <= 1 ? formatTimeShort(r.timestampSec) : formatShortDate(r.timestampSec),
      heightPct: Math.max(10, score),
    };
  });
  const last = points[points.length - 1];
  const avg = Math.round(points.reduce((a, b) => a + b.score, 0) / points.length);
  return {
    hasData: points.length > 0,
    latestText: last ? String(last.score) : '--',
    avg,
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

// ==================== 8. HRV Recovery Chart ====================

export function buildHrvChart(records = [], days = 1, offset = 0, nowMs = Date.now(), maxPoints = 18) {
  if (!Array.isArray(records) || records.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };
  const { startSec, endSec } = timeWindowSec(days, offset, nowMs);
  const filtered = records.filter((r) => inWindow(r.timestampSec, startSec, endSec));
  if (filtered.length === 0) return { hasData: false, latestText: '--', points: [], xAxisLabels: [] };

  const sorted = downsample([...filtered].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0)), maxPoints);
  const maxVal = Math.max(80, ...sorted.map((r) => Number(r.rmssdMs ?? r.hrvMs ?? r.value) || 0));
  const points = sorted.map((r, idx) => {
    const val = Number(r.rmssdMs ?? r.hrvMs ?? r.value) || 0;
    return {
      index: idx,
      rmssdMs: val,
      time: days <= 1 ? formatTimeShort(r.timestampSec) : formatShortDate(r.timestampSec),
      heightPct: Math.max(12, Math.min(100, Math.round((val / maxVal) * 100))),
    };
  });
  const last = points[points.length - 1];
  return {
    hasData: points.length > 0,
    latestText: last ? `${last.rmssdMs} ms` : '--',
    points,
    xAxisLabels: sparseAxisLabels(points.map((p) => p.time), 5),
  };
}

// ==================== Latest Vitals Summary ====================

export function buildLatestVitals(bundle = {}) {
  const latestBy = (list) => {
    if (!Array.isArray(list) || list.length === 0) return null;
    return [...list].sort((a, b) => (b.timestampSec || 0) - (a.timestampSec || 0))[0];
  };
  const spo2 = latestBy(bundle.spo2s);
  const spo2Val = spo2 ? (spo2.spo2Percent ?? spo2.percent) : null;
  const bp = latestBy(bundle.bloodPressures);
  const sysVal = bp ? (bp.systolicMmHg ?? bp.systolic) : null;
  const diaVal = bp ? (bp.diastolicMmHg ?? bp.diastolic) : null;
  const hrv = latestBy(bundle.hrvs);
  const hrvVal = hrv ? (hrv.rmssdMs ?? hrv.hrvMs ?? hrv.value) : null;
  const pressure = latestBy(bundle.pressures);
  const pressureVal = pressure ? (pressure.stressScore ?? pressure.score ?? pressure.stress) : null;
  const temp = latestBy(bundle.temperatures);
  const tempVal = temp ? (temp.bodyCelsius ?? temp.temperatureCelsius ?? temp.celsius) : null;

  return {
    spo2: spo2Val != null ? `${spo2Val}%` : '—',
    spo2Time: spo2Val != null && spo2?.timestampSec ? formatTimeShort(spo2.timestampSec) : '',
    bp: sysVal != null && diaVal != null ? `${sysVal}/${diaVal}` : '—',
    bpTime: sysVal != null && bp?.timestampSec ? formatTimeShort(bp.timestampSec) : '',
    hrv: hrvVal != null ? `${hrvVal} ms` : '—',
    hrvTime: hrvVal != null && hrv?.timestampSec ? formatTimeShort(hrv.timestampSec) : '',
    pressure: pressureVal != null ? `${pressureVal}` : '—',
    pressureTime: pressureVal != null && pressure?.timestampSec ? formatTimeShort(pressure.timestampSec) : '',
    temperature: typeof tempVal === 'number' ? `${tempVal.toFixed(1)}°C` : '—',
  };
}

// ==================== Workout Detail & 5-Zone HR ====================

export function computeHrZones(samples = [], avgHr = 0) {
  const valid = (Array.isArray(samples) ? samples : []).filter((v) => v > 0);
  if (valid.length === 0) {
    if (!avgHr || avgHr <= 0) return [0, 0, 0, 0, 0];
    if (avgHr < 110) return [45, 45, 10, 0, 0];
    if (avgHr < 135) return [15, 45, 32, 8, 0];
    return [8, 22, 46, 19, 5];
  }
  const counts = [0, 0, 0, 0, 0];
  for (const bpm of valid) {
    if (bpm < 110) counts[0]++;
    else if (bpm < 130) counts[1]++;
    else if (bpm < 150) counts[2]++;
    else if (bpm < 168) counts[3]++;
    else counts[4]++;
  }
  const total = Math.max(1, valid.length);
  return counts.map((c) => Math.round((c * 100) / total));
}

export function buildWorkoutDetail(record, deviceName = '', locale = 'zh') {
  if (!record) return null;
  const en = locale === 'en';
  const durationSec = (record.sportsTimeSec > 0 ? record.sportsTimeSec : null)
    ?? (record.totalTimeSec > 0 ? record.totalTimeSec : null)
    ?? (record.durationSec > 0 ? record.durationSec : null)
    ?? Math.max(0, (record.endTimeSec || 0) - (record.startTimeSec || 0));
  const distMeters = Number(record.distanceMeters) || 0;
  const calories = Math.round(Number(record.caloriesKcal) || 0);
  const paceText = distMeters > 0 && durationSec > 0
    ? (() => {
        const secPerKm = Math.round(durationSec / (distMeters / 1000));
        return `${Math.floor(secPerKm / 60)}'${String(secPerKm % 60).padStart(2, '0')}"`;
      })()
    : '--';

  const rawSamples = (Array.isArray(record.recordList) ? record.recordList : [])
    .map((item) => Number(item.heartRateBpm ?? item.bpm) || 0)
    .filter((v) => v > 0);
  const avgHr = Number(record.avgHeartRateBpm) || (rawSamples.length > 0 ? Math.round(rawSamples.reduce((a, b) => a + b, 0) / rawSamples.length) : 0);
  const maxHr = Number(record.maxHeartRateBpm) || (rawSamples.length > 0 ? Math.max(...rawSamples) : avgHr);
  const minHr = rawSamples.length > 0 ? Math.min(...rawSamples) : avgHr;
  const sampledHr = downsample(rawSamples, 24);
  const span = Math.max(12, maxHr - minHr);
  const hrCurve = sampledHr.map((bpm, idx) => ({
    index: idx,
    bpm,
    heightPct: Math.max(16, Math.min(96, Math.round(((bpm - minHr) / span) * 76 + 16))),
    isPeak: bpm === maxHr,
  }));

  const zonePcts = computeHrZones(rawSamples, avgHr);
  const zoneDefs = [
    { key: 'warmup', label: en ? 'Warm-up' : '热身放松', color: '#38BDF8', pct: zonePcts[0] },
    { key: 'fatBurn', label: en ? 'Fat Burn' : '燃脂区间', color: '#10B981', pct: zonePcts[1] },
    { key: 'aerobic', label: en ? 'Aerobic' : '有氧耐力', color: '#F59E0B', pct: zonePcts[2] },
    { key: 'anaerobic', label: en ? 'Anaerobic' : '无氧强化', color: '#F97316', pct: zonePcts[3] },
    { key: 'peak', label: en ? 'Peak' : '极限冲刺', color: '#F43F5E', pct: zonePcts[4] },
  ];

  return {
    sportId: record.sportId || String(record.startTimeSec || 0),
    sportName: sportLabel(record.sportType, locale),
    deviceName,
    startTimeText: formatDateTimeShort(record.startTimeSec),
    durationText: formatDuration(durationSec),
    distanceKm: (distMeters / 1000).toFixed(2),
    caloriesText: String(calories),
    paceText,
    avgHr,
    maxHr,
    hrCurve,
    hrZones: zoneDefs,
    stepsText: String(Number(record.steps) || 0),
    cadenceText: record.avgCadenceSpm > 0 ? `${Math.round(record.avgCadenceSpm)} spm` : '--',
    strideText: record.avgStrideMeters > 0 ? `${Number(record.avgStrideMeters).toFixed(2)} m` : '--',
    speedText: record.avgSpeedMps > 0 ? `${Number(record.avgSpeedMps).toFixed(2)} m/s` : '--',
  };
}
