import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/features/record/page.dart';
import 'package:pilll/provider/app_is_released.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';

import '../../helper/iphone_duo.dart';
import '../../helper/mock.mocks.dart';
import '../../helper/fake.dart';
import '../../helper/pill_sheet_page_fixture.dart';

void main() {
  setUp(setUpPillSheetPageTest);

  // [twoPillSheetsGroup] を記録中のグループとして記録の画面を描く
  Future<void> pumpRecordPageBody(WidgetTester tester) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
          appIsReleasedProvider.overrideWith((ref) => true),
          sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
          remoteConfigParameterProvider
              .overrideWithValue(RemoteConfigParameter()),
          isLinkedProvider.overrideWithValue(true),
          userProvider.overrideWith((ref) => Stream.value(premiumUser)),
          customerInfoProviderOverride(premiumCustomerInfo),
          settingProvider
              .overrideWith((ref) => Stream.value(settingWithoutReminder)),
          latestPillSheetGroupProvider
              .overrideWith((ref) => Stream.value(twoPillSheetsGroup)),
        ],
        child: MaterialApp(
          home: RecordPageBody(
              pillSheetGroup: twoPillSheetsGroup,
              setting: settingWithoutReminder,
              user: premiumUser,
              isLinkedLoginProvider: true),
        ),
      ),
    );
    await tester.pump();
  }

  group('#RecordPageBody', () {
    testWidgets('iPhone Duo の外側の画面で、ヘッダーとピルシートの横スクロールは時刻・電波の列の手前で止まる',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await pumpRecordPageBody(tester);

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
      expect(tester.getRect(find.byType(PageView)).right,
          iPhoneDuoOuterSafeAreaRight);
      // 画面幅ではなく使える幅からページ幅を決め、ピルシートが縮まず中央に出る
      expect(tester.getSize(find.byType(RecordPagePillSheet).first).width,
          moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
      expect(tester.getCenter(find.byType(RecordPagePillSheet).first).dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
    });

    testWidgets('服用中のピルシートが最後の 1 枚の時は、そのピルシートを中央に表示する', (tester) async {
      bindIPhoneDuoOuterView(tester);
      when(todayRepository.now()).thenReturn(DateTime(2022, 4, 5));
      await pumpRecordPageBody(tester);

      expect(
          tester
              .getCenter(find.byWidgetPredicate((widget) =>
                  widget is RecordPagePillSheet &&
                  widget.pillSheet.id == 'sheet_2'))
              .dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
    });

    testWidgets('服用中でない 2 枚目を表示している時に iPhone Duo を開いても、2 枚目が元の幅のまま中央に残る',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await pumpRecordPageBody(tester);
      tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
      await tester.pump();

      bindIPhoneDuoInnerView(tester);
      await tester.pump();

      expect(tester.takeException(), isNull);
      final secondPillSheet = find.byWidgetPredicate((widget) =>
          widget is RecordPagePillSheet && widget.pillSheet.id == 'sheet_2');
      expect(tester.getSize(secondPillSheet).width,
          moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
      expect(tester.getCenter(secondPillSheet).dx,
          moreOrLessEquals(iPhoneDuoInnerSafeAreaRight / 2, epsilon: 0.1));
    });
  });
}
