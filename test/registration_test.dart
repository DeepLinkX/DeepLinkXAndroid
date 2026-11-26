import 'package:deeplink_x_android/deeplink_x_android.dart';
import 'package:deeplink_x_platform_interface/deeplink_x_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _RecordingLauncher extends UrlLauncherPlatform {
  @override
  LinkDelegate? get linkDelegate => null;

  String? launchedUrl;
  PreferredLaunchMode? mode;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launchedUrl = url;
    mode = options.mode;
    return url.startsWith('https:');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registered launcher forwards URLs and external launch mode', () async {
    final previousLauncher = UrlLauncherPlatform.instance;
    final previousPlugin = LauncherUtilPlatform.instance;
    addTearDown(() {
      UrlLauncherPlatform.instance = previousLauncher;
      LauncherUtilPlatform.instance = previousPlugin;
    });

    final recording = _RecordingLauncher();
    UrlLauncherPlatform.instance = recording;
    LauncherUtilAndroid.registerWith();
    final plugin = LauncherUtilPlatform.instance;
    expect(plugin, isA<LauncherUtilAndroid>());

    final uri = Uri.parse('https://example.org/map?q=one%20two');
    expect(await plugin.launchUrl(uri), isTrue);
    expect(recording.launchedUrl, uri.toString());
    expect(recording.mode, PreferredLaunchMode.externalApplication);
  });
}
