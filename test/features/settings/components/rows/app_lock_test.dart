import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/features/settings/components/rows/app_lock.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helper/fake.dart';
import '../../../app_lock/fake_local_authentication.dart';

/// 設定行だけを出し、保存先を返す。[isAppLockEnabled] は保存されている設定で、null は一度も切り替えていない端末
Future<SharedPreferences> pumpRow(
  WidgetTester tester, {
  required bool? isAppLockEnabled,
  required FakeLocalAuthentication localAuthentication,
}) async {
  analytics = FakeAnalytics();
  SharedPreferences.setMockInitialValues({
    if (isAppLockEnabled != null) BoolKey.isAppLockEnabled: isAppLockEnabled
  });
  final sharedPreferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        localAuthenticationProvider.overrideWithValue(localAuthentication),
      ],
      child: const MaterialApp(home: Material(child: AppLockRow())),
    ),
  );
  return sharedPreferences;
}

/// スイッチが ON で表示されているかどうか
bool isSwitchOn(WidgetTester tester) =>
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

/// 保存する値は切り替えた後にしか決まらないため、タップの代わりに SwitchListTile の onChanged を呼ぶ
void changeSwitch(WidgetTester tester, {required bool value}) => tester
    .widget<SwitchListTile>(find.byType(SwitchListTile))
    .onChanged!(value);

void main() {
  group('#AppLockRow', () {
    for (final (isAppLockEnabled, expected) in [
      (null, false),
      (false, false),
      (true, true)
    ]) {
      testWidgets(
          '保存されている設定が $isAppLockEnabled の端末はスイッチが ${expected ? 'ON' : 'OFF'}',
          (tester) async {
        await pumpRow(tester,
            isAppLockEnabled: isAppLockEnabled,
            localAuthentication: FakeLocalAuthentication(() async => true));

        expect(isSwitchOn(tester), expected);
        expect(find.text('アプリをロックする'), findsOneWidget);
      });
    }

    testWidgets('ON に切り替えると本人確認を求め、通った時に初めて ON になる', (tester) async {
      final authentication = Completer<bool>();
      final sharedPreferences = await pumpRow(tester,
          isAppLockEnabled: null,
          localAuthentication:
              FakeLocalAuthentication(() => authentication.future));

      changeSwitch(tester, value: true);
      await tester.pumpAndSettle();
      expect(sharedPreferences.getBool(BoolKey.isAppLockEnabled), isNull);
      expect(isSwitchOn(tester), isFalse);

      authentication.complete(true);
      await tester.pumpAndSettle();
      expect(sharedPreferences.getBool(BoolKey.isAppLockEnabled), isTrue);
      expect(isSwitchOn(tester), isTrue);
    });

    for (final (onAuthenticate, scenario)
        in <(Future<bool> Function(), String)>[
      (() async => false, '本人でないと判定された'),
      (
        () async => throw const LocalAuthException(
            code: LocalAuthExceptionCode.userCanceled),
        '本人確認をキャンセルした'
      ),
    ]) {
      testWidgets('ON に切り替える時に$scenario場合は、ON にならずエラーも出さない', (tester) async {
        final sharedPreferences = await pumpRow(tester,
            isAppLockEnabled: null,
            localAuthentication: FakeLocalAuthentication(onAuthenticate));

        changeSwitch(tester, value: true);
        await tester.pumpAndSettle();

        expect(sharedPreferences.getBool(BoolKey.isAppLockEnabled), isNull);
        expect(isSwitchOn(tester), isFalse);
        expect(find.byType(AlertDialog), findsNothing);
      });
    }

    testWidgets('端末に本人確認の方法が設定されていない時は、ON にならず理由を出す', (tester) async {
      final sharedPreferences = await pumpRow(
        tester,
        isAppLockEnabled: null,
        localAuthentication: FakeLocalAuthentication(
          () async => throw const LocalAuthException(
              code: LocalAuthExceptionCode.noCredentialsSet),
        ),
      );

      changeSwitch(tester, value: true);
      await tester.pumpAndSettle();

      expect(sharedPreferences.getBool(BoolKey.isAppLockEnabled), isNull);
      expect(isSwitchOn(tester), isFalse);
      expect(
          find.text(
              '端末に画面ロックが設定されていません。端末の設定で顔認証・指紋認証またはパスコードを設定してから、もう一度お試しください'),
          findsOneWidget);
    });

    testWidgets('OFF に切り替える時は、本人確認を求めずに OFF にする', (tester) async {
      final localAuthentication = FakeLocalAuthentication(() async => false);
      final sharedPreferences = await pumpRow(tester,
          isAppLockEnabled: true, localAuthentication: localAuthentication);

      changeSwitch(tester, value: false);
      await tester.pumpAndSettle();

      expect(sharedPreferences.getBool(BoolKey.isAppLockEnabled), isFalse);
      expect(isSwitchOn(tester), isFalse);
      expect(localAuthentication.authenticateCallCount, 0);
    });
  });
}
