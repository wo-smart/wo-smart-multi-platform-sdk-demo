# Share Assets Generator

一键生成对外分享所需的两个静态产物：

- `assets/share/index.html`：自托管双语仓库选择页（支持 Gitee / GitHub 跳转与折叠 `git clone` 命令，可直接部署到 CDN 或 GitHub Pages）
- `assets/wo-smart-ble-sdk-qr-card.png`：款式一 `1016×1320` 高清二维码卡片（紧凑浅灰微边距，内嵌 `assets/logo.png`，生成后自动执行 `jsQR` 解码校验）

## 使用方式

```bash
cd tools
npm install
npm run generate
```

如需临时覆盖参数（无需改脚本）：

```bash
node generate-share-assets.mjs \
  --url "https://qr71.cn/oHkvtA/qg3GDBe" \
  --title "WO-SMART BLE SDK"
```
