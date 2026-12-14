import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/core/services/app_config.dart';
import 'package:raff/core/services/firebase_service.dart';
import 'package:raff/core/services/remote_config_snapshot.dart';
import 'package:raff/core/utils/version_utils.dart';
import 'package:raff/core/widgets/app_gate.dart';

void main() {
  group('version compare', () {
    test('orders major/minor/patch numerically, not lexically', () {
      expect(compareVersions('2.2.0', '2.10.0'), lessThan(0));
      expect(compareVersions('2.10.0', '2.2.0'), greaterThan(0));
      expect(compareVersions('3.0.0', '2.9.9'), greaterThan(0));
      expect(compareVersions('2.2.0', '2.2.0'), 0);
    });

    test('ignores build and prerelease suffixes, pads missing segments', () {
      expect(compareVersions('2.2.0+4', '2.2.0'), 0);
      expect(compareVersions('2.2', '2.2.0'), 0);
      expect(compareVersions('2', '2.0.1'), lessThan(0));
      expect(isVersionLessThan('2.1.9', '2.2.0'), isTrue);
      expect(isVersionLessThan('2.2.0', '2.2.0'), isFalse);
    });

    test('malformed versions compare as old instead of throwing', () {
      expect(compareVersions('', '2.0.0'), lessThan(0));
      expect(compareVersions('abc', '0.0.0'), 0);
      expect(parseVersion(' 2.3.4 '), <int>[2, 3, 4]);
    });
  });

  group('config guards (no dart-defines in tests)', () {
    test('sentry guard requires a non-empty DSN', () {
      expect(AppConfig.isSentryConfiguredFor(''), isFalse);
      expect(AppConfig.isSentryConfiguredFor('   '), isFalse);
      expect(
        AppConfig.isSentryConfiguredFor('https://example.invalid/1'),
        isTrue,
      );
      // The test runner passes no defines, so Sentry stays off.
      expect(AppConfig.isSentryConfigured, isFalse);
    });

    test('firebase guard requires all four identifiers', () {
      expect(
        AppConfig.isFirebaseConfiguredFor(
          apiKey: 'k',
          appId: 'a',
          messagingSenderId: 's',
          projectId: 'raff-cc603',
        ),
        isTrue,
      );
      for (final missing in <Map<String, String>>[
        {'apiKey': '', 'appId': 'a', 'sender': 's', 'project': 'p'},
        {'apiKey': 'k', 'appId': ' ', 'sender': 's', 'project': 'p'},
        {'apiKey': 'k', 'appId': 'a', 'sender': '', 'project': 'p'},
        {'apiKey': 'k', 'appId': 'a', 'sender': 's', 'project': ''},
      ]) {
        expect(
          AppConfig.isFirebaseConfiguredFor(
            apiKey: missing['apiKey']!,
            appId: missing['appId']!,
            messagingSenderId: missing['sender']!,
            projectId: missing['project']!,
          ),
          isFalse,
        );
      }
      // No FIREBASE_* defines in tests (project id default alone is not
      // enough), so Firebase stays off and the app runs on defaults.
      expect(AppConfig.isFirebaseConfigured, isFalse);
      expect(AppConfig.firebaseProjectId, 'raff-cc603');
    });

    test('unconfigured FirebaseService.init is a safe no-op', () async {
      final service = FirebaseService();
      expect(await service.init(), isFalse);
      expect(service.isInitialized, isFalse);
      expect(service.currentSnapshot, RemoteConfigSnapshot.defaults);
      await service.dispose();
    });

    test('app version constant matches the 2.10.2 release', () {
      expect(AppConfig.appVersion, '2.10.2');
    });

    test('debug signing never requires external release properties', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('signingConfigs.getByName("debug")'));
      expect(gradle, contains('signingConfigs.findByName("release")'));
      // The clear failure is guarded to release assemble/bundle tasks only.
      expect(gradle, contains('gradle.taskGraph.whenReady'));
      expect(gradle, contains('task.name.contains("Release")'));
      expect(
        gradle,
        isNot(contains('else {\n                error("Release signing')),
      );
    });
  });

  group('remote config snapshot', () {
    test('defaults never block the user', () {
      const snapshot = RemoteConfigSnapshot.defaults;
      expect(snapshot.forceUpdateEnabled, isFalse);
      expect(snapshot.maintenanceMode, isFalse);
      expect(snapshot.minSupportedVersion, '2.0.0');
      expect(snapshot.latestVersion, AppConfig.appVersion);
      expect(
        RemoteConfigSnapshot.remoteConfigDefaults.keys,
        containsAll(<String>[
          'latest_version',
          'min_supported_version',
          'force_update_enabled',
          'maintenance_mode',
          'maintenance_message_ar',
          'maintenance_message_en',
        ]),
      );
    });

    test('fromMap parses values and tolerates string booleans', () {
      final snapshot = RemoteConfigSnapshot.fromMap(<String, Object?>{
        'latest_version': '2.3.0',
        'min_supported_version': '2.2.0',
        'force_update_enabled': 'true',
        'maintenance_mode': true,
        'maintenance_message_ar': 'صيانة',
        'maintenance_message_en': 'Maintenance',
      });
      expect(snapshot.latestVersion, '2.3.0');
      expect(snapshot.minSupportedVersion, '2.2.0');
      expect(snapshot.forceUpdateEnabled, isTrue);
      expect(snapshot.maintenanceMode, isTrue);
      expect(snapshot.maintenanceMessage(isArabic: true), 'صيانة');
      expect(snapshot.maintenanceMessage(isArabic: false), 'Maintenance');
    });

    test('fromMap falls back to defaults for missing/empty values', () {
      final snapshot = RemoteConfigSnapshot.fromMap(<String, Object?>{
        'latest_version': '',
        'force_update_enabled': 'maybe',
      });
      expect(snapshot, RemoteConfigSnapshot.defaults);
    });

    test('maintenance message falls back to the other language', () {
      const snapshot = RemoteConfigSnapshot(
        maintenanceMode: true,
        maintenanceMessageEn: 'Back soon',
      );
      expect(snapshot.maintenanceMessage(isArabic: true), 'Back soon');
    });
  });

  group('gate decision', () {
    test('defaults and newer latest_version alone do not block', () {
      expect(
        decideAppGate(RemoteConfigSnapshot.defaults),
        AppGateDecision.none,
      );
      expect(
        decideAppGate(
          const RemoteConfigSnapshot(latestVersion: '9.9.9'),
          currentVersion: '2.2.0',
        ),
        AppGateDecision.none,
      );
    });

    test('maintenance blocks everyone and wins over force update', () {
      expect(
        decideAppGate(
          const RemoteConfigSnapshot(
            maintenanceMode: true,
            forceUpdateEnabled: true,
            minSupportedVersion: '9.9.9',
          ),
          currentVersion: '2.2.0',
        ),
        AppGateDecision.maintenance,
      );
    });

    test('force update blocks only enabled + below minimum', () {
      const enabled = RemoteConfigSnapshot(
        forceUpdateEnabled: true,
        minSupportedVersion: '2.3.0',
      );
      expect(
        decideAppGate(enabled, currentVersion: '2.2.0'),
        AppGateDecision.forceUpdate,
      );
      expect(
        decideAppGate(enabled, currentVersion: '2.3.0'),
        AppGateDecision.none,
      );
      expect(
        decideAppGate(
          const RemoteConfigSnapshot(minSupportedVersion: '9.9.9'),
          currentVersion: '2.2.0',
        ),
        AppGateDecision.none,
      );
    });
  });

  group('AppGate widget', () {
    Future<void> pumpGate(
      WidgetTester tester,
      RemoteConfigSnapshot snapshot, {
      Locale locale = const Locale('en'),
    }) {
      return tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AppGate(
            snapshot: snapshot,
            child: const Scaffold(body: Text('APP CONTENT')),
          ),
        ),
      );
    }

    testWidgets('renders the app when the gate is open', (tester) async {
      await pumpGate(tester, RemoteConfigSnapshot.defaults);
      expect(find.text('APP CONTENT'), findsOneWidget);
    });

    testWidgets('maintenance replaces the app (English + remote message)', (
      tester,
    ) async {
      await pumpGate(
        tester,
        const RemoteConfigSnapshot(
          maintenanceMode: true,
          maintenanceMessageEn: 'Back at noon',
        ),
      );
      expect(find.text('APP CONTENT'), findsNothing);
      expect(find.text('Back at noon'), findsOneWidget);
    });

    testWidgets('force update replaces the app (Arabic)', (tester) async {
      await pumpGate(
        tester,
        const RemoteConfigSnapshot(
          forceUpdateEnabled: true,
          minSupportedVersion: '9.9.9',
        ),
        locale: const Locale('ar'),
      );
      expect(find.text('APP CONTENT'), findsNothing);
      expect(find.text('في نسخة أحدث من رفّ'), findsOneWidget);
    });
  });
}
