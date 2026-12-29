import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../controller/demo_controller.dart';
import '../controller/demo_models.dart';
import '../sdk/device_category.dart';
import '../sdk/display_labels.dart';
import '../theme/ws_theme.dart';
import 'hub/device_hub_screen.dart';
import 'me/me_tab_page.dart';
import 'scan/scan_device_page.dart';
import 'widgets/common.dart';
import 'workspace/category_workspace_screen.dart';
import 'workspace/sport_detail_page.dart';

/// 官方 Demo UI Kit 统一入口。宿主 App 只需展示本页面。
class WSBleDemoHomePage extends StatefulWidget {
  const WSBleDemoHomePage({super.key});

  @override
  State<WSBleDemoHomePage> createState() => _WSBleDemoHomePageState();
}

class _WSBleDemoHomePageState extends State<WSBleDemoHomePage> {
  late final WSBleDemoController _controller;
  DemoTab _tab = DemoTab.hub;
  bool _dialogBusy = false;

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
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(DisplayLabels.t('取消', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(DisplayLabels.t('强制绑定', 'Force Bind')),
              ),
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
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(DisplayLabels.t('取消', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, textController.text),
                child: Text(DisplayLabels.t('重试鉴权', 'Retry Auth')),
              ),
            ],
          ),
        );
        textController.dispose();
        await _controller.submitPassword(password);
      } else if (state.confirmRequest != null) {
        final request = state.confirmRequest!;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(request.title),
            content: Text(request.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(DisplayLabels.t('取消', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(DisplayLabels.t('确认', 'Confirm')),
              ),
            ],
          ),
        );
        await _controller.resolveHighRisk(confirmed == true);
      } else if (state.resetCursorConfirm) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(DisplayLabels.t('全量同步', 'Full Sync')),
            content: Text(
              DisplayLabels.t(
                '将清除本地同步进度并立即重新拉取全部历史数据，是否继续？',
                'This will clear local sync progress and immediately re-pull all historical data. Continue?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(DisplayLabels.t('取消', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(DisplayLabels.t('开始全量同步', 'Start Full Sync')),
              ),
            ],
          ),
        );
        await _controller.resolveResetCursor(confirmed == true);
      }
    } finally {
      _dialogBusy = false;
    }
  }

  Future<void> _openScanPage() async {
    if (!_controller.ui.permissionsGranted) {
      await _controller.requestPermissions();
      if (!_controller.ui.permissionsGranted || !mounted) return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ScanDevicePage(
          controller: _controller,
          onConnect: (device) {
            final cat = DeviceCategory.fromDeviceType(device.deviceType);
            _controller.connect(device);
            _controller.selectCategory(cat);
            setState(() => _tab = DemoTab.workspace);
          },
        ),
      ),
    );
  }

  void _openSportDetail(WSSportRecord record, String deviceName) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SportDetailPage(
          record: record,
          deviceName: deviceName,
          darkTheme: _controller.ui.darkTheme,
        ),
      ),
    );
  }

  void _openCategory(DeviceCategory category) {
    _controller.selectCategory(category);
    setState(() => _tab = DemoTab.workspace);
  }

  void _openMeProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ProfileEditorPage(controller: _controller),
      ),
    );
  }

  void _selectTab(DemoTab tab) {
    setState(() => _tab = tab);
    if (tab == DemoTab.workspace) {
      _controller.loadHealthDashboard();
    }
  }

  String _bluetoothLabel(WSBleAdapterState adapter, int online) {
    return switch (adapter) {
      WSBleAdapterState.poweredOn =>
        DisplayLabels.t('蓝牙已开启 · $online 台在线', 'Bluetooth On · $online Online'),
      WSBleAdapterState.poweredOff => DisplayLabels.t('系统蓝牙已关闭', 'Bluetooth Off'),
      WSBleAdapterState.unauthorized => DisplayLabels.t('缺少蓝牙权限', 'Permission Required'),
      WSBleAdapterState.unknown => DisplayLabels.t('蓝牙状态未知', 'Bluetooth Unknown'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.ui;
    final palette = state.darkTheme ? WsPalette.dark : WsPalette.light;
    final online = state.sessions.where((card) => card.snapshot.state.phase == WSSessionPhase.ready).length;
    final btOn = state.adapterState == WSBleAdapterState.poweredOn;
    final btText = _bluetoothLabel(state.adapterState, online);
    final pageTitle = switch (_tab) {
      DemoTab.hub => DisplayLabels.t('设备', 'Devices'),
      DemoTab.workspace => state.activeCategory.title(),
      DemoTab.me => DisplayLabels.t('我的', 'Me'),
    };
    final isMeTab = _tab == DemoTab.me;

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
                        // Top Bar: Title + Bluetooth pill + "+ 扫描" + EN/中 + Light/Dark
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pageTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: palette.text1,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (!isMeTab) ...[
                                      const SizedBox(height: 4),
                                      GestureDetector(
                                        onTap: () => _controller.toast(btText),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: btOn ? palette.emeraldSoft : palette.coralSoft,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: btOn ? palette.emerald : palette.coral,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                btText,
                                                style: TextStyle(
                                                  color: btOn ? palette.emerald : palette.coral,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!isMeTab) ...[
                                const SizedBox(width: 8),
                                WsButton(
                                  DisplayLabels.t('＋ 扫描', '+ Scan'),
                                  onPressed: _openScanPage,
                                ),
                              ],
                              const SizedBox(width: 7),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    DisplayLabels.isEnglish = !DisplayLabels.isEnglish;
                                  });
                                },
                                child: Container(
                                  height: 36,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: palette.card,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: palette.border),
                                  ),
                                  child: Text(
                                    DisplayLabels.isEnglish ? '中' : 'EN',
                                    style: TextStyle(
                                      color: palette.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              GestureDetector(
                                onTap: _controller.toggleDarkTheme,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: palette.card,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: palette.border),
                                  ),
                                  child: Icon(
                                    state.darkTheme ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                                    size: 18,
                                    color: palette.text1,
                                    semanticLabel: DisplayLabels.t('切换深浅色', 'Toggle Theme'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 92),
                            child: switch (_tab) {
                              DemoTab.hub => DeviceHubScreen(
                                  controller: _controller,
                                  onOpenCategory: _openCategory,
                                ),
                              DemoTab.workspace => CategoryWorkspaceScreen(
                                  controller: _controller,
                                  onOpenScan: _openScanPage,
                                  onOpenSportDetail: _openSportDetail,
                                  onOpenMeProfile: _openMeProfile,
                                ),
                              DemoTab.me => MeTabPage(
                                  controller: _controller,
                                  onLanguageChanged: () => setState(() {}),
                                ),
                            },
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: _FloatingThreeTabNav(
                        tab: _tab,
                        state: state,
                        onlineCount: online,
                        onSelect: _selectTab,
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
}

class _FloatingThreeTabNav extends StatelessWidget {
  const _FloatingThreeTabNav({
    required this.tab,
    required this.state,
    required this.onlineCount,
    required this.onSelect,
  });

  final DemoTab tab;
  final DemoUiState state;
  final int onlineCount;
  final ValueChanged<DemoTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final cat = state.activeCategory;
    final catSessions = state.sessions
        .where((c) => DeviceCategory.fromDeviceType(c.snapshot.deviceType) == cat)
        .toList();
    final active = catSessions
            .where((c) => c.snapshot.sessionKey == state.currentSessionKey)
            .firstOrNull ??
        catSessions.firstOrNull;
    final isOnline = active != null && active.snapshot.state.phase == WSSessionPhase.ready;
    final tab2Title = active != null
        ? '${cat.shortTitle()} · ${DisplayLabels.displayText(active.name, active.snapshot.deviceId)}'
        : cat.title();
    final tab2Sub = isOnline
        ? () {
            final bat = active.snapshot.state.battery?.percent;
            return DisplayLabels.t('已连接', 'Online') + (bat != null ? ' · $bat%' : '');
          }()
        : DisplayLabels.t('未连接 · 预览', 'Offline');

    final hubActive = tab == DemoTab.hub;
    final wsActive = tab == DemoTab.workspace;
    final meActive = tab == DemoTab.me;

    return Container(
      height: 68,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: palette.elevated,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.borderStrong),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Tab 1: Devices Hub
          Expanded(
            flex: 82,
            child: GestureDetector(
              onTap: () => onSelect(DemoTab.hub),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: hubActive ? palette.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.grid_view_rounded,
                      size: 18,
                      color: hubActive ? Colors.white : palette.text2,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DisplayLabels.t('设备', 'Devices'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hubActive ? Colors.white : palette.text1,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),

          // Tab 2: Active Category Workspace (Wider & Highlighted)
          Expanded(
            flex: 142,
            child: GestureDetector(
              onTap: () => onSelect(DemoTab.workspace),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: wsActive ? palette.primary : palette.primarySoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(cat.emoji, style: const TextStyle(fontSize: 17)),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tab2Title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: wsActive ? Colors.white : palette.text1,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isOnline) ...[
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: wsActive ? const Color(0xFF34D399) : palette.emerald,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  tab2Sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: wsActive
                                        ? Colors.white.withValues(alpha: 0.92)
                                        : palette.text1.withValues(alpha: 0.78),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),

          // Tab 3: Me
          Expanded(
            flex: 82,
            child: GestureDetector(
              onTap: () => onSelect(DemoTab.me),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: meActive ? palette.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_rounded,
                      size: 18,
                      color: meActive ? Colors.white : palette.text2,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DisplayLabels.t('我的', 'Me'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: meActive ? Colors.white : palette.text1,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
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
