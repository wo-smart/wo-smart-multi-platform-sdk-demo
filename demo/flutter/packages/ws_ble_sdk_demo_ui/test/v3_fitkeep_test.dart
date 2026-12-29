import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/controller/demo_models.dart';
import 'package:ws_ble_sdk_demo_ui/src/controller/user_profile.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/display_labels.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/health_dashboard.dart';
import 'package:ws_ble_sdk_demo_ui/src/theme/ws_theme.dart';
import 'package:ws_ble_sdk_demo_ui/src/ui/charts/health_charts.dart';
import 'package:ws_ble_sdk_demo_ui/src/ui/widgets/common.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: WsThemeScope(
      palette: WsPalette.light,
      dark: false,
      child: Scaffold(body: Center(child: SizedBox(width: 320, child: child))),
    ),
  );
}

void main() {
  testWidgets('StepsBarChart shows tooltip on touch down and dismisses on pointer up', (tester) async {
    DisplayLabels.isEnglish = true;
    const data = StepChartData(
      totalSteps: 5200,
      bars: [
        StepBar('09:00', 1200),
        StepBar('12:00', 2400),
        StepBar('15:00', 1600),
      ],
    );

    await tester.pumpWidget(_wrap(const StepsBarChart(data: data)));
    expect(find.textContaining('steps'), findsNothing);

    final chartRect = tester.getRect(
      find.descendant(of: find.byType(StepsBarChart), matching: find.byType(CustomPaint)),
    );
    final gesture = await tester.startGesture(chartRect.center);
    await tester.pump();
    expect(find.textContaining('steps'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.textContaining('steps'), findsNothing);
    DisplayLabels.isEnglish = false;
  });

  testWidgets('WorkoutHeartRateChart dismisses tooltip when finger lifts', (tester) async {
    DisplayLabels.isEnglish = true;
    await tester.pumpWidget(_wrap(const WorkoutHeartRateChart(samples: [110, 128, 145, 138])));
    expect(find.textContaining('bpm'), findsNothing);

    final rect = tester.getRect(
      find.descendant(of: find.byType(WorkoutHeartRateChart), matching: find.byType(CustomPaint)),
    );
    final gesture = await tester.startGesture(rect.center);
    await tester.pump();
    expect(find.textContaining('bpm'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.textContaining('bpm'), findsNothing);
    DisplayLabels.isEnglish = false;
  });

  test('UserProfileData defaults, BMI, SDK conversion, and JSON round-trip', () {
    const profile = UserProfileData();
    expect(profile.nickname, 'Alex');
    expect(profile.gender, WSGender.male);
    expect(profile.birthYear, 1998);
    expect(profile.heightCm, 175.0);
    expect(profile.weightKg, 67.0);
    expect(profile.stepGoal, 8000);
    expect(profile.sleepGoalHours, 8.0);
    expect(profile.calorieGoal, 400);
    expect(profile.autoSyncOnConnect, isTrue);
    expect(profile.bmi, closeTo(21.88, 0.05));

    final updated = profile.copyWith(
      nickname: 'Taylor',
      gender: WSGender.female,
      birthYear: 1995,
      heightCm: 165,
      weightKg: 55,
      stepGoal: 10000,
      sleepGoalHours: 7.5,
      calorieGoal: 500,
      avatarPresetId: 2,
      autoSyncOnConnect: false,
    );
    final restored = UserProfileData.fromJson(updated.toJson());
    expect(restored.nickname, 'Taylor');
    expect(restored.gender, WSGender.female);
    expect(restored.birthYear, 1995);
    expect(restored.heightCm, 165.0);
    expect(restored.weightKg, 55.0);
    expect(restored.stepGoal, 10000);
    expect(restored.sleepGoalHours, 7.5);
    expect(restored.calorieGoal, 500);
    expect(restored.avatarPresetId, 2);
    expect(restored.autoSyncOnConnect, isFalse);

    final sdkProfile = restored.toSdkProfile();
    expect(sdkProfile.gender, WSGender.female);
    expect(sdkProfile.heightCm, 165.0);
    final sdkGoals = restored.toSdkGoals();
    expect(sdkGoals.steps, 10000);
    expect(sdkGoals.caloriesKcal, 500);
  });

  test('DemoTab includes hub, workspace, and me', () {
    expect(DemoTab.values, const [DemoTab.hub, DemoTab.workspace, DemoTab.me]);
  });

  testWidgets('MedicalDisclaimerBanner renders non-medical disclaimer', (tester) async {
    DisplayLabels.isEnglish = false;
    await tester.pumpWidget(_wrap(const MedicalDisclaimerBanner()));
    expect(find.textContaining('不可作为医疗诊断或治疗依据'), findsOneWidget);
  });
}
