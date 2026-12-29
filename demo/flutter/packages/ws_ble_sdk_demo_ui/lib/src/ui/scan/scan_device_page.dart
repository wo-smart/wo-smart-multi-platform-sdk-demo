import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../sdk/device_category.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class ScanDevicePage extends StatefulWidget {
  const ScanDevicePage({
    super.key,
    required this.controller,
    required this.onConnect,
  });

  final WSBleDemoController controller;
  final ValueChanged<WSScanDevice> onConnect;

  @override
  State<ScanDevicePage> createState() => _ScanDevicePageState();
}

class _ScanDevicePageState extends State<ScanDevicePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.startScan();
    });
  }

  @override
  void dispose() {
    widget.controller.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.ui;
        final palette = state.darkTheme ? WsPalette.dark : WsPalette.light;
        return Theme(
          data: wsMaterialTheme(state.darkTheme),
          child: WsThemeScope(
            palette: palette,
            dark: state.darkTheme,
            child: Scaffold(
              backgroundColor: palette.canvas,
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: palette.card,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: palette.border),
                                    ),
                                    child: Text(
                                      DisplayLabels.t('← 返回', '← Back'),
                                      style: TextStyle(
                                        color: palette.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    DisplayLabels.t('扫描附近设备', 'Scan Nearby Devices'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.text1,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                WsButton(
                                  state.scanning
                                      ? DisplayLabels.t('停止', 'Stop')
                                      : DisplayLabels.t('重扫', 'Rescan'),
                                  tone: WsButtonTone.ghost,
                                  onPressed: state.scanning
                                      ? widget.controller.stopScan
                                      : widget.controller.startScan,
                                ),
                              ],
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: HintText(
                              state.scanning
                                  ? DisplayLabels.t('正在扫描附近的穿戴设备…', 'Scanning for nearby wearable devices…')
                                  : DisplayLabels.t('扫描已停止。', 'Scan stopped.'),
                            ),
                          ),
                          Expanded(
                            child: state.scanDevices.isEmpty
                                ? Center(
                                    child: Text(
                                      state.scanning
                                          ? DisplayLabels.t('正在搜索附近设备…', 'Searching nearby devices…')
                                          : DisplayLabels.t('暂未发现设备', 'No devices found yet'),
                                      style: TextStyle(color: palette.text3),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.only(bottom: 24),
                                    itemCount: state.scanDevices.length,
                                    itemBuilder: (context, index) {
                                      final device = state.scanDevices[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                          decoration: BoxDecoration(
                                            color: palette.card,
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(color: palette.border),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                padding: const EdgeInsets.all(5),
                                                decoration: BoxDecoration(
                                                  color: palette.subtle,
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Image.asset(
                                                  DeviceCategory.fromDeviceType(device.deviceType).singleAssetPath,
                                                  package: DeviceCategory.assetPackage,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      DisplayLabels.displayText(
                                                        device.name,
                                                        DisplayLabels.t('未命名设备', 'Unnamed Device'),
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: palette.text1,
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      '${device.mac ?? device.deviceId} · ${DisplayLabels.deviceType(device.deviceType)} · ${device.rssi} dBm',
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(color: palette.text2, fontSize: 12),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              WsButton(
                                                DisplayLabels.t('连接', 'Connect'),
                                                onPressed: () {
                                                  Navigator.of(context).pop();
                                                  widget.onConnect(device);
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
