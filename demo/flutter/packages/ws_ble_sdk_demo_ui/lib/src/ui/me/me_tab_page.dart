import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/user_profile.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class ProfileAvatarCircle extends StatelessWidget {
  const ProfileAvatarCircle({
    super.key,
    required this.profile,
    this.size = 58,
  });

  final UserProfileData profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final preset = profile.avatarPreset;
    final path = profile.avatarFilePath;
    final hasValidFile = path != null && path.isNotEmpty && File(path).existsSync();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: preset.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
        image: hasValidFile
            ? DecorationImage(
                image: FileImage(File(path)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: hasValidFile
          ? null
          : Text(
              preset.emoji,
              style: TextStyle(fontSize: size * 0.46),
            ),
    );
  }
}

class MeTabPage extends StatelessWidget {
  const MeTabPage({
    super.key,
    required this.controller,
    required this.onLanguageChanged,
  });

  final WSBleDemoController controller;
  final VoidCallback onLanguageChanged;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final profile = state.userProfile;
    final palette = WsThemeScope.of(context);
    final onlineCount = state.sessions
        .where((c) => c.snapshot.state.phase == WSSessionPhase.ready)
        .length;
    final syncStatusText = state.lastProfileSyncTime != null
        ? DisplayLabels.t(
            '已同步至设备 · ${_fmtHm(state.lastProfileSyncTime!)}',
            'Synced · ${_fmtHm(state.lastProfileSyncTime!)}',
          )
        : (profile.autoSyncOnConnect
            ? DisplayLabels.t(
                onlineCount > 0 ? '已开启自动下发 · $onlineCount 台在线' : '连接设备后自动下发个人资料与目标',
                onlineCount > 0 ? 'Auto-sync ON · $onlineCount online' : 'Auto-syncs when a device connects',
              )
            : DisplayLabels.t('自动下发已关闭', 'Auto-sync on connect is off'));

