import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/controller/demo_controller.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/display_labels.dart';
import 'package:ws_ble_sdk_demo_ui/src/theme/ws_theme.dart';
import 'package:ws_ble_sdk_demo_ui/src/ui/tabs/measure_tab.dart';

void main() {
  Widget wrap(WSBleDemoController controller) {
    return MaterialApp(
      home: Theme(
        data: wsMaterialTheme(false),
        child: WsThemeScope(
          palette: WsPalette.light,
          dark: false,
          child: Scaffold(
            body: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => MeasureTab(controller: controller),
            ),
          ),
        ),
      ),
    );
  }

  tearDown(() {
    DisplayLabels.isEnglish = false;
  });

  testWidgets('Bio-Sensor dial renders idle, measuring, completed, and failed states', (tester) async {
    final controller = WSBleDemoController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(wrap(controller));
    await tester.pumpAndSettle();

    // Idle state (ZH)
    expect(find.text('就绪'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    expect(find.text('bpm'), findsOneWidget);

    // Measuring state with realtime numeric + unit parsing
    controller.applyMeasureRealtime(WSMetricType.heartRate, '76 bpm');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('采集中'), findsOneWidget);
    expect(find.text('76'), findsOneWidget);
    expect(find.text('bpm'), findsOneWidget);

    // Completed state
    controller.applyMeasureCompleted(WSMetricType.heartRate, '72 bpm');
    await tester.pumpAndSettle();
    expect(find.text('✓ 已锁定'), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
    expect(find.text('bpm'), findsOneWidget);

    // Blood pressure & glucose are hidden until a connected device declares capability
    expect(find.text('血压'), findsNothing);
    expect(find.text('血糖'), findsNothing);

    // Temperature completed readout
    controller.selectMetric(WSMetricType.temperature);
    controller.applyMeasureCompleted(WSMetricType.temperature, '36.6 °C');
    await tester.pumpAndSettle();
    expect(find.text('36.6'), findsOneWidget);
    expect(find.text('°C'), findsOneWidget);

    // Failed state + English bilingual check
    DisplayLabels.isEnglish = true;
    controller.selectMetric(WSMetricType.spO2);
    controller.applyMeasureFailed(
      WSMetricType.spO2,
      WSError(WSErrorCode.MEASURE_NOT_WORN, 'not worn'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Failed'), findsOneWidget);
  });
}
