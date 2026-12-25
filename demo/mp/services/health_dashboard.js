import { WSSleepCalculator } from '../vendor/ws-ble-sdk/index.js';
import { formatTimeShort } from './display_labels.js';

/**
 * Pure health dashboard aggregation helpers for Mini Program (no SQLite).
 * Demonstrates WSSleepCalculator.aggregatePoints for discrete JW sleep points.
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

export function buildStepBars(stepRecords = [], range = 'today', nowMs = Date.now()) {
  const records = Array.isArray(stepRecords) ? stepRecords : [];
  if (range === 'today') {
    const now = new Date(nowMs);
    const startOfDay = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime() / 1000;
    const buckets = Array.from({ length: 8 }, (_, idx) => ({
      label: `${String(idx * 3).padStart(2, '0')}h`,
      steps: 0,
      heightPct: 4,
      isPeak: false,
    }));
    let total = 0;
    let calories = 0;
    let distance = 0;
    for (const r of records) {
      const ts = Number(r.bucketStartSec) || 0;
      if (ts >= startOfDay && ts < startOfDay + 86400) {
        const hour = Math.floor((ts - startOfDay) / 3600);
        const idx = Math.max(0, Math.min(7, Math.floor(hour / 3)));
        const st = Number(r.steps) || 0;
        buckets[idx].steps += st;
        total += st;
        calories += Number(r.caloriesKcal) || 0;
        distance += Number(r.distanceMeters) || 0;
      }
    }
    const maxVal = Math.max(1, ...buckets.map((b) => b.steps));
    for (const b of buckets) {
      b.heightPct = b.steps > 0 ? Math.max(12, Math.round((b.steps / maxVal) * 100)) : 4;
      b.isPeak = b.steps > 0 && b.steps === maxVal;
    }
    return { totalSteps: total, totalCalories: Math.round(calories), totalDistanceKm: (distance / 1000).toFixed(2), buckets };
  }

  const days = range === '30d' ? 30 : 7;
  const now = new Date(nowMs);
  const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime() / 1000;
  const buckets = Array.from({ length: days }, (_, i) => {
    const dayStart = todayStart - (days - 1 - i) * 86400;
    const d = new Date(dayStart * 1000);
    return {
      dayStart,
      label: days === 7 ? `${d.getMonth() + 1}/${d.getDate()}` : (i % 5 === 0 || i === days - 1 ? `${d.getDate()}` : ''),
      steps: 0,
      heightPct: 4,
      isPeak: false,
    };
  });
  let total = 0;
  let calories = 0;
  let distance = 0;
  for (const r of records) {
    const ts = Number(r.bucketStartSec) || 0;
    const idx = Math.floor((ts - buckets[0].dayStart) / 86400);
    if (idx >= 0 && idx < days) {
      const st = Number(r.steps) || 0;
      buckets[idx].steps += st;
      total += st;
      calories += Number(r.caloriesKcal) || 0;
      distance += Number(r.distanceMeters) || 0;
    }
  }
  const maxVal = Math.max(1, ...buckets.map((b) => b.steps));
  for (const b of buckets) {
    b.heightPct = b.steps > 0 ? Math.max(12, Math.round((b.steps / maxVal) * 100)) : 4;
    b.isPeak = b.steps > 0 && b.steps === maxVal;
  }
  return { totalSteps: total, totalCalories: Math.round(calories), totalDistanceKm: (distance / 1000).toFixed(2), buckets };
}

export function buildSleepChart(sessions = []) {
  if (!Array.isArray(sessions) || sessions.length === 0) {
    return null;
  }
  const latest = sessions[0];
  const deep = Number(latest.deepMinutes) || 0;
  const light = Number(latest.lightMinutes) || 0;
  const rem = Number(latest.remMinutes) || 0;
  const awake = Number(latest.awakeMinutes) || 0;
  const totalSpan = Math.max(1, deep + light + rem + awake);

  const stages = Array.isArray(latest.stages) && latest.stages.length > 0
    ? latest.stages
    : [
        ...(deep > 0 ? [{ stage: 'deep', durationMin: deep }] : []),
        ...(light > 0 ? [{ stage: 'light', durationMin: light }] : []),
        ...(rem > 0 ? [{ stage: 'rem', durationMin: rem }] : []),
        ...(awake > 0 ? [{ stage: 'awake', durationMin: awake }] : []),
      ];

  const blocks = stages.map((seg) => {
    const durMin = seg.durationMin != null
      ? seg.durationMin
      : Math.max(1, Math.round(((seg.endSec || 0) - (seg.startSec || 0)) / 60));
    const widthPct = Math.max(3, Math.round((durMin / totalSpan) * 100));
    return { stage: seg.stage || 'light', widthPct, durationMin: durMin };
  });

  const totalMin = Number(latest.totalSleepMinutes) || (deep + light + rem);
  const hours = Math.floor(totalMin / 60);
  const mins = totalMin % 60;

  return {
    date: latest.date || '—',
    timeRange: `${formatTimeShort(latest.sleepStartSec)} - ${formatTimeShort(latest.sleepEndSec)}`,
    totalLabel: `${hours}h ${mins}m`,
    sessionCount: sessions.length,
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

export function buildHeartRateTrend(records = [], maxPoints = 16) {
  if (!Array.isArray(records) || records.length === 0) return null;
  const sorted = [...records].sort((a, b) => (a.timestampSec || 0) - (b.timestampSec || 0));
  const step = Math.max(1, Math.ceil(sorted.length / maxPoints));
  const sampled = sorted.filter((_, idx) => idx % step === 0 || idx === sorted.length - 1).slice(-maxPoints);
  const bpms = sampled.map((r) => Number(r.bpm) || 0).filter((v) => v > 0);
  if (bpms.length === 0) return null;
  const minBpm = Math.min(...bpms);
  const maxBpm = Math.max(...bpms);
  const avgBpm = Math.round(bpms.reduce((a, b) => a + b, 0) / bpms.length);
  const span = Math.max(10, maxBpm - minBpm);

  const points = sampled.map((r) => {
    const bpm = Number(r.bpm) || minBpm;
    const heightPct = Math.max(15, Math.min(100, Math.round(((bpm - minBpm) / span) * 75 + 20)));
    return {
      bpm,
      time: formatTimeShort(r.timestampSec),
      heightPct,
      isPeak: bpm === maxBpm,
    };
  });

  return {
    latestBpm: bpms[bpms.length - 1],
    minBpm,
    maxBpm,
    avgBpm,
    points,
  };
}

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
