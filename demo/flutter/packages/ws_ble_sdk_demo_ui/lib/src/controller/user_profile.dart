import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../sdk/display_labels.dart';

class AvatarPreset {
  const AvatarPreset({
    required this.id,
    required this.emoji,
    required this.colors,
    required this.labelZh,
    required this.labelEn,
  });

  final int id;
  final String emoji;
  final List<Color> colors;
  final String labelZh;
  final String labelEn;

  String label() => DisplayLabels.t(labelZh, labelEn);
}

const List<AvatarPreset> kAvatarPresets = [
  AvatarPreset(
    id: 0,
    emoji: '🏃',
    colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
    labelZh: '晨跑蓝',
    labelEn: 'Runner',
  ),
  AvatarPreset(
    id: 1,
    emoji: '🧘',
    colors: [Color(0xFF10B981), Color(0xFF0D9488)],
    labelZh: '静心绿',
    labelEn: 'Zen',
  ),
  AvatarPreset(
    id: 2,
    emoji: '🚴',
    colors: [Color(0xFF7C3AED), Color(0xFF9333EA)],
    labelZh: '骑行紫',
    labelEn: 'Cyclist',
  ),
  AvatarPreset(
    id: 3,
    emoji: '🏊',
    colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
    labelZh: '畅游青',
    labelEn: 'Swimmer',
  ),
  AvatarPreset(
    id: 4,
    emoji: '🧗',
    colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
    labelZh: '攀登橙',
    labelEn: 'Climber',
  ),
];

class UserProfileData {
  const UserProfileData({
    this.nickname = 'Alex',
    this.gender = WSGender.male,
    this.birthYear = 1998,
    this.heightCm = 175.0,
    this.weightKg = 67.0,
    this.stepGoal = 8000,
    this.sleepGoalHours = 8.0,
    this.calorieGoal = 400,
    this.avatarPresetId = 0,
    this.avatarFilePath,
    this.autoSyncOnConnect = true,
    this.isMetric = true,
    this.isCelsius = true,
    this.is24Hour = true,
  });

  final String nickname;
  final WSGender gender;
  final int birthYear;
  final double heightCm;
  final double weightKg;
  final int stepGoal;
  final double sleepGoalHours;
  final int calorieGoal;
  final int avatarPresetId;
  final String? avatarFilePath;
  final bool autoSyncOnConnect;
  final bool isMetric;
  final bool isCelsius;
  final bool is24Hour;

  int get age {
    final nowYear = DateTime.now().year;
    return (nowYear - birthYear).clamp(1, 120);
  }

  double get bmi {
    final hMeters = (heightCm / 100.0).clamp(0.5, 2.5);
    return weightKg / (hMeters * hMeters);
  }

  String bmiStatus() {
    final v = bmi;
    if (v < 18.5) return DisplayLabels.t('偏瘦', 'Underweight');
    if (v < 24.0) return DisplayLabels.t('正常', 'Normal');
    if (v < 28.0) return DisplayLabels.t('偏重', 'Overweight');
    return DisplayLabels.t('偏胖', 'Obese');
  }

  AvatarPreset get avatarPreset {
    final safeId = avatarPresetId.clamp(0, kAvatarPresets.length - 1);
    return kAvatarPresets[safeId];
  }

  String genderLabel() {
    return gender == WSGender.female
        ? DisplayLabels.t('女', 'Female')
        : DisplayLabels.t('男', 'Male');
  }

  WSUserProfile toSdkProfile() {
    return WSUserProfile(
      gender: gender,
      birthYear: birthYear.clamp(1930, 2020),
      birthMonth: 1,
      birthDay: 1,
      heightCm: heightCm.clamp(100, 230).toDouble(),
      weightKg: weightKg.clamp(25, 200).toDouble(),
    );
  }

  WSActivityGoals toSdkGoals() {
    final clampedSteps = stepGoal.clamp(1000, 100000);
    return WSActivityGoals(
      steps: clampedSteps,
      caloriesKcal: calorieGoal.clamp(100, 5000),
      distanceMeters: (clampedSteps * 0.72).round(),
      durationMinutes: 30,
    );
  }

