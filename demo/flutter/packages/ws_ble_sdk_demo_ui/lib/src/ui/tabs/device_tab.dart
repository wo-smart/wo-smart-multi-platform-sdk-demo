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
                const SectionHead('蓝牙权限', '扫描与连接前需要授予蓝牙权限'),
                HintText(
                  state.permissionDenied
                      ? '权限被拒绝。可点「稍后」关闭本提示，或前往系统设置开启后返回。'
                      : '尚未授权。可申请蓝牙权限，或点「稍后」继续浏览。',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    WsButton('申请蓝牙权限', onPressed: controller.requestPermissions),
                    WsButton('稍后', tone: WsButtonTone.ghost, onPressed: controller.dismissPermissionGuide),
                    if (state.permissionPermanentlyDenied)
                      WsButton('前往设置', tone: WsButtonTone.ghost, onPressed: controller.openPermissionSettings),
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
                '多设备会话',
                '支持同时打开多个会话，点选卡片切换当前操作设备',
                WsButton('扫描设备', onPressed: onOpenScan),
              ),
              if (state.sessions.isEmpty)
                const HintText('尚未连接设备。打开扫描底栏后选择附近的 WS 穿戴设备。')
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
              WsButton('广播对时 broadcast.syncTime', tone: WsButtonTone.ghost, onPressed: controller.broadcastSyncTime),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead('设备画像', 'readDeviceInfo / readBattery / readCapabilities', WsButton('刷新', tone: WsButtonTone.ghost, onPressed: controller.refreshPortrait)),
              if (session == null)
                const HintText('请先连接并选择一台设备。')
              else ...[
                _kv(palette, '名称', DisplayLabels.displayText(session.state.deviceInfo?.name, session.deviceId)),
                _kv(palette, '句柄', session.deviceId),
                _kv(palette, '协议族', DisplayLabels.vendor(session.vendor)),
                _kv(palette, '形态', DisplayLabels.deviceType(session.deviceType)),
                _kv(palette, '阶段', DisplayLabels.phase(session.state.phase)),
                _kv(palette, '固件', DisplayLabels.displayText(session.state.deviceInfo?.firmwareVersion)),
                _kv(
                  palette,
                  '电量',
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
              const SectionHead('生命周期', '高危操作均需二次确认'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.6,
                children: [
                  WsButton('断开连接', tone: WsButtonTone.ghost, onPressed: controller.disconnectCurrent, expand: true),
                  WsButton('解绑设备', tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.unbind), expand: true),
                  WsButton('重启设备', tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.reboot), expand: true),
                  WsButton('恢复出厂', tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.factoryReset), expand: true),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: WsButton('关机', tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.shutdown), expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton('清空数据', tone: WsButtonTone.danger, onPressed: () => controller.requestHighRisk(HighRiskAction.clearData), expand: true)),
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
    if (caps == null) return [const HintText('能力位尚未读取。')];
    WSFeatureAccess flag(bool enabled) => WSFeatureAccess(enabled: enabled, read: enabled, write: enabled);
    return [
      CapabilityChip(label: '心率', access: flag(caps.heartRate.enabled)),
      CapabilityChip(label: '血氧', access: flag(caps.spO2.enabled)),
      CapabilityChip(label: '血压', access: flag(caps.bloodPressure.enabled)),
      CapabilityChip(label: '体温', access: flag(caps.temperature.enabled)),
      CapabilityChip(label: '语言', access: caps.language),
      CapabilityChip(label: '显示格式', access: caps.displayFormat),
      CapabilityChip(label: '单位', access: caps.units),
      CapabilityChip(label: '闹钟', access: caps.alarm),
      CapabilityChip(label: '抬腕亮屏', access: caps.raiseToWake),
      CapabilityChip(label: '勿扰', access: caps.doNotDisturb),
      CapabilityChip(label: '通知', access: flag(caps.notifications)),
      CapabilityChip(label: '查找设备', access: flag(caps.findDevice)),
      CapabilityChip(label: '遥控拍照', access: flag(caps.camera)),
      CapabilityChip(label: '运动控制', access: flag(caps.controlDeviceSport || caps.sport)),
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
                  state.battery == null ? '电量 —' : '${state.battery!.percent}%',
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
                child: Text('扫描附近设备', style: TextStyle(color: palette.text1, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              WsButton(
                state.scanning ? '停止扫描' : '重新扫描',
                tone: WsButtonTone.ghost,
                onPressed: state.scanning ? controller.stopScan : controller.startScan,
              ),
              if (onClose != null) ...[
                const SizedBox(width: 8),
                WsButton('关闭', tone: WsButtonTone.ghost, onPressed: onClose),
              ],
            ],
          ),
          const SizedBox(height: 8),
          HintText(state.scanning ? '正在扫描，结果已按 350ms 节流去重。' : '扫描已停止。'),
          Expanded(
            child: state.scanDevices.isEmpty
                ? Center(child: Text('暂未发现设备', style: TextStyle(color: palette.text3)))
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
                                    DisplayLabels.displayText(device.name, '未命名设备'),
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
                            WsButton('连接', onPressed: () {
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
