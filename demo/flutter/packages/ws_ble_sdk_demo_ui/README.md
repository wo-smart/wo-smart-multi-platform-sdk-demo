# ws_ble_sdk_demo_ui

Official reusable Flutter UI Kit for the **WS BLE SDK** multi-device wearable demo.

## Features

- Multi-device BLE scanning (with stable anti-jitter sorting) and concurrent session switching
- Capability-gated device portrait, lifecycle actions, and force-bind / password prompts
- Incremental health data sync (`sync` + `commit()`) with step, sleep hypnogram, and heart-rate charts
- Spot measurements, live sport control (221 `WSSportType` bilingual labels), and auto-measure settings
- Device settings, alarms, notifications, find-device / camera shutter interactions, light/dark theme, and EN / 中文 switching

## Usage

See the host runner app in `../../app/` for complete initialization and integration with `ws_ble_sdk`.
