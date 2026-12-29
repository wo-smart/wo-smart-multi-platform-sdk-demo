import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk_demo_ui/ws_ble_sdk_demo_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WSBleSdkDemoApp());
}

class WSBleSdkDemoApp extends StatelessWidget {
  const WSBleSdkDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'FitKeep',
      debugShowCheckedModeBanner: false,
      home: WSBleDemoHomePage(),
    );
  }
}