    final bmiColor = profile.bmi >= 18.5 && profile.bmi < 24.0
        ? palette.emerald
        : (profile.bmi < 18.5 ? palette.sky : palette.amber);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        // 1. High-Weight Hero Profile Card
        GestureDetector(
          onTap: () => _push(context, ProfileEditorPage(controller: controller)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [Color(0xFF1D4ED8), Color(0xFF4F46E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProfileAvatarCircle(profile: profile, size: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profile.nickname,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: bmiColor.withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                                ),
                                child: Text(
                                  'BMI ${profile.bmi.toStringAsFixed(1)} · ${profile.bmiStatus()}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DisplayLabels.t(
                              '${profile.genderLabel()} · ${profile.age} 岁 · 点击编辑个人资料 ›',
                              '${profile.genderLabel()} · ${profile.age} yrs · Tap to edit ›',
                            ),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _heroStat('${profile.heightCm.toStringAsFixed(0)} cm', DisplayLabels.t('身高', 'Height')),
                    const SizedBox(width: 8),
                    _heroStat('${profile.weightKg.toStringAsFixed(1)} kg', DisplayLabels.t('体重', 'Weight')),
                    const SizedBox(width: 8),
                    _heroStat('${profile.stepGoal}', DisplayLabels.t('每日步数目标', 'Step Goal')),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sync_rounded, size: 15, color: Colors.white),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          syncStatusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: controller.syncProfileToDevices,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            DisplayLabels.t('立即下发', 'Sync Now'),
                            style: const TextStyle(
                              color: Color(0xFF1D4ED8),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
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
        const SizedBox(height: 12),

        // 2. Daily Goals Summary Card
        GestureDetector(
          onTap: () => _push(context, GoalsEditorPage(controller: controller)),
          child: WsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  DisplayLabels.t('每日健康目标', 'Daily Health Goals'),
                  DisplayLabels.t('点击调整步数、睡眠与热量目标', 'Tap to adjust steps, sleep & calories'),
                  Text(
                    DisplayLabels.t('编辑 ›', 'Edit ›'),
                    style: TextStyle(color: palette.primary, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                Row(
                  children: [
                    _goalTile(
                      palette,
                      Icons.directions_walk_rounded,
                      palette.primary,
                      '${profile.stepGoal}',
                      DisplayLabels.t('步数目标', 'Steps'),
                    ),
                    const SizedBox(width: 8),
                    _goalTile(
                      palette,
                      Icons.bedtime_rounded,
                      palette.violet,
                      '${profile.sleepGoalHours.toStringAsFixed(1)}h',
                      DisplayLabels.t('睡眠时长', 'Sleep'),
                    ),
                    const SizedBox(width: 8),
                    _goalTile(
                      palette,
                      Icons.local_fire_department_rounded,
                      palette.coral,
                      '${profile.calorieGoal} kcal',
                      DisplayLabels.t('活动热量', 'Calories'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Grouped Menu (5 Secondary Pages)
        GroupedMenuCard(
          header: DisplayLabels.t('个人与偏好', 'Profile & Preferences'),
          items: [
            MenuRowItem(
              icon: Icons.person_outline_rounded,
              iconColor: palette.primary,
              title: DisplayLabels.t('个人资料与头像', 'Profile & Avatar'),
              subtitle: DisplayLabels.t('昵称、性别、出生年份、身高体重与头像', 'Nickname, gender, body metrics & avatar'),
              trailingText: profile.nickname,
              onTap: () => _push(context, ProfileEditorPage(controller: controller)),
            ),
            MenuRowItem(
              icon: Icons.flag_outlined,
              iconColor: palette.emerald,
              title: DisplayLabels.t('每日健康目标', 'Daily Health Goals'),
              subtitle: DisplayLabels.t('步数、睡眠与活动消耗目标', 'Steps, sleep & active calorie targets'),
              trailingText: '${profile.stepGoal}',
              onTap: () => _push(context, GoalsEditorPage(controller: controller)),
            ),
            MenuRowItem(
              icon: Icons.tune_rounded,
              iconColor: palette.violet,
              title: DisplayLabels.t('单位与同步偏好', 'Units & Sync Preferences'),
              subtitle: DisplayLabels.t('公英制、温度单位、连接自动下发', 'Units, clock format & auto-sync'),
              trailingText: profile.isMetric ? DisplayLabels.t('公制', 'Metric') : DisplayLabels.t('英制', 'Imperial'),
              onTap: () => _push(
                context,
                PreferencesPage(
                  controller: controller,
                  onLanguageChanged: onLanguageChanged,
                ),
              ),
            ),
            MenuRowItem(
              icon: Icons.verified_user_outlined,
              iconColor: palette.sky,
              title: DisplayLabels.t('隐私政策与健康声明', 'Privacy & Health Disclaimer'),
              subtitle: DisplayLabels.t('本地数据存储说明与非医疗器械声明', 'Local storage policy & non-medical notice'),
              onTap: () => _push(context, PrivacyAndDisclaimerPage(controller: controller)),
            ),
            MenuRowItem(
              icon: Icons.info_outline_rounded,
              iconColor: palette.amber,
              title: DisplayLabels.t('关于 FitKeep', 'About FitKeep'),
              subtitle: DisplayLabels.t('版本信息与支持穿戴品类', 'Version info & supported wearables'),
              trailingText: 'v3.0',
              onTap: () => _push(context, AboutFitKeepPage(controller: controller)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _goalTile(WsPalette palette, IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: palette.subtle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.text1,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.text3, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtHm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ============================================================================
// Secondary Page 1: Profile & Avatar Editor
// ============================================================================
class ProfileEditorPage extends StatefulWidget {
  const ProfileEditorPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  State<ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _ProfileEditorPageState extends State<ProfileEditorPage> {
  late final TextEditingController _nickCtrl;
  late final TextEditingController _birthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _avatarPathCtrl;
  late WSGender _gender;
  late int _avatarPresetId;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.ui.userProfile;
    _nickCtrl = TextEditingController(text: p.nickname);
    _birthCtrl = TextEditingController(text: p.birthYear.toString());
    _heightCtrl = TextEditingController(text: p.heightCm.toStringAsFixed(0));
    _weightCtrl = TextEditingController(text: p.weightKg.toStringAsFixed(1));
    _avatarPathCtrl = TextEditingController(text: p.avatarFilePath ?? '');
    _gender = p.gender;
    _avatarPresetId = p.avatarPresetId;
  }

  @override
  void dispose() {
    _nickCtrl.dispose();
    _birthCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _avatarPathCtrl.dispose();
    super.dispose();
  }

  UserProfileData _draftProfile() {
    final base = widget.controller.ui.userProfile;
    final nick = _nickCtrl.text.trim();
    final rawPath = _avatarPathCtrl.text.trim();
    return base.copyWith(
      nickname: nick.isEmpty ? 'Alex' : nick,
      gender: _gender,
      birthYear: (int.tryParse(_birthCtrl.text.trim()) ?? base.birthYear).clamp(1930, 2020),
      heightCm: (double.tryParse(_heightCtrl.text.trim()) ?? base.heightCm).clamp(100, 230).toDouble(),
      weightKg: (double.tryParse(_weightCtrl.text.trim()) ?? base.weightKg).clamp(25, 200).toDouble(),
      avatarPresetId: _avatarPresetId,
      avatarFilePath: rawPath.isEmpty ? null : rawPath,
      clearAvatarFilePath: rawPath.isEmpty,
    );
  }

  Future<void> _save({required bool syncNow}) async {
    final updated = _draftProfile();
    await widget.controller.updateUserProfile(updated, syncNow: syncNow);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.controller.ui.darkTheme;
    final draft = _draftProfile();
    return SecondaryPageScaffold(
      title: DisplayLabels.t('个人资料与头像', 'Profile & Avatar'),
      darkTheme: dark,
      child: Builder(
        builder: (context) {
          final palette = WsThemeScope.of(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  children: [
                    ProfileAvatarCircle(profile: draft, size: 74),
                    const SizedBox(height: 10),
                    Text(
                      'BMI ${draft.bmi.toStringAsFixed(1)} · ${draft.bmiStatus()} · ${draft.age} ${DisplayLabels.t('岁', 'yrs')}',
                      style: TextStyle(color: palette.primary, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        DisplayLabels.t('选择预设头像', 'Choose Preset Avatar'),
                        style: TextStyle(color: palette.text2, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final preset in kAvatarPresets)
                          GestureDetector(
                            onTap: () => setState(() {
                              _avatarPresetId = preset.id;
                              _avatarPathCtrl.clear();
                            }),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: preset.colors),
                                    border: Border.all(
                                      color: _avatarPresetId == preset.id && _avatarPathCtrl.text.trim().isEmpty
                                          ? palette.primary
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(preset.emoji, style: const TextStyle(fontSize: 22)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  preset.label(),
                                  style: TextStyle(color: palette.text3, fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _avatarPathCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: DisplayLabels.t('本地头像图片路径（可选）', 'Local Avatar Image Path (Optional)'),
                        hintText: '/path/to/avatar.png',
                        suffixIcon: _avatarPathCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => setState(() => _avatarPathCtrl.clear()),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(DisplayLabels.t('基础体征信息', 'Body Metrics')),
                    TextField(
                      controller: _nickCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: DisplayLabels.t('昵称', 'Nickname')),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      DisplayLabels.t('性别', 'Gender'),
                      style: TextStyle(color: palette.text2, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        ChoiceChip(
                          label: Text(DisplayLabels.t('男', 'Male')),
                          selected: _gender == WSGender.male,
                          onSelected: (_) => setState(() => _gender = WSGender.male),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(DisplayLabels.t('女', 'Female')),
                          selected: _gender == WSGender.female,
                          onSelected: (_) => setState(() => _gender = WSGender.female),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _birthCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: DisplayLabels.t('出生年份', 'Birth Year')),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _heightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(labelText: DisplayLabels.t('身高 (cm)', 'Height (cm)')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _weightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(labelText: DisplayLabels.t('体重 (kg)', 'Weight (kg)')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('仅本地保存', 'Save Locally'),
                      tone: WsButtonTone.ghost,
                      expand: true,
                      onPressed: () => _save(syncNow: false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('保存并下发设备', 'Save & Sync'),
                      expand: true,
                      onPressed: () => _save(syncNow: true),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// Secondary Page 2: Daily Goals Editor
// ============================================================================
class GoalsEditorPage extends StatefulWidget {
  const GoalsEditorPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  State<GoalsEditorPage> createState() => _GoalsEditorPageState();
}

class _GoalsEditorPageState extends State<GoalsEditorPage> {
  late int _steps;
  late double _sleepHours;
  late int _calories;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.ui.userProfile;
    _steps = p.stepGoal;
    _sleepHours = p.sleepGoalHours;
    _calories = p.calorieGoal;
  }

  Future<void> _save({required bool syncNow}) async {
    final updated = widget.controller.ui.userProfile.copyWith(
      stepGoal: _steps,
      sleepGoalHours: _sleepHours,
      calorieGoal: _calories,
    );
    await widget.controller.updateUserProfile(updated, syncNow: syncNow);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.controller.ui.darkTheme;
    return SecondaryPageScaffold(
      title: DisplayLabels.t('每日健康目标', 'Daily Health Goals'),
      darkTheme: dark,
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
                    SectionHead(
                      DisplayLabels.t('每日步数目标', 'Daily Step Goal'),
                      DisplayLabels.t('建议每日步行 8,000 - 10,000 步', 'Recommended 8,000 - 10,000 steps/day'),
                      Text(
                        '$_steps',
                        style: TextStyle(color: palette.primary, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Slider(
                      value: _steps.toDouble().clamp(2000, 20000),
                      min: 2000,
                      max: 20000,
                      divisions: 36,
                      onChanged: (v) => setState(() => _steps = (v / 500).round() * 500),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final preset in const [6000, 8000, 10000, 12000])
                          ChoiceChip(
                            label: Text('$preset'),
                            selected: _steps == preset,
                            onSelected: (_) => setState(() => _steps = preset),
                          ),
                      ],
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
                      DisplayLabels.t('每日睡眠目标', 'Daily Sleep Goal'),
                      DisplayLabels.t('成年人建议每晚睡眠 7 - 9 小时', 'Adults generally need 7 - 9 hours'),
                      Text(
                        '${_sleepHours.toStringAsFixed(1)} h',
                        style: TextStyle(color: palette.violet, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Slider(
                      value: _sleepHours.clamp(5.0, 11.0),
                      min: 5.0,
                      max: 11.0,
                      divisions: 12,
                      onChanged: (v) => setState(() => _sleepHours = (v * 2).round() / 2.0),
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
                      DisplayLabels.t('每日活动热量目标', 'Active Calorie Goal'),
                      DisplayLabels.t('日常活动与锻炼消耗参考', 'Daily movement & exercise energy'),
                      Text(
                        '$_calories kcal',
                        style: TextStyle(color: palette.coral, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Slider(
                      value: _calories.toDouble().clamp(150, 1000),
                      min: 150,
                      max: 1000,
                      divisions: 17,
                      onChanged: (v) => setState(() => _calories = (v / 50).round() * 50),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              WsButton(
                DisplayLabels.t('保存并同步到设备', 'Save & Sync to Device'),
                expand: true,
                onPressed: () => _save(syncNow: true),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// Secondary Page 3: Units & Sync Preferences
// ============================================================================
class PreferencesPage extends StatelessWidget {
  const PreferencesPage({
    super.key,
    required this.controller,
    required this.onLanguageChanged,
  });

  final WSBleDemoController controller;
  final VoidCallback onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        final profile = state.userProfile;
        return SecondaryPageScaffold(
          title: DisplayLabels.t('单位与同步偏好', 'Units & Sync Preferences'),
          darkTheme: state.darkTheme,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(
                      DisplayLabels.t('连接同步策略', 'Connection Sync'),
                      DisplayLabels.t('控制设备就绪后是否自动下发个人资料与每日目标', 'Automatically push profile & goals when a device connects'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('连接设备后自动下发资料', 'Auto-Sync Profile on Connect')),
                      subtitle: Text(
                        DisplayLabels.t('每次建立就绪连接时自动同步身高体重与步数目标', 'Push height, weight & step goal automatically'),
                      ),
                      value: profile.autoSyncOnConnect,
                      onChanged: (v) => controller.updateUserProfile(
                        profile.copyWith(autoSyncOnConnect: v),
                      ),
                    ),
                    const SizedBox(height: 6),
                    WsButton(
                      DisplayLabels.t('立即下发至已连接设备', 'Sync to Connected Devices Now'),
                      tone: WsButtonTone.ghost,
                      expand: true,
                      onPressed: controller.syncProfileToDevices,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(DisplayLabels.t('单位与显示偏好', 'Units & Display')),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('使用公制单位 (km / kg / cm)', 'Metric Units (km / kg / cm)')),
                      value: profile.isMetric,
                      onChanged: (v) => controller.updateUserProfile(profile.copyWith(isMetric: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('温度使用摄氏度 (°C)', 'Celsius Temperature (°C)')),
                      value: profile.isCelsius,
                      onChanged: (v) => controller.updateUserProfile(profile.copyWith(isCelsius: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('24 小时制显示', '24-Hour Time Format')),
                      value: profile.is24Hour,
                      onChanged: (v) => controller.updateUserProfile(profile.copyWith(is24Hour: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('深色模式', 'Dark Mode')),
                      value: state.darkTheme,
                      onChanged: (_) => controller.toggleDarkTheme(),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DisplayLabels.t('界面语言：英文', 'Interface Language: English')),
                      value: DisplayLabels.isEnglish,
                      onChanged: (_) {
                        DisplayLabels.isEnglish = !DisplayLabels.isEnglish;
                        onLanguageChanged();
                      },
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
// Secondary Page 4: Privacy & Health Disclaimer
// ============================================================================
class PrivacyAndDisclaimerPage extends StatelessWidget {
  const PrivacyAndDisclaimerPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return SecondaryPageScaffold(
      title: DisplayLabels.t('隐私政策与健康声明', 'Privacy & Health Disclaimer'),
      darkTheme: controller.ui.darkTheme,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const MedicalDisclaimerBanner(),
          const SizedBox(height: 12),
          WsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  DisplayLabels.t('FitKeep 隐私政策', 'FitKeep Privacy Policy'),
                  subtitle: DisplayLabels.t('本地存储 · 无需账号 · 零云端上传', 'Local-Only · No Account · Zero Cloud Upload'),
                ),
                HintText(
                  DisplayLabels.t(
                    '• 本地存储承诺：FitKeep 无需注册或登录云端账号。您的个人档案（昵称、头像、性别、身高体重）、每日目标以及穿戴设备同步的健康与运动记录均仅保存在本机设备中，不会上传至任何远程服务器，也不会出售或共享您的数据。',
                    '• Local-Only Storage: FitKeep requires no account or cloud sign-in. Your profile (nickname, avatar, gender, height, weight), daily goals, and synced wearable health/workout records stay strictly on your device and are never uploaded, sold, or shared.',
                  ),
                ),
                HintText(
                  DisplayLabels.t(
                    '• 权限与无追踪声明：蓝牙权限仅用于扫描、连接附近穿戴设备并同步时间、健康数据与提醒设置；相册选择仅在您更换本地头像时使用。本应用不含第三方广告或跨应用追踪。',
                    '• Permissions & No Tracking: Bluetooth is used solely to discover, connect, and sync nearby wearable devices; photo selection is only used for choosing a local avatar. FitKeep contains no third-party ads or cross-app tracking.',
                  ),
                ),
                HintText(
                  DisplayLabels.t(
                    '• 联系我们：迦沃科技（深圳）有限公司 · https://next.wo-smart.com/index.html',
                    '• Contact: Jiawo Technology (Shenzhen) Co., Ltd. · https://next.wo-smart.com/index.html',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(DisplayLabels.t('非医疗器械免责声明', 'Non-Medical Disclaimer')),
                HintText(
                  DisplayLabels.t(
                    'FitKeep 及所连接的消费级穿戴设备并非医疗器械。应用内展示的心率、血氧、血压、体温、压力、HRV、睡眠及运动数据仅用于日常健康管理与运动参考，不能替代专业医疗建议、诊断或治疗。如有身体不适，请及时咨询专业医生。',
                    'FitKeep and connected consumer wearables are not medical devices. Heart rate, SpO2, blood pressure, temperature, stress, HRV, sleep, and workout metrics are provided for general wellness and fitness reference only, and cannot replace professional medical advice, diagnosis, or treatment.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Secondary Page 5: About FitKeep
// ============================================================================
class AboutFitKeepPage extends StatelessWidget {
  const AboutFitKeepPage({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    return SecondaryPageScaffold(
      title: DisplayLabels.t('关于 FitKeep', 'About FitKeep'),
      darkTheme: controller.ui.darkTheme,
      child: Builder(
        builder: (context) {
          final palette = WsThemeScope.of(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              WsCard(
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 34),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'FitKeep',
                      style: TextStyle(color: palette.text1, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DisplayLabels.t('版本 3.0.0 · 多品类智能穿戴健康伴侣', 'Version 3.0.0 · Multi-Wearable Wellness Companion'),
                      style: TextStyle(color: palette.text2, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHead(DisplayLabels.t('支持的穿戴品类', 'Supported Wearables')),
                    HintText(DisplayLabels.t('• 智能手表 / 手环：全天健康追踪、运动记录、表盘与通知提醒', '• Smart Watch & Band: All-day wellness, workouts, watch faces & notifications')),
                    HintText(DisplayLabels.t('• 智能戒指：无感睡眠分期、静息心率、HRV 恢复与血氧监测', '• Smart Ring: Effortless sleep staging, resting HR, HRV recovery & SpO2')),
                    HintText(DisplayLabels.t('• 无屏手环：24 小时连续体征采集与无声震动提醒', '• Screenless Band: 24h continuous tracking & silent haptic reminders')),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const MedicalDisclaimerBanner(),
            ],
          );
        },
      ),
    );
  }
}
