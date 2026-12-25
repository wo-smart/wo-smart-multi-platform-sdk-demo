#!/usr/bin/env node
/**
 * Generate shareable assets for WO-SMART BLE SDK Demo:
 *   1. assets/share/index.html             — Self-hostable bilingual repository selector page
 *   2. assets/wo-smart-ble-sdk-qr-card.png — High-DPI (1200x1600) minimalist QR code card
 *
 * Usage:
 *   cd tools && npm install && npm run generate
 *   node generate-share-assets.mjs --url "https://qr71.cn/oHkvtA/qg3GDBe" --title "WO-SMART BLE SDK"
 */

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import jsQR from 'jsqr';
import { PNG } from 'pngjs';
import QRCode from 'qrcode';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

const CONFIG = {
  title: 'WO-SMART BLE SDK',
  platforms: ['MP', 'Android', 'iOS', 'Flutter'],
  qrUrl: 'https://qr71.cn/oHkvtA/qg3GDBe',
  giteeUrl: 'https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo',
  githubUrl: 'https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo',
  logoPath: path.join(REPO_ROOT, 'assets', 'logo.png'),
  outHtmlPath: path.join(REPO_ROOT, 'assets', 'share', 'index.html'),
  outPngPath: path.join(REPO_ROOT, 'assets', 'wo-smart-ble-sdk-qr-card.png'),
  descZh: '智能穿戴多端蓝牙 SDK 官方示例，提供开箱即用的接入参考代码。',
  descEn: 'Official BLE wearable SDK demos for quick multi-platform integration.',
  scanHint: '扫码获取代码仓库 · Scan for Repository',
  footerText: 'Gitee · GitHub',
};

// Optional CLI overrides: --url / --title / --logo
const args = process.argv.slice(2);
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--url' && args[i + 1]) CONFIG.qrUrl = args[++i];
  else if (args[i] === '--title' && args[i + 1]) CONFIG.title = args[++i];
  else if (args[i] === '--logo' && args[i + 1]) CONFIG.logoPath = path.resolve(args[++i]);
}

function findChromeBinary() {
  if (process.env.CHROME_PATH && fs.existsSync(process.env.CHROME_PATH)) {
    return process.env.CHROME_PATH;
  }
  const candidates = [
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
    '/Applications/Chromium.app/Contents/MacOS/Chromium',
    '/usr/bin/google-chrome',
    '/usr/bin/chromium',
    '/usr/bin/chromium-browser',
  ];
  for (const p of candidates) {
    if (fs.existsSync(p)) return p;
  }
  throw new Error('Chrome/Chromium binary not found. Set CHROME_PATH env var to render PNG.');
}

