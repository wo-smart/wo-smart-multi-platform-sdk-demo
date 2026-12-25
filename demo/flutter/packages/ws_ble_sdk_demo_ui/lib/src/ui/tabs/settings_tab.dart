import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final caps = state.capabilities;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            _tile(palette, Icons.schedule, '对时', 'syncTime', controller.syncTime),
            _tile(
              palette,
              Icons.phonelink_ring,
              state.findingDevice ? '停止查找' : '查找设备',
              caps?.findDevice == true ? 'findDevice' : '当前设备不支持',
              () => controller.setFindDevice(!state.findingDevice),
              enabled: caps?.findDevice == true,
            ),
            _tile(
              palette,
              Icons.photo_camera,
              state.cameraMode ? '退出拍照' : '遥控拍照',
              caps?.camera == true ? state.lastShutterText : '当前设备不支持',
              () => controller.setCameraMode(!state.cameraMode),
              enabled: caps?.camera == true,
            ),
            _tile(
              palette,
              Icons.notifications_active,
              '消息推送',
              caps?.notifications == true ? 'pushMessage' : '当前设备不支持',
              controller.pushTestMessage,
              enabled: caps?.notifications == true,
            ),
          ],
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead('闹钟', 'readAlarms / addAlarm / modifyAlarm / deleteAlarm', WsButton('新增', onPressed: controller.addAlarm, enabled: CapabilityGate.canWrite(caps?.alarm))),
              if (!CapabilityGate.canShow(caps?.alarm))
                const HintText('当前设备不支持闹钟，入口已置灰。')
              else if (!CapabilityGate.canRead(caps?.alarm))
                const HintText('闹钟为只写能力，不提供读取按钮。')
              else if (state.alarms.isEmpty)
                const HintText('暂无闹钟。'),
              for (final alarm in state.alarms)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${alarm.hour.toString().padLeft(2, '0')}:${alarm.minute.toString().padLeft(2, '0')}  ${alarm.label ?? ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(value: alarm.enabled, onChanged: (_) => controller.toggleAlarm(alarm)),
                      IconButton(onPressed: () => controller.deleteAlarm(alarm.id), icon: const Icon(Icons.delete_outline)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead('消息通知', '按能力位展示渠道开关', WsButton('刷新', tone: WsButtonTone.ghost, onPressed: controller.loadNotifications)),
              if (caps?.notifications != true)
                const HintText('当前设备不支持消息通知。')
              else ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('通知总开关'),
                  value: state.notificationConfig?.masterEnabled ?? false,
                  onChanged: (_) => controller.toggleNotificationMaster(),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final channel in state.supportedChannels)
                      FilterChip(
                        label: Text(DisplayLabels.channel(channel)),
                        selected: state.notificationConfig?.enabledChannels.contains(channel) ?? false,
                        onSelected: (_) => controller.toggleChannel(channel),
                      ),
                  ],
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
              SectionHead('基础设置与目标', '只读项不展示写按钮，只写项不发读指令', WsButton('加载', tone: WsButtonTone.ghost, onPressed: controller.loadSettings)),
              _accessRow(
                '语言',
                caps?.language,
                state.language == null ? '未读取' : DisplayLabels.language(state.language!),
                CapabilityGate.canWrite(caps?.language)
                    ? () => controller.setLanguage(state.language == WSLanguage.en ? WSLanguage.zhHans : WSLanguage.en)
                    : null,
              ),
              _accessRow(
                '24 小时制',
                caps?.displayFormat,
                state.displayFormat == null ? '未读取' : (state.displayFormat!.is24Hour ? '24 小时' : '12 小时'),
                CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleHourFormat : null,
              ),
              _accessRow(
                '公英制',
                caps?.displayFormat,
                state.displayFormat == null ? '未读取' : (state.displayFormat!.isMetric ? '公制' : '英制'),
                CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleMetric : null,
              ),
              _accessRow(
                '温度单位',
                caps?.units,
                state.units?.temperature.name ?? '未读取',
                CapabilityGate.canWrite(caps?.units) ? controller.toggleTemperatureUnit : null,
              ),
              _accessRow(
                '亮屏时长',
                caps?.screenDuration,
                state.screenDuration == null ? '未读取' : '${state.screenDuration}s',
                CapabilityGate.canWrite(caps?.screenDuration) ? () => controller.setScreenDuration(10) : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('抬腕亮屏'),
                subtitle: Text(CapabilityGate.label(caps?.raiseToWake)),
                value: state.raiseToWake?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.raiseToWake) ? (_) => controller.toggleRaiseToWake() : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('勿扰模式'),
                subtitle: Text(CapabilityGate.label(caps?.doNotDisturb)),
                value: state.doNotDisturb?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.doNotDisturb) ? (_) => controller.toggleDoNotDisturb() : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('久坐提醒'),
                subtitle: Text(CapabilityGate.label(caps?.sedentaryReminder)),
                value: state.sedentary?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.sedentaryReminder) ? (_) => controller.toggleReminder(WSReminderType.sedentary) : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('喝水提醒'),
                subtitle: Text(CapabilityGate.label(caps?.drinkWaterReminder)),
                value: state.drinkWater?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.drinkWaterReminder) ? (_) => controller.toggleReminder(WSReminderType.drinkWater) : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: WsButton('写入示例资料', tone: WsButtonTone.ghost, onPressed: controller.saveDemoProfile, expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton('写入活动目标', onPressed: controller.saveDemoGoals, expand: true)),
                ],
              ),
              if (state.goals != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: HintText('当前目标：${state.goals!.steps} 步'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(
    WsPalette palette,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool enabled = true,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: WsCard(
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: palette.primary),
              const Spacer(),
              Text(title, style: TextStyle(color: palette.text1, fontWeight: FontWeight.w800)),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: palette.text3, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accessRow(String title, WSFeatureAccess? access, String value, VoidCallback? onWrite) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text('${CapabilityGate.label(access)} · $value'),
      trailing: onWrite == null ? null : WsButton('设置', tone: WsButtonTone.ghost, onPressed: onWrite),
      enabled: CapabilityGate.canShow(access),
    );
  }
}
