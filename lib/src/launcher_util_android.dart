import 'package:android_intent_plus/android_intent.dart';
import 'package:appcheck/appcheck.dart';
import 'package:deeplink_x_platform_interface/deeplink_x_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:platform/platform.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

/// A utility class for launching and checking Android applications.
///
/// This class extends [LauncherUtilPlatform] to provide Android-specific
/// functionality for:
/// - Checking if Android apps are installed using package names
/// - Launching Android apps using package names
/// - Launching Android intents with custom configurations
///
/// Example:
/// ```dart
/// final launcher = LauncherUtilAndroid();
/// await launcher.isAppInstalledByPackageName('com.example.app');
/// await launcher.launchAppByPackageName('com.example.app');
/// ```
class LauncherUtilAndroid extends LauncherUtilPlatform {
  /// Creates a new [LauncherUtilAndroid] instance.
  ///
  /// Parameters:
  /// - [appCheck]: Optional custom AppCheck instance for testing
  LauncherUtilAndroid({
    @visibleForTesting AppCheck? appCheck,
    @visibleForTesting this._platform,
  }) : _appCheck = appCheck ?? AppCheck();

  /// Registers this class as the default instance of [LauncherUtilAndroid].
  static void registerWith() {
    LauncherUtilPlatform.instance = LauncherUtilAndroid();
  }

  /// AppCheck instance used for checking and launching apps
  final AppCheck _appCheck;
  final Platform? _platform;

  @override
  Future<bool> isAppInstalledByPackageName(String packageName) async {
    try {
      return await _appCheck.checkAvailability(packageName) != null;
    } on PlatformException catch (error) {
      if (error.code == '400' && error.message == 'App not found $packageName') {
        return false;
      }
      rethrow;
    }
  }

  @override
  Future<bool> launchNativeUrl(Uri uri, {String? packageName}) async {
    if (packageName == null || packageName.trim().isEmpty) {
      return false;
    }
    try {
      await launchIntent(
        AndroidIntentOption(
          action: 'android.intent.action.VIEW',
          package: packageName,
          data: uri.toString(),
        ),
      );
      return true;
    } on PlatformException catch (error) {
      if (error.code == 'no_handler') {
        return false;
      }
      rethrow;
    }
  }

  @override
  Future<bool> launchAppByPackageName(String packageName) async {
    await _appCheck.launchApp(packageName);
    return true;
  }

  AndroidIntent _intent(AndroidIntentOption options) => AndroidIntent(
    platform: _platform,
    action: options.action,
    flags: options.flags,
    category: options.category,
    data: options.data,
    arguments: options.arguments,
    arrayArguments: options.arrayArguments,
    package: options.package,
    componentName: options.componentName,
    type: options.type,
  );

  @override
  Future<String?> currentApplicationId() => _channel.invokeMethod<String>('currentApplicationId');

  static const _channel = MethodChannel('io.github.deeplinkx/targeted_intents');

  @override
  Future<void> launchIntent(AndroidIntentOption options) async {
    if (options.package == null && options.componentName == null) {
      return _intent(options).launch();
    }
    await _dispatch('launch', options);
  }

  Future<void> _dispatch(String method, AndroidIntentOption options) => _channel.invokeMethod<void>(method, {
    'action': options.action,
    'package': options.package,
    'component': options.componentName,
    'category': options.category,
    'data': options.data,
    'type': options.type,
    'flags': options.flags,
    'extras': options.arguments,
    'arrays': options.arrayArguments,
  });

  @override
  Future<void> launchChooser(AndroidIntentOption options, String title) => _intent(options).launchChooser(title);

  @override
  Future<bool?> canResolveActivity(AndroidIntentOption options) => _intent(options).canResolveActivity();

  @override
  Future<AndroidResolvedActivity?> getResolvedActivity(AndroidIntentOption options) async {
    final resolved = await _intent(options).getResolvedActivity();
    if (resolved == null) {
      return null;
    }
    return AndroidResolvedActivity(
      appName: resolved.appName,
      packageName: resolved.packageName,
      activityName: resolved.activityName,
    );
  }

  @override
  Future<void> parseAndLaunch(String uri) => AndroidIntent.parseAndLaunch(uri);

  @override
  Future<void> sendBroadcast(AndroidIntentOption options) => _intent(options).sendBroadcast();

  @override
  Future<void> sendService(AndroidIntentOption options) => _dispatch('sendService', options);

  @override
  Future<bool> launchUrl(Uri uri) async =>
      url_launcher.launchUrl(uri, mode: url_launcher.LaunchMode.externalApplication);

  @override
  Future<bool> launchAppByScheme(String scheme) async {
    throw UnimplementedError('launchApp() not implemented on this platform.');
  }

  @override
  Future<bool> isAppInstalledByScheme(String scheme) async {
    throw UnimplementedError('isAppInstalled() not implemented on this platform.');
  }
}
