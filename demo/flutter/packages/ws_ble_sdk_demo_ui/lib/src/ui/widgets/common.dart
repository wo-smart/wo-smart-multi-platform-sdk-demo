import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';

class WsCard extends StatelessWidget {
  const WsCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SectionHead extends StatelessWidget {
  const SectionHead(this.title, [this.subtitle, this.trailing, Key? key]) : super(key: key);

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: palette.text1, fontSize: 16, fontWeight: FontWeight.w700)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: TextStyle(color: palette.text2, fontSize: 12)),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class HintText extends StatelessWidget {
  const HintText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: TextStyle(color: palette.text2, fontSize: 12.5, height: 1.45)),
    );
  }
}

enum WsButtonTone { primary, ghost, danger, success }

class WsButton extends StatelessWidget {
  const WsButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.tone = WsButtonTone.primary,
    this.enabled = true,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final WsButtonTone tone;
  final bool enabled;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final (bg, fg, border) = switch (tone) {
      WsButtonTone.primary => (palette.primary, Colors.white, palette.primary),
      WsButtonTone.ghost => (palette.subtle, palette.text1, palette.borderStrong),
      WsButtonTone.danger => (palette.coralSoft, palette.coral, palette.coral.withValues(alpha: 0.3)),
      WsButtonTone.success => (palette.emerald, Colors.white, palette.emerald),
    };
    final child = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            alignment: expand ? Alignment.center : null,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

class WsPill extends StatelessWidget {
  const WsPill(this.label, {super.key, this.color, this.background});

  final String label;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? palette.subtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color ?? palette.text2, fontSize: 12, fontWeight: FontWeight.w600, height: 1.15),
          ),
        ],
      ),
    );
  }
}

class CapabilityChip extends StatelessWidget {
  const CapabilityChip({super.key, required this.label, required this.access});

  final String label;
  final WSFeatureAccess? access;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final level = CapabilityGate.level(access);
    final (dot, text, strike) = switch (level) {
      FeatureAccessLevel.readWrite => (palette.emerald, palette.text1, false),
      FeatureAccessLevel.writeOnly => (palette.amber, palette.text1, false),
      FeatureAccessLevel.readOnly => (palette.sky, palette.text1, false),
      FeatureAccessLevel.unsupported => (palette.text3, palette.text3, true),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.subtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            '$label · ${CapabilityGate.label(access)}',
            style: TextStyle(
              color: text,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              decoration: strike ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
  }
}

class SegmentedPills extends StatelessWidget {
  const SegmentedPills({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: palette.subtle, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == index ? palette.card : palette.card.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      color: i == index ? palette.primary : palette.text2,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MedicalDisclaimerBanner extends StatelessWidget {
  const MedicalDisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.subtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: palette.text3),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              DisplayLabels.t(
                '以上健康与运动数据仅供日常健康参考，不可作为医疗诊断或治疗依据',
                'Health and fitness data is for general wellness reference only and is not intended for medical diagnosis or treatment.',
              ),
              style: TextStyle(color: palette.text3, fontSize: 11, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class SecondaryPageScaffold extends StatelessWidget {
  const SecondaryPageScaffold({
    super.key,
    required this.title,
    required this.darkTheme,
    required this.child,
    this.backLabel,
    this.trailing,
  });

  final String title;
  final bool darkTheme;
  final Widget child;
  final String? backLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = darkTheme ? WsPalette.dark : WsPalette.light;
    return Theme(
      data: wsMaterialTheme(darkTheme),
      child: WsThemeScope(
        palette: palette,
        dark: darkTheme,
        child: Scaffold(
          backgroundColor: palette.canvas,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                                backLabel ?? DisplayLabels.t('← 返回', '← Back'),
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
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.text1,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (trailing != null)
                            trailing!
                          else
                            const SizedBox(width: 64),
                        ],
                      ),
                    ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MenuRowItem {
  const MenuRowItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback onTap;
  final bool enabled;
}

class GroupedMenuCard extends StatelessWidget {
  const GroupedMenuCard({
    super.key,
    required this.items,
    this.header,
  });

  final List<MenuRowItem> items;
  final String? header;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              header!,
              style: TextStyle(
                color: palette.text2,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        WsCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 54,
                    endIndent: 16,
                    color: palette.border,
                  ),
                _buildRow(palette, items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(WsPalette palette, MenuRowItem item) {
    return Opacity(
      opacity: item.enabled ? 1 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: item.enabled ? item.onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: item.iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, size: 18, color: item.iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.text1,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.subtitle != null && item.subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.text3, fontSize: 11.5),
                          ),
                        ),
                    ],
                  ),
                ),
                if (item.trailingText != null && item.trailingText!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    item.trailingText!,
                    style: TextStyle(
                      color: palette.text2,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, size: 18, color: palette.text3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
