#!/usr/bin/env node
/**
 * Build signed FitKeep Android Release APK and upload APK + download index.html to Qiniu CDN.
 *
 * Reads credentials & signing config from repo root `.env` (gitignored).
 * Usage:
 *   node tools/publish-fitkeep-qiniu.mjs              # Build APK + upload APK & index.html
 *   node tools/publish-fitkeep-qiniu.mjs --skip-build # Reuse existing release APK + upload
 *   node tools/publish-fitkeep-qiniu.mjs --html-only  # Upload index.html only
 */

import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { execSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function loadDotEnv(filePath) {
  if (!fs.existsSync(filePath)) {
    throw new Error(`Missing ${filePath}. Copy .env.example to .env and fill in credentials.`);
  }
  const env = {};
  for (const rawLine of fs.readFileSync(filePath, 'utf8').split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq <= 0) continue;
    const key = line.slice(0, eq).trim();
    let val = line.slice(eq + 1).trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    env[key] = val;
  }
  return env;
}

function urlSafeBase64(input) {
  const buf = Buffer.isBuffer(input) ? input : Buffer.from(input, 'utf8');
  return buf.toString('base64').replace(/\+/g, '-').replace(/\//g, '_');
}

function makeUploadToken(ak, sk, bucket, key, ttlSec = 3600) {
  const policy = {
    scope: `${bucket}:${key}`,
    deadline: Math.floor(Date.now() / 1000) + ttlSec,
    insertOnly: 0,
  };
  const encodedPolicy = urlSafeBase64(JSON.stringify(policy));
  const sign = crypto.createHmac('sha1', sk).update(encodedPolicy).digest();
  const encodedSign = urlSafeBase64(sign);
  return `${ak}:${encodedSign}:${encodedPolicy}`;
}

async function resolveUploadHost(ak, bucket) {
  const url = `https://api.qiniu.com/v4/query?ak=${encodeURIComponent(ak)}&bucket=${encodeURIComponent(bucket)}`;
  const res = await fetch(url);
  if (!res.ok) {
    throw new Error(`Qiniu zone query failed (${res.status}): ${await res.text()}`);
  }
  const data = await res.json();
  const domain = data?.hosts?.[0]?.up?.domains?.[0];
  if (!domain) {
    throw new Error(`Could not resolve upload host for bucket "${bucket}": ${JSON.stringify(data)}`);
  }
  return domain.startsWith('http') ? domain : `https://${domain}`;
}

async function uploadFile({ uploadHost, ak, sk, bucket, key, filePath, contentType }) {
  const token = makeUploadToken(ak, sk, bucket, key);
  const bytes = fs.readFileSync(filePath);
  const form = new FormData();
  form.append('token', token);
  form.append('key', key);
  form.append('file', new Blob([bytes], { type: contentType }), path.basename(filePath));

  const res = await fetch(uploadHost, { method: 'POST', body: form });
  const text = await res.text();
  if (!res.ok) {
    throw new Error(`Upload failed for ${key} (${res.status}): ${text}`);
  }
  return JSON.parse(text);
}

function readAndroidVersionName() {
  const gradle = fs.readFileSync(path.join(ROOT, 'demo/android/app/build.gradle.kts'), 'utf8');
  const m = gradle.match(/versionName\s*=\s*"([^"]+)"/);
  return m ? m[1] : '1.3.0';
}

