import 'package:appcheck/appcheck.dart';
import 'package:deeplink_x_android/deeplink_x_android.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAppCheck extends Mock implements AppCheck {}

void main() {
  late MockAppCheck mockAppCheck;
  late LauncherUtilAndroid launcherUtil;

  setUp(() {
    mockAppCheck = MockAppCheck();
    launcherUtil = LauncherUtilAndroid(appCheck: mockAppCheck);
  });

  group('LauncherUtil', () {
    group('mockAppCheck integration', () {
      test('isAppInstalledByPackageName delegates to AppCheck', () async {
        when(() => mockAppCheck.checkAvailability('com.example.app'))
            .thenAnswer((_) async => AppInfo(packageName: 'com.example.app'));
        final result = await launcherUtil.isAppInstalledByPackageName('com.example.app');
        expect(result, isTrue);
        verify(() => mockAppCheck.checkAvailability('com.example.app')).called(1);
      });

      test('distinguishes missing apps from method channel errors', () async {
        const name = 'com.example.app';
        when(() => mockAppCheck.checkAvailability(name))
            .thenThrow(PlatformException(code: '400', message: 'App not found $name'));
        expect(await launcherUtil.isAppInstalledByPackageName(name), isFalse);
        when(() => mockAppCheck.checkAvailability(name))
            .thenThrow(PlatformException(code: '400', message: 'Service error'));
        await expectLater(launcherUtil.isAppInstalledByPackageName(name), throwsA(isA<PlatformException>()));
      });

      test('launchAppByPackageName delegates to AppCheck', () async {
        when(() => mockAppCheck.launchApp('com.example.app')).thenAnswer((_) async {});
        await launcherUtil.launchAppByPackageName('com.example.app');
        verify(() => mockAppCheck.launchApp('com.example.app')).called(1);
      });
    });
  });

  // Tests for unimplemented methods
  group('unimplemented methods', () {
    test('launchAppByScheme throws UnimplementedError', () {
      expect(() => launcherUtil.launchAppByScheme('myapp://'), throwsA(isA<UnimplementedError>()));
    });

    test('isAppInstalledByScheme throws UnimplementedError', () {
      expect(() => launcherUtil.isAppInstalledByScheme('myapp://'), throwsA(isA<UnimplementedError>()));
    });
  });
}