  UserProfileData copyWith({
    String? nickname,
    WSGender? gender,
    int? birthYear,
    double? heightCm,
    double? weightKg,
    int? stepGoal,
    double? sleepGoalHours,
    int? calorieGoal,
    int? avatarPresetId,
    String? avatarFilePath,
    bool clearAvatarFilePath = false,
    bool? autoSyncOnConnect,
    bool? isMetric,
    bool? isCelsius,
    bool? is24Hour,
  }) {
    return UserProfileData(
      nickname: nickname ?? this.nickname,
      gender: gender ?? this.gender,
      birthYear: birthYear ?? this.birthYear,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      stepGoal: stepGoal ?? this.stepGoal,
      sleepGoalHours: sleepGoalHours ?? this.sleepGoalHours,
      calorieGoal: calorieGoal ?? this.calorieGoal,
      avatarPresetId: avatarPresetId ?? this.avatarPresetId,
      avatarFilePath: clearAvatarFilePath ? null : (avatarFilePath ?? this.avatarFilePath),
      autoSyncOnConnect: autoSyncOnConnect ?? this.autoSyncOnConnect,
      isMetric: isMetric ?? this.isMetric,
      isCelsius: isCelsius ?? this.isCelsius,
      is24Hour: is24Hour ?? this.is24Hour,
    );
  }

  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'gender': gender == WSGender.female ? 'female' : 'male',
        'birthYear': birthYear,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'stepGoal': stepGoal,
        'sleepGoalHours': sleepGoalHours,
        'calorieGoal': calorieGoal,
        'avatarPresetId': avatarPresetId,
        'avatarFilePath': avatarFilePath,
        'autoSyncOnConnect': autoSyncOnConnect,
        'isMetric': isMetric,
        'isCelsius': isCelsius,
        'is24Hour': is24Hour,
      };

  static UserProfileData fromJson(Map<String, dynamic> map) {
    final rawNick = (map['nickname'] as String?)?.trim();
    return UserProfileData(
      nickname: (rawNick != null && rawNick.isNotEmpty) ? rawNick : 'Alex',
      gender: map['gender'] == 'female' ? WSGender.female : WSGender.male,
      birthYear: (map['birthYear'] as num?)?.toInt().clamp(1930, 2020) ?? 1998,
      heightCm: (map['heightCm'] as num?)?.toDouble().clamp(100, 230) ?? 175.0,
      weightKg: (map['weightKg'] as num?)?.toDouble().clamp(25, 200) ?? 67.0,
      stepGoal: (map['stepGoal'] as num?)?.toInt().clamp(1000, 100000) ?? 8000,
      sleepGoalHours: (map['sleepGoalHours'] as num?)?.toDouble().clamp(4.0, 14.0) ?? 8.0,
      calorieGoal: (map['calorieGoal'] as num?)?.toInt().clamp(100, 5000) ?? 400,
      avatarPresetId: (map['avatarPresetId'] as num?)?.toInt().clamp(0, kAvatarPresets.length - 1) ?? 0,
      avatarFilePath: (map['avatarFilePath'] as String?)?.trim().isNotEmpty == true
          ? (map['avatarFilePath'] as String).trim()
          : null,
      autoSyncOnConnect: map['autoSyncOnConnect'] as bool? ?? true,
      isMetric: map['isMetric'] as bool? ?? true,
      isCelsius: map['isCelsius'] as bool? ?? true,
      is24Hour: map['is24Hour'] as bool? ?? true,
    );
  }
}

/// Lightweight local JSON file persistence with in-memory fallback (no extra pub dependencies).
class UserProfileStore {
  static UserProfileData _memoryCache = const UserProfileData();

  static File? _resolveFile() {
    try {
      final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
      final base = (home != null && home.isNotEmpty) ? home : Directory.systemTemp.path;
      return File('$base/.fitkeep_user_profile.json');
    } catch (_) {
      return null;
    }
  }

  static Future<UserProfileData> load() async {
    try {
      final file = _resolveFile();
      if (file != null && await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _memoryCache = UserProfileData.fromJson(decoded);
          return _memoryCache;
        }
      }
    } catch (_) {
      // Fallback to in-memory cache if filesystem is unavailable (e.g. sandboxed test).
    }
    return _memoryCache;
  }

  static Future<void> save(UserProfileData profile) async {
    _memoryCache = profile;
    try {
      final file = _resolveFile();
      if (file != null) {
        await file.writeAsString(jsonEncode(profile.toJson()), flush: true);
      }
    } catch (_) {
      // In-memory cache already updated.
    }
  }
}
