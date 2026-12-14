import 'package:deeplink_x_android/deeplink_x_android.dart';
import 'package:flutter/widgets.dart';

/// Opens the DeeplinkX documentation from a user gesture.
void main() {
  final launcher = LauncherUtilAndroid();
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Semantics(
          button: true,
          child: GestureDetector(
            onTap: () async {
              final opened = await launcher.launchUrl(Uri.https('p-hatan.com', '/deeplink-x/'));
              if (!opened) {
                debugPrint('Could not open the documentation.');
              }
            },
            child: const Text(
              'Open DeeplinkX documentation',
              style: TextStyle(color: Color(0xFF1565C0), fontSize: 20),
            ),
          ),
        ),
      ),
    ),
  );
}
