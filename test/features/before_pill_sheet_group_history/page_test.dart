import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/pill_sheet.dart';
import 'package:pilll/features/before_pill_sheet_group_history/page.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/user.dart';

import '../../helper/fake.dart';
import '../../helper/iphone_duo.dart';
import '../../helper/mock.mocks.dart';

void main() {
  // 2 枚のピルシートを持ち、1 枚目を服用中のグループ
  final pillSheetGroup = PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['sheet_1', 'sheet_2'],
    pillSheets: [
      for (final (index, beginDate)
          in [DateTime(2022, 3, 1), DateTime(2022, 3, 29)].indexed)
        PillSheet.v1(
          id: 'sheet_${index + 1}',
          groupIndex: index,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: beginDate,
          lastTakenDate: null,
          createdAt: DateTime(2022, 3, 1),
        ),
    ],
    createdAt: DateTime(2022, 3, 1),
  );
  const setting = Setting(
    pillNumberForFromMenstruation: 24,
    durationMenstruation: 4,
    isOnReminder: false,
    timezoneDatabaseName: null,
  );
  // 広告と課金の案内を出さないプレミアムの利用者
  final user = User(
      isPremium: true,
      beginTrialDate: DateTime(2021, 1, 1),
      trialDeadlineDate: DateTime(2021, 1, 31));

  setUp(() async {
    Environment.isTest = true;
    analytics = FakeAnalytics();
    await initializeDateFormatting('ja_JP');
    SharedPreferences.setMockInitialValues({});
    final mockTodayRepository = MockTodayService();
    when(mockTodayRepository.now()).thenReturn(DateTime(2022, 3, 10));
    todayRepository = mockTodayRepository;
  });

  group('#BeforePillSheetGroupHistoryPage', () {
    testWidgets('iPhone Duo の外側の画面で、ヘッダーとピルシートの横スクロールは時刻・電波の列の手前で止まる',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            userProvider.overrideWith((ref) => Stream.value(user)),
            settingProvider.overrideWith((ref) => Stream.value(setting)),
            beforePillSheetGroupProvider
                .overrideWith((ref) async => pillSheetGroup),
            latestPillSheetGroupProvider.overrideWith((ref) =>
                Stream.value(pillSheetGroup.copyWith(id: 'latest_group_id'))),
          ],
          child: const MaterialApp(home: BeforePillSheetGroupHistoryPage()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
      expect(tester.getRect(find.byType(PageView)).right,
          iPhoneDuoOuterSafeAreaRight);
      // 画面幅ではなく使える幅からページ幅を決め、ピルシート (幅 316 と左右の余白 10 ずつ) が縮まず中央に出る
      expect(
          tester
              .getSize(find.byType(HistoricalPillsheetGroupPagePillSheet).first)
              .width,
          moreOrLessEquals(316, epsilon: 0.1));
      expect(
          tester
              .getCenter(
                  find.byType(HistoricalPillsheetGroupPagePillSheet).first)
              .dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
    });

    testWidgets('前回のピルシートグループが無い時も、画面は時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProvider.overrideWith((ref) => Stream.value(user)),
            settingProvider.overrideWith((ref) => Stream.value(setting)),
            beforePillSheetGroupProvider.overrideWith((ref) async => null),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(home: BeforePillSheetGroupHistoryPage()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
    });
  });
}
