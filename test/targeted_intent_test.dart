import 'package:deeplink_x_android/deeplink_x_android.dart';
import 'package:deeplink_x_platform_interface/deeplink_x_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platform/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('io.github.deeplinkx/targeted_intents');
  test('host lookup uses the engine channel without a target package', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'currentApplicationId');
        expect(call.arguments, isNull);
        return 'org.example.app.debug';
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await LauncherUtilAndroid().currentApplicationId(), 'org.example.app.debug');
  });

  test('explicit launch passes the original target and reports a missing handler', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late MethodCall received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      throw PlatformException(code: 'no_handler');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const options = AndroidIntentOption(
      action: 'action_view',
      package: 'com.example.missing',
      componentName: 'com.example.missing.View',
      data: 'geo:0,0',
      flags: [0x10000000],
      category: 'android.intent.category.DEFAULT',
      type: 'text/plain',
      arguments: {'count': 2, 'label': 'example'},
      arrayArguments: {
        'items': ['first', 'second'],
      },
    );
    await expectLater(
      LauncherUtilAndroid().launchIntent(options),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'no_handler')),
    );
    expect(received.method, 'launch');
    expect(received.arguments, {
      'action': options.action,
      'package': options.package,
      'component': options.componentName,
      'data': options.data,
      'type': options.type,
      'category': options.category,
      'flags': options.flags,
      'extras': options.arguments,
      'arrays': options.arrayArguments,
    });
  });

  test('native web links retain the requested package without a browser retry', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    String? failure;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (failure != null) {
        throw PlatformException(code: failure);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final launcher = LauncherUtilAndroid();
    final uri = Uri.https('play.google.com', '/store/apps/details', {'id': 'example'});
    expect(await launcher.launchNativeUrl(uri), isFalse);
    expect(await launcher.launchNativeUrl(uri, packageName: ' '), isFalse);
    expect(calls, isEmpty);
    expect(await launcher.launchNativeUrl(uri, packageName: 'com.android.vending'), isTrue);
    expect(calls.single.method, 'launch');
    expect(calls.single.arguments, containsPair('package', 'com.android.vending'));
    expect(calls.single.arguments, containsPair('data', uri.toString()));
    expect(calls.single.arguments, containsPair('action', 'android.intent.action.VIEW'));
    failure = 'no_handler';
    expect(await launcher.launchNativeUrl(uri, packageName: 'maps'), isFalse);
    failure = 'platform_error';
    await expectLater(launcher.launchNativeUrl(uri, packageName: 'maps'), throwsA(isA<PlatformException>()));
    expect(calls, hasLength(3));
  });

  test('implicit intents delegate to the Android activity channel', () async {
    const intentChannel = MethodChannel('dev.fluttercommunity.plus/android_intent');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    Map<String, String>? activity;
    messenger.setMockMethodCallHandler(intentChannel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'getResolvedActivity' => activity,
        'canResolveActivity' => true,
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(intentChannel, null));

    const options = AndroidIntentOption(action: 'action_view', data: 'geo:0,0');
    final launcher = TestNativePlatform(operatingSystem: 'android').run(
      () => LauncherUtilAndroid(platform: Platform.current),
    );
    await launcher.launchIntent(options);
    await launcher.launchChooser(options, 'Open map');
    await launcher.sendBroadcast(options);
    expect(await launcher.canResolveActivity(options), isTrue);
    expect(await launcher.getResolvedActivity(options), isNull);
    activity = {'appName': 'Maps', 'packageName': 'maps', 'activityName': 'MapActivity'};
    final resolved = await launcher.getResolvedActivity(options);
    expect(resolved?.appName, 'Maps');
    expect(resolved?.packageName, 'maps');
    expect(resolved?.activityName, 'MapActivity');
    expect(calls.map((call) => call.method), [
      'launch',
      'launchChooser',
      'sendBroadcast',
      'canResolveActivity',
      'getResolvedActivity',
      'getResolvedActivity',
    ]);
    expect(calls.first.arguments, {'action': options.action, 'data': options.data});
    expect(calls[1].arguments, {'action': options.action, 'data': options.data, 'chooserTitle': 'Open map'});
  });

  test('service dispatch preserves the requested target', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late MethodCall received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await LauncherUtilAndroid().sendService(const AndroidIntentOption(action: 'sync', package: 'com.example.sync'));
    expect(received.method, 'sendService');
    expect(received.arguments, containsPair('package', 'com.example.sync'));
  });

  test('parsing an intent URI completes on a non-Android host', () async {
    await LauncherUtilAndroid().parseAndLaunch('intent://example/#Intent;scheme=https;end');
  });
}
