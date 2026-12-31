#!/usr/bin/env node
/**
 * Generate Style B (Dark Tech) bilingual FitKeep download QR share cards:
 *   - assets/fitkeep-download-qr-zh.png (1080x1440)
 *   - assets/fitkeep-download-qr-en.png (1080x1440)
 *
 * Both cards are verified with jsQR to decode cleanly to https://config.wo-smart.com/fitkeep/index.html.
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
const ROOT = path.resolve(__dirname, '..');

const TARGET_URL = 'https://config.wo-smart.com/fitkeep/index.html?v=2';
const ICON_PATH = path.join(ROOT, 'assets', 'fitkeep-icon.png');
const CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

const iconBase64 = 'data:image/png;base64,' + fs.readFileSync(ICON_PATH).toString('base64');

const APPLE_SVG = '<svg width="15" height="17" viewBox="0 0 24 24" fill="currentColor"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.33c.64-.78 1.08-1.86.96-2.94-.93.04-2.06.62-2.72 1.4-.58.68-1.1 1.78-.96 2.84 1.04.08 2.08-.52 2.72-1.3"/></svg>';
const ANDROID_SVG = '<svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor"><path d="M17.523 15.341a.999.999 0 1 1 0-1.998.999.999 0 0 1 0 1.998m-11.046 0a.999.999 0 1 1 0-1.998.999.999 0 0 1 0 1.998m11.405-6.02 1.997-3.46a.416.416 0 0 0-.152-.567.416.416 0 0 0-.568.152l-2.022 3.504a12.163 12.163 0 0 0-10.274 0L4.841 5.446a.416.416 0 0 0-.568-.152.416.416 0 0 0-.152.567l1.997 3.46C2.688 11.186.343 14.658 0 18.761h24c-.344-4.103-2.688-7.575-6.118-9.44"/></svg>';
const MP_SVG = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="10.5" fill="#07C160"/><path d="M13.6 7.5a3.1 3.1 0 0 1 0 6.2h-1.2v-1.7h1.2a1.4 1.4 0 1 0 0-2.8c-.77 0-1.4.63-1.4 1.4v3.4a3.1 3.1 0 1 1-3.1-3.1h1.2v1.7H9.1a1.4 1.4 0 1 0 1.4 1.4v-3.4a3.1 3.1 0 0 1 3.1-3.1Z" fill="#FFFFFF"/></svg>';

const qrDataUrl = await QRCode.toDataURL(TARGET_URL, {
  errorCorrectionLevel: 'H',
  margin: 2,
  width: 600,
  color: { dark: '#0F172A', light: '#FFFFFF' },
});

function buildCardHtml({ sub, hintHtml, mpLabel }) {
  return `<!doctype html><html><head><meta charset="utf-8"/><style>
    * { box-sizing:border-box; margin:0; padding:0; }
    body { width:540px; height:720px; background:radial-gradient(circle at 50% 15%, #1E3A8A 0%, #0F172A 56%, #070B14 100%); font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display","PingFang SC",sans-serif; display:flex; align-items:center; justify-content:center; padding:32px; color:#F8FAFC; position:relative; overflow:hidden; }
    .glow { position:absolute; width:380px; height:380px; border-radius:50%; background:radial-gradient(circle, rgba(45,212,191,0.22) 0%, rgba(45,212,191,0) 68%); bottom:-120px; right:-80px; }
    .card { position:relative; z-index:1; width:100%; height:100%; background:rgba(19,28,49,0.72); border-radius:36px; border:1px solid rgba(148,163,184,0.22); box-shadow:0 28px 70px rgba(0,0,0,0.55); padding:38px 32px 30px; display:flex; flex-direction:column; align-items:center; justify-content:space-between; }
    .head { display:flex; align-items:center; gap:16px; width:100%; justify-content:center; }
    .icon { width:68px; height:68px; border-radius:19px; overflow:hidden; border:1.5px solid rgba(45,212,191,0.45); box-shadow:0 12px 28px rgba(0,0,0,0.45); flex-shrink:0; }
    .icon img { width:100%; height:100%; display:block; }
    .brand-txt { text-align:left; }
    .title { font-size:32px; font-weight:900; letter-spacing:-0.02em; color:#FFFFFF; line-height:1.1; }
    .sub { font-size:13.5px; color:#94A3B8; margin-top:5px; font-weight:500; }
    .qr-wrap { position:relative; width:304px; height:304px; padding:16px; border-radius:28px; background:#FFFFFF; box-shadow:0 18px 46px rgba(0,0,0,0.45), 0 0 0 6px rgba(45,212,191,0.16); display:flex; align-items:center; justify-content:center; }
    .qr-wrap img.qr { width:100%; height:100%; display:block; border-radius:12px; }
    .qr-center { position:absolute; width:58px; height:58px; border-radius:15px; background:#FFFFFF; padding:4px; box-shadow:0 4px 14px rgba(15,23,42,0.22); }
    .qr-center img { width:100%; height:100%; border-radius:11px; display:block; }
    .foot { width:100%; display:flex; flex-direction:column; align-items:center; gap:14px; }
    .hint { font-size:15.5px; font-weight:800; color:#F8FAFC; letter-spacing:0.01em; }
    .hint span { color:#2DD4BF; }
    .plats { display:flex; align-items:center; gap:9px; flex-wrap:nowrap; }
    .pill { display:inline-flex; align-items:center; gap:6px; padding:7px 13px; border-radius:999px; background:rgba(255,255,255,0.09); border:1px solid rgba(255,255,255,0.12); color:#E2E8F0; font-size:12px; font-weight:700; white-space:nowrap; }
    .url { font-size:11.5px; color:#64748B; font-family:ui-monospace,SFMono-Regular,Menlo,monospace; }
  </style></head><body>
    <div class="glow"></div>
    <div class="card">
      <div class="head">
        <div class="icon"><img src="${iconBase64}"/></div>
        <div class="brand-txt">
          <div class="title">FitKeep</div>
          <div class="sub">${sub}</div>
        </div>
      </div>
      <div class="qr-wrap">
        <img class="qr" src="${qrDataUrl}"/>
        <div class="qr-center"><img src="${iconBase64}"/></div>
      </div>
      <div class="foot">
        <div class="hint">${hintHtml}</div>
        <div class="plats">
          <span class="pill" style="color:#34D399;">${ANDROID_SVG} Android</span>
          <span class="pill">${APPLE_SVG} iOS</span>
          <span class="pill" style="color:#4ADE80;">${MP_SVG} ${mpLabel}</span>
        </div>
        <div class="url">config.wo-smart.com/fitkeep</div>
      </div>
    </div>
  </body></html>`;
}

const variants = [
  {
    file: path.join(ROOT, 'assets', 'fitkeep-download-qr-zh.png'),
    sub: '智能手表 · 智能戒指 · 无屏手环',
    hintHtml: '扫码 <span>立即下载体验</span>',
    mpLabel: '微信小程序',
  },
  {
    file: path.join(ROOT, 'assets', 'fitkeep-download-qr-en.png'),
    sub: 'Smart Watch · Smart Ring · Smart Band',
    hintHtml: 'Scan to <span>Download & Try Now</span>',
    mpLabel: 'Mini Program',
  },
];

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'fitkeep-qr-bilingual-'));
for (const v of variants) {
  const htmlPath = path.join(tmpDir, path.basename(v.file) + '.html');
  fs.writeFileSync(htmlPath, buildCardHtml(v), 'utf8');
  execFileSync(CHROME, [
    '--headless=new',
    '--disable-gpu',
    '--hide-scrollbars',
    '--force-device-scale-factor=2',
    '--window-size=540,720',
    `--screenshot=${v.file}`,
    `file://${htmlPath}`,
  ], { stdio: 'ignore' });

  const png = PNG.sync.read(fs.readFileSync(v.file));
  const decoded = jsQR(new Uint8ClampedArray(png.data), png.width, png.height);
  if (!decoded || decoded.data !== TARGET_URL) {
    throw new Error(`QR verify failed for ${v.file}`);
  }
  console.log(`✓ ${path.relative(ROOT, v.file)} (${png.width}x${png.height}) — verified ${decoded.data}`);
}
