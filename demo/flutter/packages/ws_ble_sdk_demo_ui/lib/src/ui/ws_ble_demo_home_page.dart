import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../controller/demo_controller.dart';
import '../controller/demo_models.dart';
import '../sdk/display_labels.dart';
import '../theme/ws_theme.dart';
import 'tabs/device_tab.dart';
import 'tabs/health_tab.dart';
import 'tabs/measure_tab.dart';
import 'tabs/settings_tab.dart';

/// 官方 Demo UI Kit 统一入口。宿主 App 只需展示本页面。
class WSBleDemoHomePage extends StatefulWidget {
  const WSBleDemoHomePage({super.key});

  @override
  State<WSBleDemoHomePage> createState() => _WSBleDemoHomePageState();
}

class _WSBleDemoHomePageState extends State<WSBleDemoHomePage> {
  late final WSBleDemoController _controller;
  DemoTab _tab = DemoTab.device;
  bool _dialogBusy = false;
  bool _scanVisible = false;

  @override
  void initState() {
    super.initState();
    _controller = WSBleDemoController();
    _controller.addListener(_onChanged);
    _controller.bootstrap();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final snackbar = _controller.ui.snackbar;
    if (snackbar != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(snackbar)));
        _controller.consumeSnackbar();
      });
    }
    _maybeShowDialogs();
  }

  Future<void> _maybeShowDialogs() async {
    if (_dialogBusy || !mounted) return;
    final state = _controller.ui;
    if (state.forceBindPrompt == null &&
        state.passwordPrompt == null &&
        state.confirmRequest == null &&
        !state.resetCursorConfirm) {
      return;
    }
    _dialogBusy = true;
    try {
    if (state.forceBindPrompt != null) {
      final prompt = state.forceBindPrompt!;
      final accepted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(DisplayLabels.t('确认强制绑定', 'Confirm Force Bind')),
          content: Text(
            DisplayLabels.t(
              '${prompt.deviceLabel} 已被其他账号绑定。确认后将清除设备旧数据并绑定当前用户。',
              '${prompt.deviceLabel} is already bound to another account. Confirming will erase existing device data and bind to the current user.',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(DisplayLabels.t('强制绑定', 'Force Bind'))),
          ],
        ),
      );
      await _controller.confirmForceBind(accepted == true);
    } else if (state.passwordPrompt != null) {
      final prompt = state.passwordPrompt!;
      final textController = TextEditingController();
      final password = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(DisplayLabels.t('输入设备密码', 'Enter Device Password')),
          content: TextField(
            controller: textController,
            obscureText: true,
            decoration: InputDecoration(
              hintText: DisplayLabels.t(
                '${prompt.deviceLabel} 的连接密码',
                'Connection password for ${prompt.deviceLabel}',
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(context, textController.text), child: Text(DisplayLabels.t('重试鉴权', 'Retry Auth'))),
          ],
        ),
      );
      await _controller.submitPassword(password);
    } else if (state.confirmRequest != null) {
      final request = state.confirmRequest!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(request.title),
          content: Text(request.message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(DisplayLabels.t('确认', 'Confirm'))),
          ],
        ),
      );
      await _controller.resolveHighRisk(confirmed == true);
    } else if (state.resetCursorConfirm) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(DisplayLabels.t('重置同步游标', 'Reset Sync Cursor')),
          content: Text(
            DisplayLabels.t(
              '重置后下次同步将重新全量拉取健康数据，是否继续？',
              'After resetting, the next sync will perform a full health data pull. Continue?',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(DisplayLabels.t('取消', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(DisplayLabels.t('确认', 'Confirm'))),
          ],
        ),
      );
      await _controller.resolveResetCursor(confirmed == true);
    }
    } finally {
      _dialogBusy = false;
    }
  }

  Future<void> _openScan() async {
    setState(() => _scanVisible = true);
    await _controller.startScan();
  }

  Future<void> _closeScan() async {
    if (_scanVisible) {
      setState(() => _scanVisible = false);
    }
    await _controller.stopScan();
  }

  Future<void> _selectTab(DemoTab tab) async {
    if (tab != DemoTab.device) {
      await _closeScan();
    }
    setState(() => _tab = tab);
    if (tab == DemoTab.health) {
      await _controller.loadHealthDashboard();
      await _controller.queryHistory();
    } else if (tab == DemoTab.measure) {
      await _controller.loadSports(notifyIfMissing: false);
    } else if (tab == DemoTab.settings) {
      await _controller.loadSettings(notifyIfMissing: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.ui;
    final palette = state.darkTheme ? WsPalette.dark : WsPalette.light;
    final online = state.sessions.where((card) => card.snapshot.state.phase == WSSessionPhase.ready).length;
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
                child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _title(_tab),
                                  style: TextStyle(color: palette.text1, fontSize: 26, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: () => _controller.toast(
                                    '${DisplayLabels.adapter(state.adapterState)} · ${DisplayLabels.t('在线 $online 台', '$online Online')}',
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: state.adapterState == WSBleAdapterState.poweredOn
                                          ? palette.emeraldSoft
                                          : palette.amberSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${DisplayLabels.adapter(state.adapterState)} · $online ${DisplayLabels.t('在线', 'Online')}',
                                      style: TextStyle(
                                        color: state.adapterState == WSBleAdapterState.poweredOn
                                            ? palette.emerald
                                            : palette.amber,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                DisplayLabels.isEnglish = !DisplayLabels.isEnglish;
                              });
                            },
                            style: TextButton.styleFrom(
                              minimumSize: const Size(40, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              backgroundColor: palette.card,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: palette.border),
                              ),
                            ),
                            child: Text(
                              DisplayLabels.isEnglish ? '中' : 'EN',
                              style: TextStyle(color: palette.primary, fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: DisplayLabels.t('切换深浅色', 'Toggle Theme'),
                            onPressed: _controller.toggleDarkTheme,
                            icon: Icon(
                              state.darkTheme ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                              color: palette.text1,
                              semanticLabel: DisplayLabels.t('切换深浅色', 'Toggle Theme'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 92),
                        child: switch (_tab) {
                          DemoTab.device => DeviceTab(controller: _controller, onOpenScan: _openScan),
                          DemoTab.health => HealthTab(controller: _controller),
                          DemoTab.measure => MeasureTab(controller: _controller),
                          DemoTab.settings => SettingsTab(controller: _controller),
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: _BottomNav(tab: _tab, onSelect: _selectTab, palette: palette),
                ),
                if (_scanVisible)
                  Positioned.fill(
                    child: Stack(
                      children: [
                        GestureDetector(
                          onTap: _closeScan,
                          child: Container(color: Colors.black.withValues(alpha: 0.45)),
                        ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            height: MediaQuery.of(context).size.height * 0.72,
                            decoration: BoxDecoration(
                              color: palette.card,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                              border: Border.all(color: palette.border),
                            ),
                            child: ScanSheet(
                              controller: _controller,
                              onClose: _closeScan,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _title(DemoTab tab) {
    return switch (tab) {
      DemoTab.device => DisplayLabels.t('设备', 'Devices'),
      DemoTab.health => DisplayLabels.t('健康', 'Health'),
      DemoTab.measure => DisplayLabels.t('点测运动', 'Measure'),
      DemoTab.settings => DisplayLabels.t('设置交互', 'Settings'),
    };
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.tab, required this.onSelect, required this.palette});

  final DemoTab tab;
  final ValueChanged<DemoTab> onSelect;
  final WsPalette palette;

  @override
  Widget build(BuildContext context) {
    final items = [
      (DemoTab.device, Icons.watch_outlined, DisplayLabels.t('设备', 'Devices')),
      (DemoTab.health, Icons.monitor_heart_outlined, DisplayLabels.t('健康', 'Health')),
      (DemoTab.measure, Icons.favorite_outline, DisplayLabels.t('点测运动', 'Measure')),
      (DemoTab.settings, Icons.tune, DisplayLabels.t('设置交互', 'Settings')),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: tab == item.$1 ? palette.primarySoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.$2, size: 20, color: tab == item.$1 ? palette.primary : palette.text3),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
                        style: TextStyle(
                          color: tab == item.$1 ? palette.primary : palette.text3,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
