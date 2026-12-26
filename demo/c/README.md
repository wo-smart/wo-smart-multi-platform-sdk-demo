# WS BLE SDK — Standard C CLI Demo (macOS / Windows / Linux)

Minimal pure-C99 CLI demo consuming the closed-source `libs/c` binary SDK (`include/ws/*.h` + `libws_ble_sdk.{dylib,so,dll}`).

For the full visual Desktop UI demo on **macOS / Windows / Linux** powered by the exact same closed-source C SDK binary, run the Flutter Desktop runner in `../flutter/app/`.

## Build & Run

### macOS / Linux

```bash
cmake -B build
cmake --build build
./build/ws_ble_c_demo --sim
# Or scan real BLE devices (optionally filter by name/MAC):
./build/ws_ble_c_demo --filter 2616
```

### Windows (MSVC)

```powershell
cmake -B build
cmake --build build --config Release
.\build\Release\ws_ble_c_demo.exe --sim
```
