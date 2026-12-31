import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../sdk/device_category.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

enum ScanDeviceTypeFilter {
  all,
  watch,
  ring,
  screenlessBand,
  glasses;

  String get icon => switch (this) {
        ScanDeviceTypeFilter.all => '',
        ScanDeviceTypeFilter.watch => '⌚',
        ScanDeviceTypeFilter.ring => '💍',
        ScanDeviceTypeFilter.screenlessBand => '〰️',
        ScanDeviceTypeFilter.glasses => '👓',
      };

  String get title => switch (this) {
        ScanDeviceTypeFilter.all => DisplayLabels.t('全部', 'All'),
        ScanDeviceTypeFilter.watch => DisplayLabels.t('手表', 'Watch'),
        ScanDeviceTypeFilter.ring => DisplayLabels.t('戒指', 'Ring'),
        ScanDeviceTypeFilter.screenlessBand => DisplayLabels.t('无屏手环', 'Band'),
        ScanDeviceTypeFilter.glasses => DisplayLabels.t('眼镜', 'Glasses'),
      };

  bool matches(WSDeviceType type) => switch (this) {
        ScanDeviceTypeFilter.all => true,
        ScanDeviceTypeFilter.watch => type == WSDeviceType.watch || type == WSDeviceType.band,
        ScanDeviceTypeFilter.ring => type == WSDeviceType.ring,
        ScanDeviceTypeFilter.screenlessBand => type == WSDeviceType.screenlessBand,
        ScanDeviceTypeFilter.glasses => type == WSDeviceType.glasses,
      };
}

List<WSScanDevice> filterScanDevices(
  List<WSScanDevice> devices, {
  required ScanDeviceTypeFilter typeFilter,
  required String nameQuery,
  required bool hideUnnamed,
}) {
  final q = nameQuery.trim().toLowerCase();
  return devices.where((device) {
    final cleanName = DisplayLabels.sanitizeText(device.name);
    if (hideUnnamed && cleanName == null) return false;
    if (!typeFilter.matches(device.deviceType)) return false;
    if (q.isNotEmpty) {
      final nameHit = cleanName?.toLowerCase().contains(q) == true;
      final macHit = device.mac?.toLowerCase().contains(q) == true;
      final idHit = device.deviceId.toLowerCase().contains(q);
      if (!nameHit && !macHit && !idHit) return false;
    }
    return true;
  }).toList();
}

class ScanDevicePage extends StatefulWidget {
  const ScanDevicePage({
    super.key,
    required this.controller,
    required this.onConnect,
  });

  final WSBleDemoController controller;
  final ValueChanged<WSScanDevice> onConnect;

  @override
  State<ScanDevicePage> createState() => _ScanDevicePageState();
}

