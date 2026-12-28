import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pilll/app.dart';
import 'package:pilll/features/app_lock/app_lock_pop_route_blocker.dart';
import 'package:pilll/features/app_lock/app_lock_resolver.dart';
import 'package:pilll/features/app_lock/app_lock_screen.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/features/maintenance/maintenance_resolver.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/app_lock/fake_local_authentication.dart';

/// maintenanceResolverBuilder を MaterialApp の builder に置いたアプリを、日本語で組む。
/// [client] は状態の取得の代わりで、通常の画面には「通常の画面」の文を出す
Future<void> pumpApp(WidgetTester tester, {required http.Client client}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ja'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) =>
          maintenanceResolverBuilder(context, child, client: client),
      home: const Scaffold(body: Text('通常の画面')),
    ),
  );
  await tester.pumpAndSettle();
}

/// 状態を返す Worker の応答の JSON を作る
http.Response stateResponse({required bool maintenance}) {
  return http.Response.bytes(
    utf8.encode(jsonEncode({
      'maintenance': maintenance,
      'message': null,
      'button': null,
      'source': 'owner',
      'changedAt': '2026-11-27T00:00:00.000Z',
    })),
    200,
  );
}

/// 実際の App を、[isAppLockEnabled] を保存した端末 (null は一度も切り替えていない端末) として組む。
/// 本来の画面 (RootPage) は Firebase の実物が要るため、http.runWithClient でメンテナンス中の応答を返し、
/// 本来の画面の代わりに MaintenanceScreen が出る状態にして呼ぶ
Future<void> pumpRealApp(
  WidgetTester tester, {
  required bool? isAppLockEnabled,
  required FakeLocalAuthentication localAuthentication,
}) async {
  setupFirebaseCoreMocks();
  await Firebase.initializeApp();
  SharedPreferences.setMockInitialValues({
    if (isAppLockEnabled != null) BoolKey.isAppLockEnabled: isAppLockEnabled
  });
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider
            .overrideWithValue(await SharedPreferences.getInstance()),
        localAuthenticationProvider.overrideWithValue(localAuthentication),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('#App', () {
    /// メンテナンス中の応答を返すクライアント
    http.Client maintenanceClient() =>
        MockClient((_) async => stateResponse(maintenance: true));

    testWidgets('ロックが有効の端末で開くと、本人確認が通るまでロックの画面だけを出す', (tester) async {
      await http.runWithClient(() async {
        final localAuthentication = FakeLocalAuthentication(() async => false);
        await pumpRealApp(tester,
            isAppLockEnabled: true, localAuthentication: localAuthentication);

        expect(localAuthentication.authenticateCallCount, 1);
        expect(find.byType(AppLockScreen), findsOneWidget);
        expect(find.byType(MaintenanceResolver), findsNothing);

        localAuthentication.onAuthenticate = () async => true;
        await tester
            .widget<AppLockScreen>(find.byType(AppLockScreen))
            .onAuthenticate();
        await tester.pumpAndSettle();

        expect(find.byType(AppLockScreen), findsNothing);
        expect(find.byType(MaintenanceScreen), findsOneWidget);
      }, maintenanceClient);
    });

    for (final isAppLockEnabled in [null, false]) {
      testWidgets(
          'ロックの設定が $isAppLockEnabled の端末で開くとロックせず、ON にした直後もロックせず、次に後ろに回って戻った時にロックする',
          (tester) async {
        await http.runWithClient(() async {
          await pumpRealApp(tester,
              isAppLockEnabled: isAppLockEnabled,
              localAuthentication: FakeLocalAuthentication(() async => false));
          expect(find.byType(AppLockScreen), findsNothing);
          expect(find.byType(MaintenanceScreen), findsOneWidget);

          await ProviderScope.containerOf(tester.element(find.byType(App)))
              .read(boolSharedPreferencesProvider(BoolKey.isAppLockEnabled)
                  .notifier)
              .set(true);
          await tester.pumpAndSettle();
          expect(find.byType(AppLockScreen), findsNothing);

          for (final state in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            tester.binding.handleAppLifecycleStateChanged(state);
          }
          await tester.pumpAndSettle();
          expect(find.byType(AppLockScreen), findsOneWidget);
          expect(find.byType(MaintenanceScreen), findsNothing);
        }, maintenanceClient);
      });
    }

    testWidgets('戻るボタンを MaterialApp より先に受け取る位置に、同じロックの状態を渡す', (tester) async {
      await http.runWithClient(() async {
        await pumpRealApp(tester,
            isAppLockEnabled: true,
            localAuthentication: FakeLocalAuthentication(() async => false));

        expect(
          tester
              .widget<AppLockPopRouteBlocker>(find.ancestor(
                  of: find.byType(MaterialApp),
                  matching: find.byType(AppLockPopRouteBlocker)))
              .isLocked,
          same(tester
              .widget<AppLockResolver>(find.byType(AppLockResolver))
              .isLocked),
        );
      }, maintenanceClient);
    });
  });

  group('#maintenanceResolverBuilder', () {
    testWidgets('本番の Pilll の状態の URL を読み、メンテナンス中は Pilll の既定の文を通常の画面の代わりに出す',
        (tester) async {
      final requestedURLs = <Uri>[];
      await pumpApp(
        tester,
        client: MockClient((request) async {
          requestedURLs.add(request.url);
          return stateResponse(maintenance: true);
        }),
      );

      expect(requestedURLs, [
        Uri.parse('https://service-maintenance.star-kojiki.workers.dev/pilll')
      ]);
      expect(find.text('ただいまメンテナンス中です\nしばらく時間をおいてから\nもう一度お試しください'),
          findsOneWidget);
      expect(find.text('通常の画面'), findsNothing);
    });

    testWidgets('メンテナンス中でない時は通常の画面を出す', (tester) async {
      await pumpApp(tester,
          client: MockClient((_) async => stateResponse(maintenance: false)));

      expect(find.text('通常の画面'), findsOneWidget);
      expect(find.byType(MaintenanceScreen), findsNothing);
    });

    testWidgets('状態を読めない時は通常の画面を出す', (tester) async {
      await pumpApp(tester,
          client: MockClient(
              (_) async => throw http.ClientException('connection failed')));

      expect(find.text('通常の画面'), findsOneWidget);
      expect(find.byType(MaintenanceScreen), findsNothing);
    });
  });
}
