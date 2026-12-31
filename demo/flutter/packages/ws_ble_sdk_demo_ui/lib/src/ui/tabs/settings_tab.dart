import 'package:material_ui/material_ui.dart';

import '../../controller/demo_controller.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../me/me_tab_page.dart';
import '../widgets/common.dart';
import '../workspace/device_settings_pages.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({
    super.key,
    required this.controller,
    this.scrollable = true,
    this.onOpenMeProfile,
  });

  final WSBleDemoController controller;
  final bool scrollable;
  final VoidCallback? onOpenMeProfile;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  int _selectedWatchFace = 0;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  void _openProfile(BuildContext context) {
    if (widget.onOpenMeProfile != null) {
      widget.onOpenMeProfile!();
    } else {
      _push(context, ProfileEditorPage(controller: widget.controller));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final caps = state.capabilities;
    final showAlarm = caps == null ||
        CapabilityGate.canRead(caps.alarm) ||
        CapabilityGate.canWrite(caps.alarm);

    final watchFaces = [
      (DisplayLabels.t('极简数字', 'Minimal'), const [Color(0xFF1E3A8A), Color(0xFF3B82F6)], '09:41'),
      (DisplayLabels.t('活力运动', 'Sport'), const [Color(0xFF065F46), Color(0xFF10B981)], '8,420'),
      (DisplayLabels.t('星夜指针', 'Classic'), const [Color(0xFF312E81), Color(0xFF7C3AED)], '10:10'),
    ];

    final children = <Widget>[
      // 1. Quick Actions Grid
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.55,
        children: [
          _tile(
            palette,
            Icons.schedule_rounded,
            DisplayLabels.t('一键对时', 'Sync Time'),
            DisplayLabels.t('同步手机当前时间', 'Sync phone time'),
            controller.syncTime,
          ),
          _tile(
            palette,
            Icons.phonelink_ring_rounded,
            state.findingDevice ? DisplayLabels.t('停止查找', 'Stop Finding') : DisplayLabels.t('查找设备', 'Find Device'),
            caps?.findDevice == true
                ? DisplayLabels.t('震动或响铃提示', 'Vibrate or ring')
                : DisplayLabels.t('当前设备不支持', 'Not supported'),
            () => controller.setFindDevice(!state.findingDevice),
            enabled: caps?.findDevice == true,
          ),
          _tile(
            palette,
            Icons.photo_camera_rounded,
            state.cameraMode ? DisplayLabels.t('退出拍照', 'Exit Camera') : DisplayLabels.t('遥控拍照', 'Remote Camera'),
            caps?.camera == true
                ? (state.lastShutterText.isEmpty ? DisplayLabels.t('点击开启快门', 'Open remote shutter') : state.lastShutterText)
                : DisplayLabels.t('当前设备不支持', 'Not supported'),
            () => controller.setCameraMode(!state.cameraMode),
            enabled: caps?.camera == true,
          ),
          _tile(
            palette,
            Icons.notifications_active_rounded,
            DisplayLabels.t('消息推送', 'Message Push'),
            caps?.notifications == true
                ? DisplayLabels.t('向手表发送消息提醒', 'Send a message alert to watch')
                : DisplayLabels.t('当前设备不支持', 'Not supported'),
            () => controller.pushMessage(
              body: DisplayLabels.t('记得按时喝水，保持活力', 'Time to drink water and stay hydrated'),
            ),
            enabled: caps?.notifications == true,
          ),
        ],
      ),
      const SizedBox(height: 12),

      // 2. Watch Face Switcher Card
      WsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              DisplayLabels.t('表盘样式', 'Watch Faces'),
              DisplayLabels.t('选择当前表盘风格预览', 'Select a watch face style'),
              WsPill(watchFaces[_selectedWatchFace].$1, color: palette.primary, background: palette.primarySoft),
            ),
            Row(
              children: [
                for (var i = 0; i < watchFaces.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedWatchFace = i);
                        controller.toast(
                          DisplayLabels.t('已切换表盘样式：${watchFaces[i].$1}', 'Switched watch face: ${watchFaces[i].$1}'),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: watchFaces[i].$2,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _selectedWatchFace == i ? palette.primary : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              watchFaces[i].$3,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              watchFaces[i].$1,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // 3. Grouped Menu -> Secondary Settings Pages
      GroupedMenuCard(
        header: DisplayLabels.t('设备设置', 'Device Settings'),
        items: [
          if (showAlarm)
            MenuRowItem(
              icon: Icons.alarm_rounded,
              iconColor: palette.primary,
              title: DisplayLabels.t('闹钟管理', 'Alarms'),
              subtitle: DisplayLabels.t('新增、开关与删除设备闹钟', 'Manage device alarms'),
              trailingText: state.alarms.isEmpty ? null : '${state.alarms.length}',
              onTap: () => _push(context, AlarmsSettingsPage(controller: controller)),
            ),
          MenuRowItem(
            icon: Icons.display_settings_rounded,
            iconColor: palette.violet,
            title: DisplayLabels.t('屏幕与显示设置', 'Display & Screen'),
            subtitle: DisplayLabels.t('语言、时间制式、亮屏时长、抬腕亮屏与勿扰', 'Language, format, timeout, raise-to-wake & DND'),
            onTap: () => _push(context, DisplaySettingsPage(controller: controller)),
          ),
          MenuRowItem(
            icon: Icons.notifications_paused_rounded,
            iconColor: palette.emerald,
            title: DisplayLabels.t('健康与生活提醒', 'Health & Lifestyle Reminders'),
            subtitle: DisplayLabels.t('久坐提醒与喝水提醒', 'Sedentary & hydration reminders'),
            onTap: () => _push(context, RemindersSettingsPage(controller: controller)),
          ),
          MenuRowItem(
            icon: Icons.mark_chat_unread_rounded,
            iconColor: palette.sky,
            title: DisplayLabels.t('消息通知与交互', 'Notifications & Controls'),
            subtitle: DisplayLabels.t('应用通知渠道与遥控拍照设置', 'App channels & remote controls'),
            onTap: () => _push(context, NotificationsSettingsPage(controller: controller)),
          ),
          MenuRowItem(
            icon: Icons.person_outline_rounded,
            iconColor: palette.amber,
            title: DisplayLabels.t('个人资料与每日目标', 'Profile & Daily Goals'),
            subtitle: DisplayLabels.t('前往「我的」编辑身高体重与步数目标', 'Edit body metrics & daily goals'),
            trailingText: state.userProfile.nickname,
            onTap: () => _openProfile(context),
          ),
          MenuRowItem(
            icon: Icons.settings_power_rounded,
            iconColor: palette.coral,
            title: DisplayLabels.t('设备管理', 'Device Management'),
            subtitle: DisplayLabels.t('固件信息、断开连接、重启、解绑与恢复出厂', 'Device info, disconnect, reboot & reset'),
            onTap: () => _push(context, DeviceManagementPage(controller: controller)),
          ),
        ],
      ),
    ];

    if (!widget.scrollable) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: children,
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
        padding: const EdgeInsets.all(13),
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: palette.primary, size: 22),
              const Spacer(),
              Text(title, style: TextStyle(color: palette.text1, fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: palette.text3, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
