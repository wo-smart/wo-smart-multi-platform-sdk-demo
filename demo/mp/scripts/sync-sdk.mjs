import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const demoRoot = path.resolve(__dirname, '..');
const srcDir = path.resolve(demoRoot, '../../libs/mp');
const dstDir = path.resolve(demoRoot, 'vendor/ws-ble-sdk');

fs.mkdirSync(dstDir, { recursive: true });
for (const file of ['index.js', 'index.d.ts', 'package.json']) {
  const src = path.join(srcDir, file);
  if (fs.existsSync(src)) {
    fs.copyFileSync(src, path.join(dstDir, file));
  }
}
console.log(`[sync-sdk] synced official libs/mp artifacts to ${path.relative(demoRoot, dstDir)}`);
