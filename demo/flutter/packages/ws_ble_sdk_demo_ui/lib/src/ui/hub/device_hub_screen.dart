import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/device_category.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class DeviceHubScreen extends StatelessWidget {
  const DeviceHubScreen({
    super.key,
    required this.controller,
    required this.onOpenCategory,
  });

  final WSBleDemoController controller;
  final ValueChanged<DeviceCategory> onOpenCategory;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final byCat = <DeviceCategory, List<SessionCard>>{};
    for (final card in state.sessions) {
      final cat = DeviceCategory.fromDeviceType(card.snapshot.deviceType);
      byCat.putIfAbsent(cat, () => []).add(card);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if ((!state.permissionsGranted || state.permissionDenied) && !state.permissionGuideDismissed) ...[
          WsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  DisplayLabels.t('蓝牙权限', 'Bluetooth Permission'),
                  DisplayLabels.t('扫描与连接前需要授予蓝牙权限', 'Bluetooth permission is required before scanning or connecting'),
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
          const SizedBox(height: 12),
        ],

        // 1. Full-Width Hero Card: Smart Watch & Band
        _CategoryHeroCard(
          category: DeviceCategory.watch,
          sessions: byCat[DeviceCategory.watch] ?? const [],
          selected: state.activeCategory == DeviceCategory.watch,
          imageHeight: 148,
          onTap: () => onOpenCategory(DeviceCategory.watch),
        ),
        const SizedBox(height: 12),

        // 2. Two-Column Row: Smart Ring (68px) + Screenless Band (108px)
        Row(
          children: [
            Expanded(
              child: _CategoryTileCard(
                category: DeviceCategory.ring,
                sessions: byCat[DeviceCategory.ring] ?? const [],
                selected: state.activeCategory == DeviceCategory.ring,
                imageHeight: 68,
                onTap: () => onOpenCategory(DeviceCategory.ring),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CategoryTileCard(
                category: DeviceCategory.screenlessBand,
                sessions: byCat[DeviceCategory.screenlessBand] ?? const [],
                selected: state.activeCategory == DeviceCategory.screenlessBand,
                imageHeight: 108,
                onTap: () => onOpenCategory(DeviceCategory.screenlessBand),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CategoryHeroCard extends StatelessWidget {
  const _CategoryHeroCard({
    required this.category,
    required this.sessions,
    required this.selected,
    required this.imageHeight,
    required this.onTap,
  });

  final DeviceCategory category;
  final List<SessionCard> sessions;
  final bool selected;
  final double imageHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final readyList = sessions.where((c) => c.snapshot.state.phase == WSSessionPhase.ready).toList();
    final primary = readyList.isNotEmpty ? readyList.first : (sessions.isNotEmpty ? sessions.first : null);
    final borderColor = selected ? palette.primary : palette.border;
    final trailingText = readyList.length > 1
        ? DisplayLabels.t('${readyList.length} 台在线 ›', '${readyList.length} Online ›')
        : primary != null
            ? '${DisplayLabels.displayText(primary.name, primary.snapshot.deviceId)} ›'
            : DisplayLabels.t('进入模块 ›', 'Open ›');

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.title(),
                          style: TextStyle(color: palette.text1, fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category.subtitle(),
                          style: TextStyle(color: palette.text3, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    trailingText,
                    style: TextStyle(color: palette.primary, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: imageHeight,
                child: Image.asset(
                  category.assetPath,
                  package: DeviceCategory.assetPackage,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 8),
              if (readyList.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.emerald,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '● ${readyList.take(2).map((card) {
                      final name = DisplayLabels.displayText(card.name, card.snapshot.deviceId);
                      final bat = card.snapshot.state.battery?.percent;
                      return bat == null ? name : '$name ($bat%)';
                    }).join(' · ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                )
              else
                WsPill(
                  DisplayLabels.t('未连接 · 点击预览', 'Not Connected · Preview'),
                  color: palette.text2,
                  background: palette.subtle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTileCard extends StatelessWidget {
  const _CategoryTileCard({
    required this.category,
    required this.sessions,
    required this.selected,
    required this.imageHeight,
    required this.onTap,
  });

  final DeviceCategory category;
  final List<SessionCard> sessions;
  final bool selected;
  final double imageHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final readyList = sessions.where((c) => c.snapshot.state.phase == WSSessionPhase.ready).toList();
    final primary = readyList.isNotEmpty ? readyList.first : (sessions.isNotEmpty ? sessions.first : null);
    final borderColor = selected ? palette.primary : palette.border;

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.title(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: palette.text1, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category.subtitle(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: palette.text3, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  if (readyList.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    WsPill(
                      readyList.length > 1
                          ? '${readyList.length}'
                          : (primary?.snapshot.state.battery?.percent != null
                              ? '${primary!.snapshot.state.battery!.percent}%'
                              : '●'),
                      color: palette.emerald,
                      background: palette.emeraldSoft,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 114,
                child: Center(
                  child: SizedBox(
                    height: imageHeight,
                    child: Image.asset(
                      category.assetPath,
                      package: DeviceCategory.assetPackage,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (readyList.isNotEmpty && primary != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: palette.emerald,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '● ${DisplayLabels.displayText(primary.name, primary.snapshot.deviceId)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                )
              else
                WsPill(
                  DisplayLabels.t('未连接', 'Offline'),
                  color: palette.text2,
                  background: palette.subtle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
