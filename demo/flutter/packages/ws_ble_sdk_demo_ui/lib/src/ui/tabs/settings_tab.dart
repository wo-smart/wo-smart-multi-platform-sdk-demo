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
            _tile(palette, Icons.schedule, DisplayLabels.t('对时', 'Sync Time'), 'syncTime', controller.syncTime),
            _tile(
              palette,
              Icons.phonelink_ring,
              state.findingDevice ? DisplayLabels.t('停止查找', 'Stop Finding') : DisplayLabels.t('查找设备', 'Find Device'),
              caps?.findDevice == true ? 'findDevice' : DisplayLabels.t('当前设备不支持', 'Not supported'),
              () => controller.setFindDevice(!state.findingDevice),
              enabled: caps?.findDevice == true,
            ),
            _tile(
              palette,
              Icons.photo_camera,
              state.cameraMode ? DisplayLabels.t('退出拍照', 'Exit Camera') : DisplayLabels.t('遥控拍照', 'Remote Camera'),
              caps?.camera == true
                  ? (state.lastShutterText.isEmpty ? DisplayLabels.t('尚未收到快门事件', 'No shutter event yet') : state.lastShutterText)
                  : DisplayLabels.t('当前设备不支持', 'Not supported'),
              () => controller.setCameraMode(!state.cameraMode),
              enabled: caps?.camera == true,
            ),
            _tile(
              palette,
              Icons.notifications_active,
              DisplayLabels.t('消息推送', 'Push Message'),
              caps?.notifications == true ? 'pushMessage' : DisplayLabels.t('当前设备不支持', 'Not supported'),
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
              SectionHead(
                DisplayLabels.t('闹钟', 'Alarms'),
                'readAlarms / addAlarm / modifyAlarm / deleteAlarm',
                WsButton(DisplayLabels.t('新增', 'Add'), onPressed: controller.addAlarm, enabled: CapabilityGate.canWrite(caps?.alarm)),
              ),
              if (!CapabilityGate.canShow(caps?.alarm))
                HintText(DisplayLabels.t('当前设备不支持闹钟，入口已置灰。', 'Alarms are not supported on this device.'))
              else if (!CapabilityGate.canRead(caps?.alarm))
                HintText(DisplayLabels.t('闹钟为只写能力，不提供读取按钮。', 'Alarms are write-only; read is unavailable.'))
              else if (state.alarms.isEmpty)
                HintText(DisplayLabels.t('暂无闹钟。', 'No alarms yet.')),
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
              SectionHead(
                DisplayLabels.t('消息通知', 'Notifications'),
                DisplayLabels.t('按能力位展示渠道开关', 'Channel toggles driven by capabilities'),
                WsButton(DisplayLabels.t('刷新', 'Refresh'), tone: WsButtonTone.ghost, onPressed: controller.loadNotifications),
              ),
              if (caps?.notifications != true)
                HintText(DisplayLabels.t('当前设备不支持消息通知。', 'Notifications are not supported on this device.'))
              else ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(DisplayLabels.t('通知总开关', 'Master Switch')),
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
              SectionHead(
                DisplayLabels.t('基础设置与目标', 'Basic Settings & Goals'),
                DisplayLabels.t('只读项不展示写按钮，只写项不发读指令', 'Read-only hides write buttons; write-only skips reads'),
                WsButton(DisplayLabels.t('加载', 'Load'), tone: WsButtonTone.ghost, onPressed: controller.loadSettings),
              ),
              _accessRow(
                DisplayLabels.t('语言', 'Language'),
                caps?.language,
                state.language == null ? DisplayLabels.t('未读取', 'Not loaded') : DisplayLabels.language(state.language!),
                CapabilityGate.canWrite(caps?.language)
                    ? () => controller.setLanguage(state.language == WSLanguage.en ? WSLanguage.zhHans : WSLanguage.en)
                    : null,
              ),
              _accessRow(
                DisplayLabels.t('24 小时制', '24-Hour Clock'),
                caps?.displayFormat,
                state.displayFormat == null
                    ? DisplayLabels.t('未读取', 'Not loaded')
                    : (state.displayFormat!.is24Hour ? DisplayLabels.t('24 小时', '24-hour') : DisplayLabels.t('12 小时', '12-hour')),
                CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleHourFormat : null,
              ),
              _accessRow(
                DisplayLabels.t('公英制', 'Unit System'),
                caps?.displayFormat,
                state.displayFormat == null
                    ? DisplayLabels.t('未读取', 'Not loaded')
                    : (state.displayFormat!.isMetric ? DisplayLabels.t('公制', 'Metric') : DisplayLabels.t('英制', 'Imperial')),
                CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleMetric : null,
              ),
              _accessRow(
                DisplayLabels.t('温度单位', 'Temperature Unit'),
                caps?.units,
                state.units?.temperature.name ?? DisplayLabels.t('未读取', 'Not loaded'),
                CapabilityGate.canWrite(caps?.units) ? controller.toggleTemperatureUnit : null,
              ),
              _accessRow(
                DisplayLabels.t('亮屏时长', 'Screen Timeout'),
                caps?.screenDuration,
                state.screenDuration == null ? DisplayLabels.t('未读取', 'Not loaded') : '${state.screenDuration}s',
                CapabilityGate.canWrite(caps?.screenDuration) ? () => controller.setScreenDuration(10) : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(DisplayLabels.t('抬腕亮屏', 'Raise to Wake')),
                subtitle: Text(CapabilityGate.label(caps?.raiseToWake)),
                value: state.raiseToWake?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.raiseToWake) ? (_) => controller.toggleRaiseToWake() : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(DisplayLabels.t('勿扰模式', 'Do Not Disturb')),
                subtitle: Text(CapabilityGate.label(caps?.doNotDisturb)),
                value: state.doNotDisturb?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.doNotDisturb) ? (_) => controller.toggleDoNotDisturb() : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(DisplayLabels.t('久坐提醒', 'Sedentary Reminder')),
                subtitle: Text(CapabilityGate.label(caps?.sedentaryReminder)),
                value: state.sedentary?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.sedentaryReminder) ? (_) => controller.toggleReminder(WSReminderType.sedentary) : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(DisplayLabels.t('喝水提醒', 'Hydration Reminder')),
                subtitle: Text(CapabilityGate.label(caps?.drinkWaterReminder)),
                value: state.drinkWater?.enabled ?? false,
                onChanged: CapabilityGate.canWrite(caps?.drinkWaterReminder) ? (_) => controller.toggleReminder(WSReminderType.drinkWater) : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: WsButton(DisplayLabels.t('写入示例资料', 'Save Demo Profile'), tone: WsButtonTone.ghost, onPressed: controller.saveDemoProfile, expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton(DisplayLabels.t('写入活动目标', 'Save Activity Goals'), onPressed: controller.saveDemoGoals, expand: true)),
                ],
              ),
              if (state.goals != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: HintText(DisplayLabels.t('当前目标：${state.goals!.steps} 步', 'Current goal: ${state.goals!.steps} steps')),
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
      trailing: onWrite == null ? null : WsButton(DisplayLabels.t('设置', 'Set'), tone: WsButtonTone.ghost, onPressed: onWrite),
      enabled: CapabilityGate.canShow(access),
    );
  }
}