class _ScanDevicePageState extends State<ScanDevicePage> {
  final TextEditingController _searchController = TextEditingController();
  ScanDeviceTypeFilter _typeFilter = ScanDeviceTypeFilter.all;
  String _nameQuery = '';
  bool _hideUnnamed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.startScan();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    widget.controller.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.ui;
        final palette = state.darkTheme ? WsPalette.dark : WsPalette.light;
        final allDevices = state.scanDevices;
        final hasGlasses = allDevices.any((d) => d.deviceType == WSDeviceType.glasses);
        final visibleTypes = (hasGlasses || _typeFilter == ScanDeviceTypeFilter.glasses)
            ? ScanDeviceTypeFilter.values
            : const [
                ScanDeviceTypeFilter.all,
                ScanDeviceTypeFilter.watch,
                ScanDeviceTypeFilter.ring,
                ScanDeviceTypeFilter.screenlessBand,
              ];
        final filteredDevices = filterScanDevices(
          allDevices,
          typeFilter: _typeFilter,
          nameQuery: _nameQuery,
          hideUnnamed: _hideUnnamed,
        );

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
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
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
                                      DisplayLabels.t('← 返回', '← Back'),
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
                                    DisplayLabels.t('扫描附近设备', 'Scan Nearby Devices'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.text1,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                WsButton(
                                  state.scanning
                                      ? DisplayLabels.t('停止', 'Stop')
                                      : DisplayLabels.t('重扫', 'Rescan'),
                                  tone: WsButtonTone.ghost,
                                  onPressed: state.scanning
                                      ? widget.controller.stopScan
                                      : widget.controller.startScan,
                                ),
                              ],
                            ),
                          ),
                          // Name / MAC Filter
                          TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => _nameQuery = v),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: palette.card,
                              hintText: DisplayLabels.t('搜索设备名称或 MAC', 'Filter by device name or MAC'),
                              hintStyle: TextStyle(color: palette.text3, fontSize: 13),
                              prefixIcon: Icon(Icons.search_rounded, size: 18, color: palette.text3),
                              suffixIcon: _nameQuery.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(Icons.close_rounded, size: 18, color: palette.text3),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _nameQuery = '');
                                      },
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: palette.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: palette.border),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Device Type Filter Chips
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: visibleTypes.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final item = visibleTypes[idx];
                                final selected = _typeFilter == item;
                                final count = filterScanDevices(
                                  allDevices,
                                  typeFilter: item,
                                  nameQuery: _nameQuery,
                                  hideUnnamed: _hideUnnamed,
                                ).length;
                                return GestureDetector(
                                  onTap: () => setState(() => _typeFilter = item),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: selected ? palette.primary : palette.card,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: selected ? Colors.transparent : palette.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (item.icon.isNotEmpty) ...[
                                          Text(item.icon, style: const TextStyle(fontSize: 12)),
                                          const SizedBox(width: 4),
                                        ],
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            color: selected ? Colors.white : palette.text1,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (count > 0) ...[
                                          const SizedBox(width: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? Colors.white.withValues(alpha: 0.22)
                                                  : palette.subtle,
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '$count',
                                              style: TextStyle(
                                                color: selected ? Colors.white : palette.text2,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Status + Hide Unnamed Toggle
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  state.scanning
                                      ? DisplayLabels.t(
                                          '正在扫描… 显示 ${filteredDevices.length}/${allDevices.length} 台',
                                          'Scanning… ${filteredDevices.length}/${allDevices.length} shown',
                                        )
                                      : DisplayLabels.t(
                                          '已停止 · 显示 ${filteredDevices.length}/${allDevices.length} 台',
                                          'Stopped · ${filteredDevices.length}/${allDevices.length} shown',
                                        ),
                                  style: TextStyle(color: palette.text2, fontSize: 12),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _hideUnnamed = !_hideUnnamed),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _hideUnnamed ? palette.primarySoft : palette.card,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: _hideUnnamed ? Colors.transparent : palette.border,
                                    ),
                                  ),
                                  child: Text(
                                    '${_hideUnnamed ? '✓ ' : ''}${DisplayLabels.t('隐藏未命名', 'Named Only')}',
                                    style: TextStyle(
                                      color: _hideUnnamed ? palette.primary : palette.text2,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: allDevices.isEmpty
                                ? Center(
                                    child: Text(
                                      state.scanning
                                          ? DisplayLabels.t('正在搜索附近设备…', 'Searching nearby devices…')
                                          : DisplayLabels.t('暂未发现设备', 'No devices found yet'),
                                      style: TextStyle(color: palette.text3),
                                    ),
                                  )
                                : filteredDevices.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              DisplayLabels.t(
                                                '已发现 ${allDevices.length} 台附近设备，当前筛选条件下无匹配项',
                                                '${allDevices.length} nearby device(s) found, none match current filters',
                                              ),
                                              style: TextStyle(color: palette.text2, fontSize: 13),
                                              textAlign: TextAlign.center,
                                            ),
                                            const SizedBox(height: 12),
                                            WsButton(
                                              DisplayLabels.t('清除全部筛选', 'Reset Filters'),
                                              tone: WsButtonTone.soft,
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {
                                                  _typeFilter = ScanDeviceTypeFilter.all;
                                                  _nameQuery = '';
                                                  _hideUnnamed = false;
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.only(bottom: 24),
                                        itemCount: filteredDevices.length,
                                        itemBuilder: (context, index) {
                                          final device = filteredDevices[index];
                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 8),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                              decoration: BoxDecoration(
                                                color: palette.card,
                                                borderRadius: BorderRadius.circular(14),
                                                border: Border.all(color: palette.border),
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 44,
                                                    height: 44,
                                                    padding: const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: palette.subtle,
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Image.asset(
                                                      DeviceCategory.fromDeviceType(device.deviceType).singleAssetPath,
                                                      package: DeviceCategory.assetPackage,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Flexible(
                                                              child: Text(
                                                                DisplayLabels.displayText(
                                                                  device.name,
                                                                  DisplayLabels.t('未命名设备', 'Unnamed Device'),
                                                                ),
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: TextStyle(
                                                                  color: palette.text1,
                                                                  fontWeight: FontWeight.w700,
                                                                  fontSize: 15,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(width: 6),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                                              decoration: BoxDecoration(
                                                                color: palette.primarySoft,
                                                                borderRadius: BorderRadius.circular(999),
                                                              ),
                                                              child: Text(
                                                                DisplayLabels.deviceType(device.deviceType),
                                                                style: TextStyle(
                                                                  color: palette.primary,
                                                                  fontSize: 10,
                                                                  fontWeight: FontWeight.w700,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(height: 3),
                                                        Text(
                                                          '${device.mac ?? device.deviceId} · ${device.rssi} dBm',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(color: palette.text2, fontSize: 12),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  WsButton(
                                                    DisplayLabels.t('连接', 'Connect'),
                                                    onPressed: () {
                                                      Navigator.of(context).pop();
                                                      widget.onConnect(device);
                                                    },
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