function escapeHtml(s) {
  return s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

function buildLandingHtml() {
  const pills = CONFIG.platforms
    .map(
      (p) =>
        `<span class="pill">${escapeHtml(p)}</span>`
    )
    .join('\n        ');

  return `<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
  <title>${escapeHtml(CONFIG.title)}</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      min-height: 100vh;
      background: #F5F7FA;
      font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "SF Pro Display", "Helvetica Neue", Arial, sans-serif;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px 16px;
      color: #0F172A;
      -webkit-font-smoothing: antialiased;
    }
    .card {
      width: 100%;
      max-width: 400px;
      background: #FFFFFF;
      border-radius: 18px;
      border: 1px solid #E5E7EB;
      box-shadow: 0 8px 28px rgba(15, 23, 42, 0.06);
      padding: 32px 22px 24px 22px;
    }
    .title {
      font-size: 22px;
      font-weight: 800;
      color: #0F172A;
      letter-spacing: 0.4px;
      text-align: center;
      line-height: 1.3;
    }
    .pills {
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 8px;
      margin-top: 14px;
    }
    .pill {
      background: #EFF6FF;
      color: #1D4ED8;
      font-size: 12px;
      font-weight: 600;
      padding: 4px 11px;
      border-radius: 999px;
    }
    .intro {
      background: #F8FAFC;
      border: 1px solid #F1F5F9;
      border-radius: 10px;
      padding: 12px 14px;
      margin-top: 16px;
    }
    .intro-zh { font-size: 13px; color: #334155; line-height: 1.6; }
    .intro-en { font-size: 12px; color: #64748B; line-height: 1.5; margin-top: 4px; }
    .prompt {
      font-size: 12px;
      color: #64748B;
      text-align: center;
      margin: 20px 0 12px 0;
    }
    .btn {
      display: block;
      text-decoration: none;
      color: #FFFFFF;
      font-size: 15px;
      font-weight: 600;
      text-align: center;
      padding: 13px 16px;
      border-radius: 10px;
      transition: opacity 0.15s ease;
    }
    .btn:active { opacity: 0.88; }
    .btn-primary { background: #2563EB; margin-bottom: 10px; }
    .btn-secondary { background: #24292F; }
    details {
      margin-top: 14px;
      background: #F8FAFC;
      border: 1px solid #E2E8F0;
      border-radius: 10px;
      padding: 10px 12px;
      font-size: 12px;
      color: #475569;
    }
    summary {
      cursor: pointer;
      font-weight: 600;
      color: #334155;
      list-style: none;
    }
    summary::-webkit-details-marker { display: none; }
    summary::before { content: "▸ "; color: #64748B; }
    details[open] summary::before { content: "▾ "; }
    .cmd-group { margin-top: 10px; }
    .cmd-label { font-weight: 600; color: #334155; margin-bottom: 4px; }
    code {
      display: block;
      background: #FFFFFF;
      border: 1px solid #E2E8F0;
      border-radius: 6px;
      padding: 8px 10px;
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
      font-size: 11px;
      color: #0F172A;
      word-break: break-all;
      user-select: all;
    }
    .footer {
      font-size: 11px;
      color: #94A3B8;
      text-align: center;
      margin-top: 16px;
    }
  </style>
</head>
<body>
  <main class="card">
    <h1 class="title">${escapeHtml(CONFIG.title)}</h1>
    <div class="pills">
      ${pills}
    </div>
    <section class="intro">
      <p class="intro-zh">${escapeHtml(CONFIG.descZh)}</p>
      <p class="intro-en">${escapeHtml(CONFIG.descEn)}</p>
    </section>
    <p class="prompt">选择代码仓库 · Select Repository</p>
    <a class="btn btn-primary" href="${escapeHtml(CONFIG.giteeUrl)}" target="_blank" rel="noopener noreferrer">Gitee · 国内推荐 (China)</a>
    <a class="btn btn-secondary" href="${escapeHtml(CONFIG.githubUrl)}" target="_blank" rel="noopener noreferrer">GitHub · 海外 (Global)</a>
    <details>
      <summary>Git Clone 命令 / Commands</summary>
      <div class="cmd-group">
        <div class="cmd-label">Gitee</div>
        <code>git clone ${escapeHtml(CONFIG.giteeUrl)}.git</code>
      </div>
      <div class="cmd-group">
        <div class="cmd-label">GitHub</div>
        <code>git clone ${escapeHtml(CONFIG.githubUrl)}.git</code>
      </div>
    </details>
    <p class="footer">国内与海外仓库保持同步 · Synced Mirrors</p>
  </main>
</body>
</html>
`;
}

function buildQrCardHtml() {
  const qr = QRCode.create(CONFIG.qrUrl, { errorCorrectionLevel: 'H' });
  const size = qr.modules.size;
  const data = qr.modules.data;

  const isFinder = (r, c) =>
    (r < 7 && c < 7) ||
    (r < 7 && c >= size - 7) ||
    (r >= size - 7 && c < 7);

  // Clear center ~20% width (~4% area, well within Level H 30% recovery) for the logo badge
  const centerIdx = Math.floor(size / 2);
  const clearHalf = Math.max(3, Math.floor(size * 0.11));
  const isCenterClear = (r, c) =>
    Math.abs(r - centerIdx) <= clearHalf && Math.abs(c - centerIdx) <= clearHalf;

  const cell = 10;
  const svgSize = size * cell;

  let rects = '';
  for (let r = 0; r < size; r++) {
    for (let c = 0; c < size; c++) {
      if (!data[r * size + c]) continue;
      if (isFinder(r, c) || isCenterClear(r, c)) continue;
      const x = c * cell;
      const y = r * cell;
      rects += `<rect x="${x}" y="${y}" width="${cell + 0.25}" height="${cell + 0.25}" rx="2.1" fill="#0F172A"/>`;
    }
  }

  const drawFinder = (r0, c0) => {
    const x = c0 * cell;
    const y = r0 * cell;
    return `
      <rect x="${x}" y="${y}" width="${7 * cell}" height="${7 * cell}" rx="${cell * 1.6}" fill="#2563EB"/>
      <rect x="${x + cell}" y="${y + cell}" width="${5 * cell}" height="${5 * cell}" rx="${cell * 1.0}" fill="#FFFFFF"/>
      <rect x="${x + 2 * cell}" y="${y + 2 * cell}" width="${3 * cell}" height="${3 * cell}" rx="${cell * 0.65}" fill="#2563EB"/>
    `;
  };

  const finders =
    drawFinder(0, 0) +
    drawFinder(0, size - 7) +
    drawFinder(size - 7, 0);

  let logoHtml = '';
  if (fs.existsSync(CONFIG.logoPath)) {
    const logoB64 = fs.readFileSync(CONFIG.logoPath).toString('base64');
    logoHtml = `
      <div class="logo-badge">
        <img src="data:image/png;base64,${logoB64}" alt="Logo" />
      </div>`;
  }

  const pills = CONFIG.platforms
    .map((p) => `<span class="pill">${escapeHtml(p)}</span>`)
    .join('\n      ');

  return `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8" />
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body {
    width: 508px;
    height: 660px;
    background: #F5F7FA;
    font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "SF Pro Display", "Helvetica Neue", Arial, sans-serif;
    display: flex;
    align-items: center;
    justify-content: center;
    -webkit-font-smoothing: antialiased;
  }
  .card {
    width: 460px;
    height: 612px;
    background: #FFFFFF;
    border: 1px solid #E5E7EB;
    border-radius: 24px;
    box-shadow: 0 10px 28px rgba(15, 23, 42, 0.08);
    padding: 34px 30px 28px 30px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
  }
  .title {
    font-size: 32px;
    font-weight: 800;
    color: #0F172A;
    letter-spacing: 0.4px;
    line-height: 1.2;
    text-align: center;
  }
  .pills {
    display: flex;
    gap: 10px;
    margin-top: 18px;
    justify-content: center;
    flex-wrap: nowrap;
  }
  .pill {
    background: #EFF6FF;
    color: #1D4ED8;
    font-size: 14px;
    font-weight: 600;
    padding: 6px 14px;
    border-radius: 999px;
    line-height: 1;
  }
  .qr-wrap {
    position: relative;
    margin-top: 24px;
    padding: 12px;
    background: #FFFFFF;
    border-radius: 20px;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .qr-svg {
    width: 344px;
    height: 344px;
    display: block;
  }
  .logo-badge {
    position: absolute;
    width: 78px;
    height: 78px;
    background: #FFFFFF;
    border-radius: 18px;
    padding: 5px;
    box-shadow: 0 3px 12px rgba(15, 23, 42, 0.12);
    border: 1px solid #F1F5F9;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .logo-badge img {
    width: 100%;
    height: 100%;
    object-fit: contain;
    border-radius: 13px;
    display: block;
  }
  .hint {
    margin-top: 22px;
    font-size: 17px;
    font-weight: 500;
    color: #334155;
    letter-spacing: 0.2px;
    text-align: center;
  }
  .sub {
    margin-top: 10px;
    font-size: 15px;
    font-weight: 500;
    color: #94A3B8;
    letter-spacing: 0.3px;
    text-align: center;
  }
</style>
</head>
<body>
  <div class="card">
    <div class="title">${escapeHtml(CONFIG.title)}</div>
    <div class="pills">
      ${pills}
    </div>
    <div class="qr-wrap">
      <svg class="qr-svg" viewBox="0 0 ${svgSize} ${svgSize}" xmlns="http://www.w3.org/2000/svg">
        <rect width="${svgSize}" height="${svgSize}" fill="#FFFFFF"/>
        ${finders}
        ${rects}
      </svg>${logoHtml}
    </div>
    <div class="hint">${escapeHtml(CONFIG.scanHint)}</div>
    <div class="sub">${escapeHtml(CONFIG.footerText)}</div>
  </div>
</body>
</html>`;
}

// 1. Write self-hostable landing page HTML
fs.mkdirSync(path.dirname(CONFIG.outHtmlPath), { recursive: true });
fs.writeFileSync(CONFIG.outHtmlPath, buildLandingHtml(), 'utf8');
console.log('[share] Generated landing HTML:', path.relative(REPO_ROOT, CONFIG.outHtmlPath));

// 2. Render QR Card PNG via headless Chrome
fs.mkdirSync(path.dirname(CONFIG.outPngPath), { recursive: true });
const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'ws-qr-card-'));
const tmpHtml = path.join(tmpDir, 'qr-card.html');
fs.writeFileSync(tmpHtml, buildQrCardHtml(), 'utf8');

try {
  const chrome = findChromeBinary();
  execFileSync(
    chrome,
    [
      '--headless=new',
      '--disable-gpu',
      '--hide-scrollbars',
      '--force-device-scale-factor=2',
      '--window-size=508,660',
      `--screenshot=${CONFIG.outPngPath}`,
      `file://${tmpHtml}`,
    ],
    { stdio: 'pipe' }
  );
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}

// 3. Verify generated PNG decodes cleanly back to CONFIG.qrUrl
const png = PNG.sync.read(fs.readFileSync(CONFIG.outPngPath));
const decoded = jsQR(new Uint8ClampedArray(png.data), png.width, png.height);
if (!decoded || decoded.data !== CONFIG.qrUrl) {
  throw new Error(
    `[share] QR verification FAILED! expected="${CONFIG.qrUrl}", got="${decoded ? decoded.data : null}"`
  );
}

console.log(
  `[share] Generated & verified QR card PNG (${png.width}x${png.height}): ${path.relative(REPO_ROOT, CONFIG.outPngPath)}`
);
console.log(`[share] Verified decoded URL: ${decoded.data}`);
