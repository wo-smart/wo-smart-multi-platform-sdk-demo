import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class DeviceTab extends StatelessWidget {
  const DeviceTab({
    super.key,
    required this.controller,
    required this.onOpenScan,
  });

  final WSBleDemoController controller;
  final VoidCallback onOpenScan;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final session = controller.currentSession();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if ((!state.permissionsGranted || state.permissionDenied) && !state.permissionGuideDismissed)
          WsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  DisplayLabels.t('蓝牙权限', 'Bluetooth Permission'),
                  DisplayLabels.t('扫描与连接前需要授予蓝牙权限', 'Bluetooth permission is required before scanning and connecting'),
                ),
                HintText(
                  state.permissionDenied
                      ? DisplayLabels.t(
                          '权限被拒绝。可点「稍后」关闭本提示，或前往系统设置开启后返回。',
                          'Permission denied. Tap "Later" to dismiss or enable it in system settings.',
                        )
                      : DisplayLabels.t(
                          '尚未授权。可申请蓝牙权限，或点「稍后」继续浏览。',
                          'Not yet authorized. Request Bluetooth permission or tap "Later" to continue browsing.',
                        ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    WsButton(DisplayLabels.t('申请蓝牙权限', 'Request Permission'), onPressed: controller.requestPermissions),
                    WsButton(DisplayLabels.t('稍后', 'Later'), tone: WsButtonTone.ghost, onPressed: controller.dismissPermissionGuide),
                    if (state.permissionPermanentlyDenied)
                      WsButton(DisplayLabels.t('前往设置', 'Open Settings'), tone: WsButtonTone.ghost, onPressed: controller.openPermissionSettings),
                  ],
                ),
              ],
            ),
          ),
        if ((!state.permissionsGranted || state.permissionDenied) && !state.permissionGuideDismissed)
          const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('多设备会话', 'Multi-Device Sessions'),
                DisplayLabels.t('支持同时打开多个会话，点选卡片切换当前操作设备', 'Supports multiple concurrent sessions. Tap a card to switch active device'),
                WsButton(DisplayLabels.t('扫描设备', 'Scan Devices'), onPressed: onOpenScan),
              ),
              if (state.sessions.isEmpty)
                HintText(DisplayLabels.t('尚未连接设备。打开扫描底栏后选择附近的 WS 穿戴设备。', 'No devices connected. Open the scan sheet to select a nearby WS wearable.'))
              else
                SizedBox(
                  height: 132,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.sessions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final card = state.sessions[index];
                      return _SessionCardView(
                        card: card,
                        selected: card.snapshot.sessionKey == state.currentSessionKey,
                        onTap: () => controller.selectSession(card.snapshot.sessionKey),
                        onRssi: () => controller.readRssi(card.snapshot.sessionKey),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
              WsButton(DisplayLabels.t('广播对时 broadcast.syncTime', 'Broadcast Time Sync (broadcast.syncTime)'), tone: WsButtonTone.ghost, onPressed: controller.broadcastSyncTime),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('设备画像', 'Device Portrait'),
                'readDeviceInfo / readBattery / readCapabilities',
                WsButton(DisplayLabels.t('刷新', 'Refresh'), tone: WsButtonTone.ghost, onPressed: controller.refreshPortrait),
              ),
              if (session == null)
                HintText(DisplayLabels.t('请先连接并选择一台设备。', 'Connect and select a device first.'))
              else ...[
                _kv(palette, DisplayLabels.t('名称', 'Name'), DisplayLabels.displayText(session.state.deviceInfo?.name, session.deviceId)),
                _kv(palette, DisplayLabels.t('句柄', 'Handle'), session.deviceId),
                _kv(palette, DisplayLabels.t('协议族', 'Protocol'), DisplayLabels.vendor(session.vendor)),
                _kv(palette, DisplayLabels.t('形态', 'Form'), DisplayLabels.deviceType(session.deviceType)),
                _kv(palette, DisplayLabels.t('阶段', 'Phase'), DisplayLabels.phase(session.state.phase)),
                _kv(palette, DisplayLabels.t('固件', 'Firmware'), DisplayLabels.displayText(session.state.deviceInfo?.firmwareVersion)),
                _kv(
                  palette,
                  DisplayLabels.t('电量', 'Battery'),
                  session.state.battery == null
                      ? '—'
                      : '${session.state.battery!.percent}% · ${DisplayLabels.charging(session.state.battery!.chargingState)}',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _capabilityChips(state.capabilities),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(DisplayLabels.t('生命周期', 'Lifecycle'), DisplayLabels.t('高危操作均需二次确认', 'High-risk actions require confirmation')),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.6,
                children: [
                  WsButton(DisplayLabels.t('断开连接', 'Disconnect'), tone: WsButtonTone.ghost, onPressed: controller.disconnectCurrent, expand: true),
                  WsButton(DisplayLabels.t('解绑设备', 'Unbind'), tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.unbind), expand: true),
                  WsButton(DisplayLabels.t('重启设备', 'Reboot'), tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.reboot), expand: true),
                  WsButton(DisplayLabels.t('恢复出厂', 'Factory Reset'), tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.factoryReset), expand: true),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: WsButton(DisplayLabels.t('关机', 'Shutdown'), tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.shutdown), expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton(DisplayLabels.t('清空数据', 'Clear Data'), tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.clearData), expand: true)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kv(WsPalette palette, String key, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(key, style: TextStyle(color: palette.text3, fontSize: 12))),
          Expanded(child: Text(value, style: TextStyle(color: palette.text1, fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  List<Widget> _capabilityChips(WSDeviceCapabilities? caps) {
    if (caps == null) return [HintText(DisplayLabels.t('能力位尚未读取。', 'Capabilities not yet loaded.'))];
    WSFeatureAccess flag(bool enabled) => WSFeatureAccess(enabled: enabled, read: enabled, write: enabled);
    return [
      CapabilityChip(label: DisplayLabels.t('心率', 'Heart Rate'), access: flag(caps.heartRate.enabled)),
      CapabilityChip(label: DisplayLabels.t('血氧', 'SpO2'), access: flag(caps.spO2.enabled)),
      CapabilityChip(label: DisplayLabels.t('血压', 'Blood Pressure'), access: flag(caps.bloodPressure.enabled)),
      CapabilityChip(label: DisplayLabels.t('体温', 'Temperature'), access: flag(caps.temperature.enabled)),
      CapabilityChip(label: DisplayLabels.t('语言', 'Language'), access: caps.language),
      CapabilityChip(label: DisplayLabels.t('显示格式', 'Display Format'), access: caps.displayFormat),
      CapabilityChip(label: DisplayLabels.t('单位', 'Units'), access: caps.units),
      CapabilityChip(label: DisplayLabels.t('闹钟', 'Alarms'), access: caps.alarm),
      CapabilityChip(label: DisplayLabels.t('抬腕亮屏', 'Raise to Wake'), access: caps.raiseToWake),
      CapabilityChip(label: DisplayLabels.t('勿扰', 'DND'), access: caps.doNotDisturb),
      CapabilityChip(label: DisplayLabels.t('通知', 'Notifications'), access: flag(caps.notifications)),
      CapabilityChip(label: DisplayLabels.t('查找设备', 'Find Device'), access: flag(caps.findDevice)),
      CapabilityChip(label: DisplayLabels.t('遥控拍照', 'Remote Camera'), access: flag(caps.camera)),
      CapabilityChip(label: DisplayLabels.t('运动控制', 'Sport Control'), access: flag(caps.controlDeviceSport || caps.sport)),
    ];
  }
}

class _SessionCardView extends StatelessWidget {
  const _SessionCardView({
    required this.card,
    required this.selected,
    required this.onTap,
    required this.onRssi,
  });

  final SessionCard card;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRssi;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final state = card.snapshot.state;
    final ready = state.phase == WSSessionPhase.ready;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 196,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.subtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? palette.primary : palette.border, width: selected ? 1.6 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: ready ? palette.emerald : palette.amber, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(DisplayLabels.displayText(card.name, card.snapshot.deviceId), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: palette.text1, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(DisplayLabels.phase(state.phase), style: TextStyle(color: palette.text2, fontSize: 12)),
            const Spacer(),
            Row(
              children: [
                WsPill(
                  state.battery == null ? DisplayLabels.t('电量 —', 'Battery —') : '${state.battery!.percent}%',
                  color: palette.primary,
                  background: palette.primarySoft,
                ),
                const SizedBox(width: 6),
                if (state.battery?.chargingState == WSChargingState.charging)
                  Icon(Icons.bolt, size: 16, color: palette.amber),
                const Spacer(),
                GestureDetector(
                  onTap: onRssi,
                  child: Text(state.rssi == null ? 'RSSI' : '${state.rssi} dBm', style: TextStyle(color: palette.text3, fontSize: 11)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ScanSheet extends StatelessWidget {
  const ScanSheet({super.key, required this.controller, this.onClose});
  final WSBleDemoController controller;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final state = controller.ui;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(DisplayLabels.t('扫描附近设备', 'Scan Nearby Devices'), style: TextStyle(color: palette.text1, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              WsButton(
                state.scanning ? DisplayLabels.t('停止扫描', 'Stop Scan') : DisplayLabels.t('重新扫描', 'Rescan'),
                tone: WsButtonTone.ghost,
                onPressed: state.scanning ? controller.stopScan : controller.startScan,
              ),
              if (onClose != null) ...[
                const SizedBox(width: 8),
                WsButton(DisplayLabels.t('关闭', 'Close'), tone: WsButtonTone.ghost, onPressed: onClose),
              ],
            ],
          ),
          const SizedBox(height: 8),
          HintText(
            state.scanning
                ? DisplayLabels.t('正在扫描，结果已按 350ms 节流去重。', 'Scanning (results throttled & deduplicated every 350ms).')
                : DisplayLabels.t('扫描已停止。', 'Scan stopped.'),
          ),
          Expanded(
            child: state.scanDevices.isEmpty
                ? Center(child: Text(DisplayLabels.t('暂未发现设备', 'No devices found yet'), style: TextStyle(color: palette.text3)))
                : ListView.separated(
                    itemCount: state.scanDevices.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final device = state.scanDevices[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: palette.subtle,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DisplayLabels.displayText(device.name, DisplayLabels.t('未命名设备', 'Unnamed Device')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: palette.text1, fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${device.mac ?? device.deviceId} · ${DisplayLabels.vendor(device.vendor)} · ${DisplayLabels.deviceType(device.deviceType)} · ${device.rssi} dBm',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: palette.text2, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            WsButton(DisplayLabels.t('连接', 'Connect'), onPressed: () {
                              if (onClose != null) {
                                onClose!();
                              } else {
                                Navigator.of(context).pop();
                              }
                              controller.connect(device);
                            }),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
