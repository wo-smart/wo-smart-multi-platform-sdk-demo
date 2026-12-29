function rrect(ctx, x, y, w, h, r) {
  if (w <= 0 || h <= 0) return;
  const rad = Math.min(r, w / 2, h / 2);
  ctx.beginPath();
  ctx.moveTo(x + rad, y);
  ctx.lineTo(x + w - rad, y);
  ctx.quadraticCurveTo(x + w, y, x + w, y + rad);
  ctx.lineTo(x + w, y + h - rad);
  ctx.quadraticCurveTo(x + w, y + h, x + w - rad, y + h);
  ctx.lineTo(x + rad, y + h);
  ctx.quadraticCurveTo(x, y + h, x, y + h - rad);
  ctx.lineTo(x, y + rad);
  ctx.quadraticCurveTo(x, y, x + rad, y);
  ctx.closePath();
}

function drawGrid(ctx, padL, padT, plotW, plotH, color, rows = 3) {
  ctx.save();
  ctx.strokeStyle = color;
  ctx.lineWidth = 1;
  ctx.setLineDash([3, 4]);
  for (let i = 0; i < rows; i++) {
    const y = padT + (plotH * i) / (rows - 1);
    ctx.beginPath();
    ctx.moveTo(padL, y);
    ctx.lineTo(padL + plotW, y);
    ctx.stroke();
  }
  ctx.restore();
}

function drawCrosshair(ctx, x, padT, plotH, color) {
  ctx.save();
  ctx.strokeStyle = color;
  ctx.lineWidth = 1;
  ctx.setLineDash([3, 3]);
  ctx.beginPath();
  ctx.moveTo(x, padT);
  ctx.lineTo(x, padT + plotH);
  ctx.stroke();
  ctx.restore();
}

