import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk_demo_ui/src/theme/ws_theme.dart';
import 'package:ws_ble_sdk_demo_ui/src/ui/widgets/common.dart';

void main() {
  testWidgets('WsButton with expand=false shrinks cleanly inside ListTile trailing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Theme(
          data: wsMaterialTheme(false),
          child: WsThemeScope(
            palette: WsPalette.light,
            dark: false,
            child: Scaffold(
              body: ListView(
                children: [
                  ListTile(
                    title: const Text('JX633'),
                    subtitle: const Text('39:9A:A5:8F:C0:BD'),
                    trailing: WsButton('连接', onPressed: () {}),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('JX633'), findsOneWidget);
    expect(find.text('连接'), findsOneWidget);
  });
}
