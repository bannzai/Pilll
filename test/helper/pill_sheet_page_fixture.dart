import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake.dart';
import 'mock.mocks.dart';

/// 2 枚のピルシートを持ち、1 枚目を服用中のグループ
final twoPillSheetsGroup = PillSheetGroup(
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

/// リマインダーを使わない設定
const settingWithoutReminder = Setting(
  pillNumberForFromMenstruation: 24,
  durationMenstruation: 4,
  isOnReminder: false,
  timezoneDatabaseName: null,
);

/// 広告と課金の案内を出さないプレミアムの利用者。課金状態の正は RevenueCat の CustomerInfo のため、
/// プレミアムの状態は、この利用者と合わせて customerInfoProviderOverride(premiumCustomerInfo) で作る
final premiumUser = User(
    beginTrialDate: DateTime(2021, 1, 1),
    trialDeadlineDate: DateTime(2021, 1, 31));

/// [twoPillSheetsGroup] の 1 枚目を服用中の日 (2022-03-10) を今日にして、ピルシートの画面を描く準備をする
Future<void> setUpPillSheetPageTest() async {
  Environment.isTest = true;
  analytics = FakeAnalytics();
  await initializeDateFormatting('ja_JP');
  SharedPreferences.setMockInitialValues({});
  final mockTodayRepository = MockTodayService();
  when(mockTodayRepository.now()).thenReturn(DateTime(2022, 3, 10));
  todayRepository = mockTodayRepository;
}
