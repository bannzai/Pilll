import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/features/initial_setting/today_pill_number/page.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/yaz_flex_initial_setting_attribute.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/environment.dart';

import '../../../helper/fake.dart';
import '../../../helper/mock.mocks.dart';
import '../../../helper/pump_ignoring_overflow.dart';
import '../../../helper/setting_pill_sheet.dart';

void main() {
  setUp(() {
    Environment.isTest = true;
    analytics = MockAnalytics();
  });

  group('#InitialSettingSelectTodayPillNumberPage', () {
    testWidgets('開いている間に同じ ID の利用者の通知がもう 1 回届いても、例外が出ず、選んだピルシートと今日飲む番号が表示される', (tester) async {
      final userChanges = StreamController<firebase_auth.User?>();
      final container = ProviderContainer(
        overrides: [
          firebaseUserStateProvider.overrideWith((ref) => userChanges.stream),
          remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
          setYazFlexInitialSettingAttributeProvider.overrideWithValue(({required bool isYazFlex}) async {}),
        ],
      );
      addTearDown(userChanges.close);
      addTearDown(container.dispose);
      container.listen(firebaseUserStateProvider, (_, __) {});
      // databaseProvider は最初の通知が届くまで FirebaseAuth を直接読むため、画面を開く前に 1 回目の通知を届ける
      userChanges.add(FakeFirebaseAuthUser(fakeUID: 'user_1'));
      await tester.pump();
      container.listen(initialSettingStateNotifierProvider, (_, __) {});
      // Riverpod は待ち中のタイマーがある間は次の更新を予約しない。read した autoDispose の Provider を片付けるタイマーを先に終わらせ、次の通知が画面に届くようにする
      await tester.pump(Duration.zero);
      final store = container.read(initialSettingStateNotifierProvider.notifier);
      store.addPillSheetType(PillSheetType.pillsheet_28_0);
      store.setTodayPillNumber(pageIndex: 0, pillNumberInPillSheet: 3);
      await pumpIgnoringOverflow(
        tester,
        size: const Size(402, 874),
        screen: UncontrolledProviderScope(container: container, child: const InitialSettingSelectTodayPillNumberPage()),
      );

      final databaseBeforeNotification = container.read(databaseProvider);
      userChanges.add(FakeFirebaseAuthUser(fakeUID: 'user_1'));
      // 1 回目で通知を Provider に届け、2 回目で作り直しがあれば画面に反映する
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(container.read(databaseProvider), isNot(same(databaseBeforeNotification)));
      expect(settingPillSheetPillNumberTexts(tester, pageIndex: 0), [for (var number = 1; number <= 28; number++) '$number']);
      expect(settingPillSheetSelectedPillNumbers(tester, pageIndex: 0), [3]);
    });
  });
}
