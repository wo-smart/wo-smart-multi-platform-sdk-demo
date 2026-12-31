import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

// ============================================================================
// 1. Alarms Management Secondary Page
// ============================================================================
class AlarmsSettingsPage extends StatelessWidget {
  const AlarmsSettingsPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final caps = state.capabilities;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('闹钟管理', 'Alarms'),
          darkTheme: state.darkTheme,
          trailing: WsButton(
            DisplayLabels.t('新增', 'Add'),
            onPressed: () => _showAddAlarmDialog(context),
            enabled: CapabilityGate.canWrite(caps?.alarm),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(
                      DisplayLabels.t('设备闹钟列表', 'Device Alarms'),
                      DisplayLabels.t('支持新增、开关与删除设备闹钟', 'Add, toggle, and remove device alarms'),
                      WsButton(
                        DisplayLabels.t('刷新', 'Refresh'),
                        tone: WsButtonTone.ghost,
                        onPressed: () => controller.loadAlarms(notifyIfMissing: true),
                        enabled: CapabilityGate.canRead(caps?.alarm),
                      ),
                    ),
                    if (!CapabilityGate.canShow(caps?.alarm))
                      HintText(DisplayLabels.t('当前设备不支持闹钟功能。', 'Alarms are not supported on this device.'))
                    else if (!CapabilityGate.canRead(caps?.alarm))
                      HintText(DisplayLabels.t('当前设备仅支持写入闹钟。', 'Alarms are write-only on this device.'))
                    else if (state.alarms.isEmpty)
                      HintText(DisplayLabels.t('暂无闹钟，点击右上角「新增」创建。', 'No alarms yet. Tap Add to create one.')),
                    for (final alarm in state.alarms)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${alarm.hour.toString().padLeft(2, '0')}:${alarm.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                        ),
                        subtitle: Text(
                          '${_formatRepeatMask(alarm.repeatDaysMask)}${(alarm.label?.isNotEmpty ?? false) ? ' · ${alarm.label}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(value: alarm.enabled, onChanged: (_) => controller.toggleAlarm(alarm)),
                            IconButton(
                              onPressed: () => controller.deleteAlarm(alarm.id),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
    var mask = 0x3e;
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
}

// ============================================================================
// 2. Display & Screen Settings Secondary Page
// ============================================================================
class DisplaySettingsPage extends StatelessWidget {
  const DisplaySettingsPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final caps = state.capabilities;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('屏幕与显示设置', 'Display & Screen'),
          darkTheme: state.darkTheme,
          trailing: WsButton(
            DisplayLabels.t('刷新', 'Load'),
            tone: WsButtonTone.ghost,
            onPressed: controller.loadSettings,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(DisplayLabels.t('显示格式与语言', 'Format & Language')),
                    _row(
                      DisplayLabels.t('设备语言', 'Device Language'),
                      state.language == null ? DisplayLabels.t('未读取', 'Not loaded') : DisplayLabels.language(state.language!),
                      CapabilityGate.canWrite(caps?.language)
                          ? () => controller.setLanguage(state.language == WSLanguage.en ? WSLanguage.zhHans : WSLanguage.en)
                          : null,
                      CapabilityGate.canShow(caps?.language),
                    ),
                    _row(
                      DisplayLabels.t('时间制式', 'Time Format'),
                      state.displayFormat == null
                          ? DisplayLabels.t('未读取', 'Not loaded')
                          : (state.displayFormat!.is24Hour ? DisplayLabels.t('24 小时制', '24-hour') : DisplayLabels.t('12 小时制', '12-hour')),
                      CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleHourFormat : null,
                      CapabilityGate.canShow(caps?.displayFormat),
                    ),
                    _row(
                      DisplayLabels.t('公英制', 'Unit System'),
                      state.displayFormat == null
                          ? DisplayLabels.t('未读取', 'Not loaded')
                          : (state.displayFormat!.isMetric ? DisplayLabels.t('公制', 'Metric') : DisplayLabels.t('英制', 'Imperial')),
                      CapabilityGate.canWrite(caps?.displayFormat) ? controller.toggleMetric : null,
                      CapabilityGate.canShow(caps?.displayFormat),
                    ),
                    _row(
                      DisplayLabels.t('温度单位', 'Temperature Unit'),
                      state.units?.temperature.name ?? DisplayLabels.t('未读取', 'Not loaded'),
                      CapabilityGate.canWrite(caps?.units) ? controller.toggleTemperatureUnit : null,
                      CapabilityGate.canShow(caps?.units),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(DisplayLabels.t('屏幕与亮屏', 'Screen & Wake')),
                    _row(
                      DisplayLabels.t('亮屏时长', 'Screen Timeout'),
                      state.screenDuration == null ? DisplayLabels.t('未读取', 'Not loaded') : '${state.screenDuration}s',
                      CapabilityGate.canWrite(caps?.screenDuration)
                          ? () {
                              final cur = state.screenDuration ?? 5;
                              final next = cur < 10 ? 10 : (cur < 15 ? 15 : 5);
                              controller.setScreenDuration(next);
                            }
                          : null,
                      CapabilityGate.canShow(caps?.screenDuration),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('抬腕亮屏', 'Raise to Wake')),
                      subtitle: Text(DisplayLabels.t('抬起手腕时自动点亮屏幕', 'Automatically wake screen on wrist raise')),
                      value: state.raiseToWake?.enabled ?? false,
                      onChanged: CapabilityGate.canWrite(caps?.raiseToWake) ? (_) => controller.toggleRaiseToWake() : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('勿扰模式', 'Do Not Disturb')),
                      subtitle: Text(DisplayLabels.t('开启后静默通知与抬腕亮屏', 'Silence alerts and wake gestures')),
                      value: state.doNotDisturb?.enabled ?? false,
                      onChanged: CapabilityGate.canWrite(caps?.doNotDisturb) ? (_) => controller.toggleDoNotDisturb() : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String title, String value, VoidCallback? onTap, bool enabled) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(value),
      trailing: onTap == null
          ? null
          : WsButton(DisplayLabels.t('切换', 'Toggle'), tone: WsButtonTone.ghost, onPressed: onTap),
      enabled: enabled,
    );
  }
}

// ============================================================================
// 3. Health & Lifestyle Reminders Secondary Page
// ============================================================================
class RemindersSettingsPage extends StatelessWidget {
  const RemindersSettingsPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final caps = state.capabilities;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('健康与生活提醒', 'Health & Lifestyle Reminders'),
          darkTheme: state.darkTheme,
          trailing: WsButton(
            DisplayLabels.t('刷新', 'Load'),
            tone: WsButtonTone.ghost,
            onPressed: controller.loadSettings,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(
                      DisplayLabels.t('日常健康提醒', 'Daily Wellness Reminders'),
                      DisplayLabels.t('保持规律活动与补水习惯', 'Stay active and hydrated throughout the day'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('久坐提醒', 'Sedentary Reminder')),
                      subtitle: Text(
                        state.sedentary != null
                            ? DisplayLabels.t(
                                '每 ${state.sedentary!.intervalMinutes} 分钟提醒起身活动',
                                'Every ${state.sedentary!.intervalMinutes} min',
                              )
                            : DisplayLabels.t('长时间静坐时震动提醒', 'Vibrate after extended sitting'),
                      ),
                      value: state.sedentary?.enabled ?? false,
                      onChanged: CapabilityGate.canWrite(caps?.sedentaryReminder)
                          ? (_) => controller.toggleReminder(WSReminderType.sedentary)
                          : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('喝水提醒', 'Hydration Reminder')),
                      subtitle: Text(
                        state.drinkWater != null
                            ? DisplayLabels.t(
                                '每 ${state.drinkWater!.intervalMinutes} 分钟提醒补水',
                                'Every ${state.drinkWater!.intervalMinutes} min',
                              )
                            : DisplayLabels.t('定时提醒补充水分', 'Periodic hydration reminder'),
                      ),
                      value: state.drinkWater?.enabled ?? false,
                      onChanged: CapabilityGate.canWrite(caps?.drinkWaterReminder)
                          ? (_) => controller.toggleReminder(WSReminderType.drinkWater)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// 4. Notifications & Interactions Secondary Page
// ============================================================================
class NotificationsSettingsPage extends StatelessWidget {
  const NotificationsSettingsPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final caps = state.capabilities;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('消息通知与交互', 'Notifications & Controls'),
          darkTheme: state.darkTheme,
          trailing: WsButton(
            DisplayLabels.t('刷新', 'Refresh'),
            tone: WsButtonTone.ghost,
            onPressed: controller.loadNotifications,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(
                      DisplayLabels.t('应用消息推送', 'App Notifications'),
                      DisplayLabels.t('管理设备接收的通知渠道', 'Manage notification channels'),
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
                      const SizedBox(height: 12),
                      WsButton(
                        DisplayLabels.t('发送消息', 'Send Message'),
                        tone: WsButtonTone.ghost,
                        expand: true,
                        onPressed: () => _showPushMessageDialog(context),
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
                    SectionHead(DisplayLabels.t('快捷交互', 'Quick Controls')),
                    Row(
                      children: [
                        Expanded(
                          child: WsButton(
                            state.findingDevice
                                ? DisplayLabels.t('停止查找', 'Stop Finding')
                                : DisplayLabels.t('查找设备', 'Find Device'),
                            tone: WsButtonTone.ghost,
                            enabled: caps?.findDevice == true,
                            expand: true,
                            onPressed: () => controller.setFindDevice(!state.findingDevice),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: WsButton(
                            state.cameraMode
                                ? DisplayLabels.t('退出拍照', 'Exit Camera')
                                : DisplayLabels.t('遥控拍照', 'Remote Camera'),
                            tone: WsButtonTone.ghost,
                            enabled: caps?.camera == true,
                            expand: true,
                            onPressed: () => controller.setCameraMode(!state.cameraMode),
                          ),
                        ),
                      ],
                    ),
                    if (state.lastShutterText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: HintText(state.lastShutterText),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showPushMessageDialog(BuildContext context) async {
    final titleCtrl = TextEditingController(text: 'FitKeep');
    final bodyCtrl = TextEditingController(
      text: DisplayLabels.t('记得按时喝水，保持活力', 'Time to drink water and stay hydrated'),
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(DisplayLabels.t('消息推送', 'Message Push')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(labelText: DisplayLabels.t('标题', 'Title')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: bodyCtrl,
              decoration: InputDecoration(labelText: DisplayLabels.t('消息内容', 'Message')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(DisplayLabels.t('取消', 'Cancel')),
          ),
          TextButton(
            onPressed: () {
              final body = bodyCtrl.text.trim();
              final title = titleCtrl.text.trim();
              if (body.isNotEmpty) {
                Navigator.of(dialogContext).pop();
                controller.pushMessage(title: title.isEmpty ? 'FitKeep' : title, body: body);
              }
            },
            child: Text(DisplayLabels.t('发送', 'Send')),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    bodyCtrl.dispose();
  }
}

// ============================================================================
// 5. Device Management Secondary Page (High-Risk Actions with Confirmation)
// ============================================================================
class DeviceManagementPage extends StatelessWidget {
  const DeviceManagementPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final active = state.sessions
            .where((c) => c.snapshot.sessionKey == state.currentSessionKey)
            .firstOrNull;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('设备管理', 'Device Management'),
          darkTheme: state.darkTheme,
          child: Builder(
            builder: (context) {
              final palette = WsThemeScope.of(context);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  WsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHead(DisplayLabels.t('设备信息', 'Device Info')),
                        _kv(
                          palette,
                          DisplayLabels.t('设备名称', 'Device Name'),
                          active != null
                              ? DisplayLabels.displayText(active.name, active.snapshot.deviceId)
                              : DisplayLabels.t('未连接', 'Not Connected'),
                        ),
                        _kv(
                          palette,
                          'MAC / ID',
                          active?.snapshot.mac ?? active?.snapshot.deviceId ?? '--',
                        ),
                        _kv(
                          palette,
                          DisplayLabels.t('固件版本', 'Firmware'),
                          DisplayLabels.sanitizeText(active?.snapshot.state.deviceInfo?.firmwareVersion) ?? '--',
                        ),
                        _kv(
                          palette,
                          DisplayLabels.t('电量', 'Battery'),
                          active?.snapshot.state.battery?.percent != null
                              ? '${active!.snapshot.state.battery!.percent}%'
                              : '--',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  WsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHead(
                          DisplayLabels.t('连接与电源操作', 'Connection & Power'),
                          DisplayLabels.t('断开、重启或重置设备前将弹出二次确认', 'Confirmation required before destructive actions'),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: WsButton(
                                DisplayLabels.t('断开连接', 'Disconnect'),
                                tone: WsButtonTone.ghost,
                                onPressed: controller.disconnectCurrent,
                                expand: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: WsButton(
                                DisplayLabels.t('重启设备', 'Reboot'),
                                tone: WsButtonTone.ghost,
                                onPressed: () => controller.requestHighRisk(HighRiskAction.reboot),
                                expand: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: WsButton(
                                DisplayLabels.t('解除绑定', 'Unbind'),
                                tone: WsButtonTone.danger,
                                onPressed: () => controller.requestHighRisk(HighRiskAction.unbind),
                                expand: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: WsButton(
                                DisplayLabels.t('恢复出厂', 'Factory Reset'),
                                tone: WsButtonTone.danger,
                                onPressed: () => controller.requestHighRisk(HighRiskAction.factoryReset),
                                expand: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _kv(WsPalette palette, String key, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(key, style: TextStyle(color: palette.text2, fontSize: 12.5)),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.text1, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