function drawSmoothAreaLine(ctx, pts, baselineY, strokeColor, fillTop, fillBottom) {
  if (pts.length === 0) return;
  if (pts.length === 1) {
    ctx.save();
    ctx.fillStyle = strokeColor;
    ctx.beginPath();
    ctx.arc(pts[0].x, pts[0].y, 4, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
    return;
  }

  // Area gradient
  ctx.save();
  const grad = ctx.createLinearGradient(0, 0, 0, baselineY);
  grad.addColorStop(0, fillTop);
  grad.addColorStop(1, fillBottom);
  ctx.beginPath();
  ctx.moveTo(pts[0].x, baselineY);
  ctx.lineTo(pts[0].x, pts[0].y);
  for (let i = 1; i < pts.length; i++) {
    const prev = pts[i - 1];
    const cur = pts[i];
    const midX = (prev.x + cur.x) / 2;
    ctx.bezierCurveTo(midX, prev.y, midX, cur.y, cur.x, cur.y);
  }
  ctx.lineTo(pts[pts.length - 1].x, baselineY);
  ctx.closePath();
  ctx.fillStyle = grad;
  ctx.fill();
  ctx.restore();

  // Smooth curve
  ctx.save();
  ctx.strokeStyle = strokeColor;
  ctx.lineWidth = 2.2;
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.beginPath();
  ctx.moveTo(pts[0].x, pts[0].y);
  for (let i = 1; i < pts.length; i++) {
    const prev = pts[i - 1];
    const cur = pts[i];
    const midX = (prev.x + cur.x) / 2;
    ctx.bezierCurveTo(midX, prev.y, midX, cur.y, cur.x, cur.y);
  }
  ctx.stroke();
  ctx.restore();
}

function drawDot(ctx, x, y, r, fill, stroke) {
  ctx.save();
  ctx.beginPath();
  ctx.arc(x, y, r, 0, Math.PI * 2);
  ctx.fillStyle = fill;
  ctx.fill();
  if (stroke) {
    ctx.lineWidth = 2;
    ctx.strokeStyle = stroke;
    ctx.stroke();
  }
  ctx.restore();
}

Component({
  properties: {
    type: { type: String, value: 'steps' },
    chartData: { type: Object, value: null },
    theme: { type: String, value: 'light' },
    locale: { type: String, value: 'zh' },
    selectedIndex: { type: Number, value: -1 },
    heightRpx: { type: Number, value: 220 },
  },

  observers: {
    'type, chartData, theme, locale, selectedIndex': function () {
      this._scheduleDraw();
    },
  },

  lifetimes: {
    ready() {
      this._initCanvas();
    },
    detached() {
      this._canvas = null;
      this._ctx = null;
    },
  },

  methods: {
    _initCanvas() {
      const q = wx.createSelectorQuery().in(this);
      q.select('#wsCanvas')
        .fields({ node: true, size: true, rect: true })
        .exec((res) => {
          const item = res && res[0];
          if (!item || !item.node) return;
          const dpr = (wx.getWindowInfo ? wx.getWindowInfo().pixelRatio : wx.getSystemInfoSync().pixelRatio) || 2;
          const canvas = item.node;
          canvas.width = Math.max(1, Math.round(item.width * dpr));
          canvas.height = Math.max(1, Math.round(item.height * dpr));
          const ctx = canvas.getContext('2d');
          ctx.scale(dpr, dpr);
          this._canvas = canvas;
          this._ctx = ctx;
          this._width = item.width;
          this._height = item.height;
          this._left = item.left || 0;
          this._draw();
        });
    },

    _scheduleDraw() {
      if (!this._ctx) {
        this._initCanvas();
        return;
      }
      this._draw();
    },

    onTouch(e) {
      const touch = (e.touches && e.touches[0]) || (e.changedTouches && e.changedTouches[0]);
      if (!touch || !this._width) return;
      const x = typeof touch.x === 'number' ? touch.x : (touch.clientX - (this._left || 0));
      const idx = this._hitIndex(x);
      if (idx >= 0) {
        this.triggerEvent('select', { index: idx });
      }
    },

    onTouchEnd() {
      this.triggerEvent('select', { index: -1 });
    },

    _hitIndex(x) {
      const data = this.properties.chartData;
      const type = this.properties.type;
      if (!data) return -1;
      const padL = type === 'sleep1d' ? 42 : 8;
      const padR = 8;
      const plotW = Math.max(1, this._width - padL - padR);
      const ratio = Math.max(0, Math.min(0.9999, (x - padL) / plotW));

      if (type === 'steps') {
        const n = (data.buckets || []).length;
        return n > 0 ? Math.floor(ratio * n) : -1;
      }
      if (type === 'sleep1d') {
        const blocks = data.blocks || [];
        const pct = ratio * 100;
        let best = -1;
        let bestDist = 999;
        for (let i = 0; i < blocks.length; i++) {
          const b = blocks[i];
          const mid = (b.leftPct || 0) + (b.widthPct || 0) / 2;
          if (pct >= (b.leftPct || 0) && pct <= (b.leftPct || 0) + (b.widthPct || 0)) return i;
          const dist = Math.abs(pct - mid);
          if (dist < bestDist) {
            bestDist = dist;
            best = i;
          }
        }
        return best;
      }
      if (type === 'sleepMulti') {
        const n = (data.bars || []).length;
        return n > 0 ? Math.floor(ratio * n) : -1;
      }
      if (type === 'hr1d') {
        const n = (data.points || []).length;
        return n > 0 ? Math.round(ratio * Math.max(0, n - 1)) : -1;
      }
      if (type === 'hrMulti') {
        const n = (data.ranges || []).length;
        return n > 0 ? Math.floor(ratio * n) : -1;
      }
      if (type === 'workoutHr') {
        const n = (data.hrCurve || []).length;
        return n > 0 ? Math.round(ratio * Math.max(0, n - 1)) : -1;
      }
      const pts = data.points || [];
      if (pts.length === 0) return -1;
      if (type === 'spo2' || type === 'temp') {
        return Math.round(ratio * Math.max(0, pts.length - 1));
      }
      return Math.floor(ratio * pts.length);
    },

    _draw() {
      const ctx = this._ctx;
      const w = this._width;
      const h = this._height;
      const data = this.properties.chartData;
      const type = this.properties.type;
      const dark = this.properties.theme === 'dark';
      const sel = this.properties.selectedIndex;
      if (!ctx || !w || !h) return;

      ctx.clearRect(0, 0, w, h);
      if (!data) return;

      const gridColor = dark ? 'rgba(148, 163, 184, 0.16)' : 'rgba(15, 23, 42, 0.08)';
      const textColor = dark ? '#94A3B8' : '#64748B';
      const cardBg = dark ? '#131C31' : '#FFFFFF';
      const laneBg = dark ? 'rgba(255, 255, 255, 0.05)' : 'rgba(15, 23, 42, 0.04)';
      const padL = type === 'sleep1d' ? 42 : 8;
      const padR = 8;
      const padT = 10;
      const padB = 8;
      const plotW = Math.max(1, w - padL - padR);
      const plotH = Math.max(1, h - padT - padB);

      if (type === 'steps') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const buckets = data.buckets || [];
        if (buckets.length === 0) return;
        const stepW = plotW / buckets.length;
        const barW = Math.max(3, Math.min(20, stepW * 0.62));
        buckets.forEach((b, i) => {
          const frac = Math.max(0.03, (b.heightPct || 0) / 100);
          const bh = b.steps > 0 ? Math.max(4, plotH * frac) : 3;
          const x = padL + i * stepW + (stepW - barW) / 2;
          const y = padT + plotH - bh;
          const active = i === sel || (sel < 0 && b.isPeak);
          if (active) {
            const g = ctx.createLinearGradient(0, y, 0, padT + plotH);
            g.addColorStop(0, '#3B82F6');
            g.addColorStop(1, '#2563EB');
            ctx.fillStyle = g;
          } else {
            ctx.fillStyle = b.steps > 0
              ? (dark ? 'rgba(59, 130, 246, 0.42)' : 'rgba(37, 99, 235, 0.28)')
              : (dark ? 'rgba(148, 163, 184, 0.14)' : 'rgba(15, 23, 42, 0.07)');
          }
          rrect(ctx, x, y, barW, bh, Math.min(5, barW / 2));
          ctx.fill();
          if (i === sel) {
            drawCrosshair(ctx, x + barW / 2, padT, plotH, 'rgba(37, 99, 235, 0.5)');
          }
        });
        return;
      }

      if (type === 'sleep1d') {
        const blocks = data.blocks || [];
        const en = this.properties.locale === 'en';
        const lanes = [
          { key: 'awake', label: en ? 'Awake' : '清醒', color: '#F59E0B' },
          { key: 'rem', label: 'REM', color: '#A855F7' },
          { key: 'light', label: en ? 'Light' : '浅睡', color: '#38BDF8' },
          { key: 'deep', label: en ? 'Deep' : '深睡', color: '#4F46E5' },
        ];
        const rowH = plotH / lanes.length;
        const barH = Math.max(10, rowH * 0.56);
        ctx.font = '10px -apple-system, sans-serif';
        ctx.textBaseline = 'middle';
        lanes.forEach((lane, idx) => {
          const cy = padT + idx * rowH + rowH / 2;
          ctx.fillStyle = textColor;
          ctx.fillText(lane.label, 2, cy);
          ctx.fillStyle = laneBg;
          rrect(ctx, padL, cy - barH / 2, plotW, barH, 4);
          ctx.fill();
        });
        const laneIndex = { awake: 0, rem: 1, light: 2, deep: 3 };
        blocks.forEach((b, i) => {
          const li = laneIndex[b.stage];
          if (li == null) return;
          const cy = padT + li * rowH + rowH / 2;
          const bx = padL + ((b.leftPct || 0) / 100) * plotW;
          const bw = Math.max(3, ((b.widthPct || 0) / 100) * plotW);
          ctx.fillStyle = lanes[li].color;
          ctx.globalAlpha = sel >= 0 && sel !== i ? 0.55 : 1;
          rrect(ctx, bx, cy - barH / 2, bw, barH, 4);
          ctx.fill();
          ctx.globalAlpha = 1;
          if (i === sel) {
            drawCrosshair(ctx, bx + bw / 2, padT, plotH, 'rgba(124, 58, 237, 0.55)');
          }
        });
        return;
      }

      if (type === 'sleepMulti') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const bars = data.bars || [];
        if (bars.length === 0) return;
        const stepW = plotW / bars.length;
        const barW = Math.max(3, Math.min(18, stepW * 0.6));
        bars.forEach((b, i) => {
          const totalH = b.totalMinutes > 0 ? Math.max(6, plotH * ((b.totalPct || 0) / 100)) : 3;
          const x = padL + i * stepW + (stepW - barW) / 2;
          if (b.totalMinutes <= 0) {
            ctx.fillStyle = dark ? 'rgba(148, 163, 184, 0.14)' : 'rgba(15, 23, 42, 0.07)';
            rrect(ctx, x, padT + plotH - 3, barW, 3, 2);
            ctx.fill();
            return;
          }
          ctx.globalAlpha = sel >= 0 && sel !== i ? 0.5 : 1;
          let curY = padT + plotH;
          const segs = [
            { pct: b.deepPctOfBar || 0, color: '#4F46E5' },
            { pct: b.lightPctOfBar || 0, color: '#38BDF8' },
            { pct: b.remPctOfBar || 0, color: '#A855F7' },
          ];
          segs.forEach((s) => {
            const sh = (totalH * s.pct) / 100;
            if (sh <= 0.5) return;
            curY -= sh;
            ctx.fillStyle = s.color;
            rrect(ctx, x, curY, barW, sh, 2);
            ctx.fill();
          });
          ctx.globalAlpha = 1;
          if (i === sel) {
            drawCrosshair(ctx, x + barW / 2, padT, plotH, 'rgba(124, 58, 237, 0.55)');
          }
        });
        return;
      }

      if (type === 'hr1d' || type === 'workoutHr') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const raw = type === 'workoutHr' ? (data.hrCurve || []) : (data.points || []);
        if (raw.length === 0) return;
        const bpms = raw.map((p) => Number(p.bpm) || 0);
        const minV = Math.max(40, Math.min(...bpms) - 6);
        const maxV = Math.max(minV + 20, Math.max(...bpms) + 6);
        const pts = raw.map((p, i) => {
          const x = raw.length === 1 ? padL + plotW / 2 : padL + (i / (raw.length - 1)) * plotW;
          const norm = ((Number(p.bpm) || minV) - minV) / (maxV - minV);
          const y = padT + plotH - norm * plotH;
          return { x, y, peak: Boolean(p.isPeak) };
        });
        drawSmoothAreaLine(ctx, pts, padT + plotH, '#F43F5E', 'rgba(244, 63, 94, 0.28)', 'rgba(244, 63, 94, 0.0)');
        pts.forEach((p, i) => {
          if (i === sel) {
            drawCrosshair(ctx, p.x, padT, plotH, 'rgba(244, 63, 94, 0.55)');
            drawDot(ctx, p.x, p.y, 5, '#F43F5E', cardBg);
          } else if (p.peak && sel < 0) {
            drawDot(ctx, p.x, p.y, 4, '#F43F5E', cardBg);
          }
        });
        return;
      }

      if (type === 'hrMulti') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const ranges = data.ranges || [];
        if (ranges.length === 0) return;
        const stepW = plotW / ranges.length;
        const barW = Math.max(3, Math.min(12, stepW * 0.45));
        ranges.forEach((r, i) => {
          if (!r.hasValue) return;
          const x = padL + i * stepW + (stepW - barW) / 2;
          const bottomY = padT + plotH - ((r.bottomPct || 0) / 100) * plotH;
          const bh = Math.max(6, ((r.heightPct || 10) / 100) * plotH);
          const topY = Math.max(padT, bottomY - bh);
          const g = ctx.createLinearGradient(0, topY, 0, bottomY);
          g.addColorStop(0, '#F43F5E');
          g.addColorStop(1, '#FB7185');
          ctx.fillStyle = g;
          ctx.globalAlpha = sel >= 0 && sel !== i ? 0.45 : 1;
          rrect(ctx, x, topY, barW, bottomY - topY, barW / 2);
          ctx.fill();
          ctx.globalAlpha = 1;
          if (i === sel) {
            drawCrosshair(ctx, x + barW / 2, padT, plotH, 'rgba(244, 63, 94, 0.55)');
          }
        });
        return;
      }

      if (type === 'spo2') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const refY = padT + plotH * 0.5;
        ctx.save();
        ctx.strokeStyle = 'rgba(14, 165, 233, 0.45)';
        ctx.lineWidth = 1;
        ctx.setLineDash([4, 4]);
        ctx.beginPath();
        ctx.moveTo(padL, refY);
        ctx.lineTo(padL + plotW, refY);
        ctx.stroke();
        ctx.restore();

        const raw = data.points || [];
        if (raw.length === 0) return;
        const pts = raw.map((p, i) => {
          const x = raw.length === 1 ? padL + plotW / 2 : padL + (i / (raw.length - 1)) * plotW;
          const val = Math.max(90, Math.min(100, Number(p.value) || 95));
          const y = padT + plotH - ((val - 90) / 10) * plotH;
          return { x, y };
        });
        drawSmoothAreaLine(ctx, pts, padT + plotH, '#0EA5E9', 'rgba(14, 165, 233, 0.24)', 'rgba(14, 165, 233, 0.0)');
        pts.forEach((p, i) => {
          if (i === sel) {
            drawCrosshair(ctx, p.x, padT, plotH, 'rgba(14, 165, 233, 0.55)');
            drawDot(ctx, p.x, p.y, 5, '#0EA5E9', cardBg);
          } else {
            drawDot(ctx, p.x, p.y, 3, '#0EA5E9', cardBg);
          }
        });
        return;
      }

      if (type === 'bp') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const raw = data.points || [];
        if (raw.length === 0) return;
        const stepW = plotW / raw.length;
        raw.forEach((p, i) => {
          const cx = padL + i * stepW + stepW / 2;
          const sys = Math.max(60, Math.min(180, Number(p.systolic) || 120));
          const dia = Math.max(40, Math.min(140, Number(p.diastolic) || 80));
          const ySys = padT + plotH - ((sys - 40) / 140) * plotH;
          const yDia = padT + plotH - ((dia - 40) / 140) * plotH;
          if (i === sel) {
            drawCrosshair(ctx, cx, padT, plotH, 'rgba(124, 58, 237, 0.5)');
          }
          ctx.save();
          ctx.strokeStyle = i === sel ? '#7C3AED' : 'rgba(124, 58, 237, 0.55)';
          ctx.lineWidth = i === sel ? 3 : 2;
          ctx.beginPath();
          ctx.moveTo(cx, ySys);
          ctx.lineTo(cx, yDia);
          ctx.stroke();
          ctx.restore();
          drawDot(ctx, cx, ySys, i === sel ? 5 : 3.8, '#7C3AED', cardBg);
          drawDot(ctx, cx, yDia, i === sel ? 5 : 3.8, '#38BDF8', cardBg);
        });
        return;
      }

      if (type === 'temp') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const raw = data.points || [];
        if (raw.length === 0) return;
        const vals = raw.map((p) => Number(p.celsius) || 36.5);
        const minV = Math.min(35.5, Math.min(...vals) - 0.4);
        const maxV = Math.max(38.0, Math.max(...vals) + 0.4);
        const baseY = padT + plotH - ((36.5 - minV) / (maxV - minV)) * plotH;
        ctx.save();
        ctx.strokeStyle = 'rgba(245, 158, 11, 0.55)';
        ctx.lineWidth = 1;
        ctx.setLineDash([4, 4]);
        ctx.beginPath();
        ctx.moveTo(padL, baseY);
        ctx.lineTo(padL + plotW, baseY);
        ctx.stroke();
        ctx.restore();

        const pts = raw.map((p, i) => {
          const x = raw.length === 1 ? padL + plotW / 2 : padL + (i / (raw.length - 1)) * plotW;
          const v = Number(p.celsius) || 36.5;
          const y = padT + plotH - ((v - minV) / (maxV - minV)) * plotH;
          return { x, y };
        });
        drawSmoothAreaLine(ctx, pts, padT + plotH, '#F59E0B', 'rgba(245, 158, 11, 0.24)', 'rgba(245, 158, 11, 0.0)');
        pts.forEach((p, i) => {
          if (i === sel) {
            drawCrosshair(ctx, p.x, padT, plotH, 'rgba(245, 158, 11, 0.55)');
            drawDot(ctx, p.x, p.y, 5, '#F59E0B', cardBg);
          } else {
            drawDot(ctx, p.x, p.y, 3, '#F59E0B', cardBg);
          }
        });
        return;
      }

      if (type === 'stress') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const raw = data.points || [];
        if (raw.length === 0) return;
        const stepW = plotW / raw.length;
        const barW = Math.max(4, Math.min(18, stepW * 0.6));
        const zoneColor = {
          relaxed: '#10B981',
          normal: '#38BDF8',
          medium: '#F59E0B',
          high: '#F43F5E',
        };
        raw.forEach((p, i) => {
          const frac = Math.max(0.08, (Number(p.score) || 0) / 100);
          const bh = Math.max(4, plotH * frac);
          const x = padL + i * stepW + (stepW - barW) / 2;
          const y = padT + plotH - bh;
          ctx.fillStyle = zoneColor[p.zone] || '#38BDF8';
          ctx.globalAlpha = sel >= 0 && sel !== i ? 0.45 : 1;
          rrect(ctx, x, y, barW, bh, Math.min(5, barW / 2));
          ctx.fill();
          ctx.globalAlpha = 1;
          if (i === sel) {
            drawCrosshair(ctx, x + barW / 2, padT, plotH, 'rgba(139, 92, 246, 0.5)');
          }
        });
        return;
      }

      if (type === 'hrv') {
        drawGrid(ctx, padL, padT, plotW, plotH, gridColor, 3);
        const raw = data.points || [];
        if (raw.length === 0) return;
        const stepW = plotW / raw.length;
        const barW = Math.max(4, Math.min(18, stepW * 0.6));
        const maxV = Math.max(80, ...raw.map((p) => Number(p.rmssdMs) || 0));
        raw.forEach((p, i) => {
          const frac = Math.max(0.08, (Number(p.rmssdMs) || 0) / maxV);
          const bh = Math.max(4, plotH * frac);
          const x = padL + i * stepW + (stepW - barW) / 2;
          const y = padT + plotH - bh;
          ctx.fillStyle = i === sel ? '#10B981' : (dark ? 'rgba(16, 185, 129, 0.5)' : 'rgba(16, 185, 129, 0.38)');
          rrect(ctx, x, y, barW, bh, Math.min(5, barW / 2));
          ctx.fill();
          if (i === sel) {
            drawCrosshair(ctx, x + barW / 2, padT, plotH, 'rgba(16, 185, 129, 0.55)');
          }
        });
      }
    },
  },
});