async function main() {
  const args = new Set(process.argv.slice(2));
  const skipBuild = args.has('--skip-build');
  const htmlOnly = args.has('--html-only');

  const dotEnv = loadDotEnv(path.join(ROOT, '.env'));
  const env = { ...dotEnv, ...process.env };

  const ak = env.QINIU_ACCESS_KEY;
  const sk = env.QINIU_SECRET_KEY;
  const bucket = env.QINIU_BUCKET || 'wofitnext';
  const domain = (env.QINIU_DOMAIN || 'https://config.wo-smart.com').replace(/\/+$/, '');
  const prefix = (env.QINIU_PREFIX || 'fitkeep').replace(/^\/+|\/+$/g, '');

  if (!ak || !sk) {
    throw new Error('QINIU_ACCESS_KEY and QINIU_SECRET_KEY must be set in .env');
  }

  const version = readAndroidVersionName();
  const apkName = `FitKeep-android-v${version}.apk`;
  const releaseDir = path.join(ROOT, 'demo/android/app/build/outputs/apk/release');
  const rawApkPath = path.join(releaseDir, 'app-release.apk');
  const versionedApkPath = path.join(releaseDir, apkName);
  const htmlPath = path.join(ROOT, 'assets/download/index.html');

  if (!htmlOnly && !skipBuild) {
    console.log(`[1/3] Building signed Android release APK (v${version})...`);
    execSync('./gradlew :app:assembleRelease', {
      cwd: path.join(ROOT, 'demo/android'),
      stdio: 'inherit',
      env: { ...process.env, ...dotEnv },
    });
  }

  if (!htmlOnly) {
    if (!fs.existsSync(rawApkPath) && !fs.existsSync(versionedApkPath)) {
      throw new Error(`Release APK not found at ${rawApkPath}. Run without --skip-build.`);
    }
    if (fs.existsSync(rawApkPath)) {
      fs.copyFileSync(rawApkPath, versionedApkPath);
    }
  }

  console.log(`[2/3] Resolving Qiniu upload host for bucket "${bucket}"...`);
  const uploadHost = await resolveUploadHost(ak, bucket);
  console.log(`      Upload host: ${uploadHost}`);

  console.log('[3/3] Uploading assets to Qiniu...');
  if (!htmlOnly) {
    const apkKey = `${prefix}/${apkName}`;
    const apkSizeMb = (fs.statSync(versionedApkPath).size / (1024 * 1024)).toFixed(2);
    console.log(`  -> Uploading ${apkKey} (${apkSizeMb} MB)...`);
    await uploadFile({
      uploadHost,
      ak,
      sk,
      bucket,
      key: apkKey,
      filePath: versionedApkPath,
      contentType: 'application/vnd.android.package-archive',
    });
    console.log(`     ✓ ${domain}/${apkKey}`);
  }

  const iconPath = path.join(ROOT, 'assets/download/fitkeep-icon.png');
  if (fs.existsSync(iconPath)) {
    const iconKey = `${prefix}/fitkeep-icon.png`;
    console.log(`  -> Uploading ${iconKey}...`);
    await uploadFile({
      uploadHost,
      ak,
      sk,
      bucket,
      key: iconKey,
      filePath: iconPath,
      contentType: 'image/png',
    });
    console.log(`     ✓ ${domain}/${iconKey}`);
  }

  const mpQrPath = path.join(ROOT, 'assets/download/FitKeepMP-release.png');
  if (fs.existsSync(mpQrPath)) {
    for (const mpKey of [`${prefix}/FitKeepMP-release.png`, `${prefix}/FitKeepMP.png`]) {
      console.log(`  -> Uploading ${mpKey}...`);
      await uploadFile({
        uploadHost,
        ak,
        sk,
        bucket,
        key: mpKey,
        filePath: mpQrPath,
        contentType: 'image/png',
      });
      console.log(`     ✓ ${domain}/${mpKey}`);
    }
  }

  const htmlKey = `${prefix}/index.html`;
  console.log(`  -> Uploading ${htmlKey}...`);
  await uploadFile({
    uploadHost,
    ak,
    sk,
    bucket,
    key: htmlKey,
    filePath: htmlPath,
    contentType: 'text/html; charset=utf-8',
  });
  console.log(`     ✓ ${domain}/${htmlKey}`);

  const privacyPath = path.join(ROOT, 'assets/download/privacy.html');
  if (fs.existsSync(privacyPath)) {
    const privacyKey = `${prefix}/privacy.html`;
    console.log(`  -> Uploading ${privacyKey}...`);
    await uploadFile({
      uploadHost,
      ak,
      sk,
      bucket,
      key: privacyKey,
      filePath: privacyPath,
      contentType: 'text/html; charset=utf-8',
    });
    console.log(`     ✓ ${domain}/${privacyKey}`);
  }
  console.log('\nDone! Share URL:', `${domain}/${htmlKey}`);
}

main().catch((err) => {
  console.error('\n[ERROR]', err.message || err);
  process.exit(1);
});
