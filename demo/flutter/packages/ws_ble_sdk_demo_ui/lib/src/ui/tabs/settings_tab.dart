import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.controller,
    this.scrollable = true,
  });

  final WSBleDemoController controller;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final caps = state.capabilities;
    final showAlarmCard = caps == null ||
        CapabilityGate.canRead(caps.alarm) ||
        CapabilityGate.canWrite(caps.alarm);
    final children = <Widget>[
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.45,
        children: [
          _tile(
            palette,
            Icons.schedule,
            DisplayLabels.t('对时', 'Sync Time'),
            DisplayLabels.t('同步手机当前时间', 'Sync current phone time'),
            controller.syncTime,
          ),
          _tile(
            palette,
            Icons.phonelink_ring,
            state.findingDevice ? DisplayLabels.t('停止查找', 'Stop Finding') : DisplayLabels.t('查找设备', 'Find Device'),
            caps?.findDevice == true
                ? DisplayLabels.t('震动或响铃提示', 'Vibrate or ring device')
                : DisplayLabels.t('当前设备不支持', 'Not supported'),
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
            caps?.notifications == true
                ? DisplayLabels.t('发送一条测试通知', 'Send test notification')
                : DisplayLabels.t('当前设备不支持', 'Not supported'),
            controller.pushTestMessage,
            enabled: caps?.notifications == true,
          ),
        ],
      ),
      if (showAlarmCard) ...[
        const SizedBox(height: 12),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('闹钟', 'Alarms'),
                DisplayLabels.t('新增、开关与删除设备闹钟', 'Add, toggle and delete alarms'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WsButton(
                      DisplayLabels.t('读取', 'Read'),
                      tone: WsButtonTone.ghost,
                      onPressed: () => controller.loadAlarms(notifyIfMissing: true),
                      enabled: CapabilityGate.canRead(caps?.alarm),
                    ),
                    const SizedBox(width: 6),
                    WsButton(
                      DisplayLabels.t('新增', 'Add'),
                      onPressed: () => _showAddAlarmDialog(context),
                      enabled: CapabilityGate.canWrite(caps?.alarm),
                    ),
                  ],
                ),
              ),
              if (!CapabilityGate.canShow(caps?.alarm))
                HintText(DisplayLabels.t('当前设备不支持闹钟。', 'Alarms are not supported on this device.'))
              else if (!CapabilityGate.canRead(caps?.alarm))
                HintText(DisplayLabels.t('当前设备仅支持写入闹钟。', 'Alarms are write-only on this device.'))
              else if (state.alarms.isEmpty)
                HintText(DisplayLabels.t('暂无闹钟。', 'No alarms yet.')),
              for (final alarm in state.alarms)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${alarm.hour.toString().padLeft(2, '0')}:${alarm.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${_formatRepeatMask(alarm.repeatDaysMask)}${(alarm.label?.isNotEmpty ?? false) ? ' · ${alarm.label}' : ''}',
                  ),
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
      ],
      const SizedBox(height: 12),
      WsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              DisplayLabels.t('消息通知', 'Notifications'),
              DisplayLabels.t('管理应用通知渠道开关', 'Manage app notification channels'),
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
      const SizedBox(height: 12),
      WsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              DisplayLabels.t('基础设置与目标', 'Basic Settings & Goals'),
              DisplayLabels.t('按设备支持能力自动适配', 'Adapted to device capabilities'),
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
                Expanded(child: WsButton(DisplayLabels.t('编辑个人资料', 'Edit Profile'), tone: WsButtonTone.ghost, onPressed: () => _showProfileDialog(context), expand: true)),
                const SizedBox(width: 8),
                Expanded(child: WsButton(DisplayLabels.t('设定步数目标', 'Set Step Goal'), onPressed: () => _showGoalDialog(context, state.goals?.steps ?? 8000), expand: true)),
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
    ];

    if (!scrollable) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: children,
    );
  }

  String _formatRepeatMask(int mask) {
    final m = mask & 0x7f;
    if (m == 0) return DisplayLabels.t('仅一次', 'Once');
    if (m == 0x7f) return DisplayLabels.t('每天', 'Every day');
    if (m == 0x3e) return DisplayLabels.t('工作日', 'Weekdays');
    if (m == 0x41) return DisplayLabels.t('周末', 'Weekends');
    const days = [
      (1, '周一', 'Mon'),
      (2, '周二', 'Tue'),
      (3, '周三', 'Wed'),
      (4, '周四', 'Thu'),
      (5, '周五', 'Fri'),
      (6, '周六', 'Sat'),
      (0, '周日', 'Sun'),
    ];
    return [
      for (final d in days)
        if ((m & (1 << d.$1)) != 0) DisplayLabels.t(d.$2, d.$3),
    ].join(DisplayLabels.isEnglish ? ', ' : '、');
  }

  Future<void> _showAddAlarmDialog(BuildContext context) async {
    final hourCtrl = TextEditingController(text: '08');
    final minCtrl = TextEditingController(text: '30');
    final labelCtrl = TextEditingController(text: DisplayLabels.t('起床', 'Wake up'));
    var mask = 0x3e; // Mon-Fri default
    const dayOpts = [
      (1, '一', 'M'),
      (2, '二', 'T'),
      (3, '三', 'W'),
      (4, '四', 'T'),
      (5, '五', 'F'),
      (6, '六', 'S'),
      (0, '日', 'S'),
    ];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(DisplayLabels.t('新增闹钟', 'New Alarm')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hourCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: DisplayLabels.t('时 (0-23)', 'Hour')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: minCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: DisplayLabels.t('分 (0-59)', 'Min')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final d in dayOpts)
                    FilterChip(
                      label: Text(DisplayLabels.t(d.$2, d.$3)),
                      selected: (mask & (1 << d.$1)) != 0,
                      onSelected: (v) => setState(() {
                        if (v) {
                          mask |= (1 << d.$1);
                        } else {
                          mask &= ~(1 << d.$1);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: labelCtrl,
                decoration: InputDecoration(labelText: DisplayLabels.t('标签', 'Label')),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(DisplayLabels.t('保存', 'Save'))),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await controller.addAlarm(
        hour: int.tryParse(hourCtrl.text) ?? 8,
        minute: int.tryParse(minCtrl.text) ?? 30,
        label: labelCtrl.text,
        repeatDaysMask: mask,
      );
    }
  }

  Future<void> _showProfileDialog(BuildContext context) async {
    var gender = WSGender.male;
    final birthCtrl = TextEditingController(text: '1995');
    final heightCtrl = TextEditingController(text: '175');
    final weightCtrl = TextEditingController(text: '68');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(DisplayLabels.t('编辑个人资料', 'Edit User Profile')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: Text(DisplayLabels.t('男', 'Male')),
                    selected: gender == WSGender.male,
                    onSelected: (_) => setState(() => gender = WSGender.male),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(DisplayLabels.t('女', 'Female')),
                    selected: gender == WSGender.female,
                    onSelected: (_) => setState(() => gender = WSGender.female),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: birthCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: DisplayLabels.t('出生年份', 'Birth Year'))),
              TextField(controller: heightCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: DisplayLabels.t('身高 (cm)', 'Height (cm)'))),
              TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: DisplayLabels.t('体重 (kg)', 'Weight (kg)'))),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(DisplayLabels.t('保存', 'Save'))),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await controller.saveDemoProfile(
        gender: gender,
        birthYear: int.tryParse(birthCtrl.text) ?? 1995,
        heightCm: double.tryParse(heightCtrl.text) ?? 175,
        weightKg: double.tryParse(weightCtrl.text) ?? 68,
      );
    }
  }

  Future<void> _showGoalDialog(BuildContext context, int initialSteps) async {
    final stepsCtrl = TextEditingController(text: initialSteps.toString());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(DisplayLabels.t('设置每日步数目标', 'Daily Step Goal')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final preset in const [6000, 8000, 10000, 12000])
                  ActionChip(
                    label: Text('$preset'),
                    onPressed: () => stepsCtrl.text = '$preset',
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: stepsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: DisplayLabels.t('目标步数', 'Target Steps')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(DisplayLabels.t('保存', 'Save'))),
        ],
      ),
    );
    if (confirmed == true) {
      final parsed = int.tryParse(stepsCtrl.text.trim());
      if (parsed != null && parsed > 0) {
        await controller.saveDemoGoals(parsed);
      }
    }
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
