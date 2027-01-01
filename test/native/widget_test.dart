import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/native/widget.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../helper/mock.mocks.dart';

void main() {
  // home_widget plugin の Dart 側が使う MethodChannel
  const homeWidgetChannel = MethodChannel('home_widget');

  group('#syncActivePillSheetValue', () {
    test(
      'ピルシートグループが無い時は、値が null のキーも data: null のまま plugin の saveWidgetData に渡す',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final homeWidgetCalls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(homeWidgetChannel, (call) async {
          homeWidgetCalls.add(call);
          return true;
        });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance.defaultBinaryMessenger
              .setMockMethodCallHandler(homeWidgetChannel, null),
        );

        await syncActivePillSheetValue(pillSheetGroup: null);

        // saveWidgetData に渡した id と data の対応
        final savedWidgetData = {
          for (final call in homeWidgetCalls.where(
            (call) => call.method == 'saveWidgetData',
          ))
            (call.arguments as Map)['id']: (call.arguments as Map)['data'],
        };
        expect(savedWidgetData, containsPair('pillSheetLastTakenDate', null));
        expect(savedWidgetData, containsPair('pillSheetTodayPillNumber', null));
        expect(
          savedWidgetData,
          containsPair('pillSheetGroupTodayPillNumber', null),
        );
        expect(
          savedWidgetData,
          containsPair('pillSheetEndDisplayPillNumber', null),
        );
        expect(
          savedWidgetData,
          containsPair('settingPillSheetAppearanceMode', null),
        );
        expect(
          savedWidgetData,
          containsPair('pillSheetGroupPillSheetAppearanceMode', null),
        );
      },
    );

    // 今日を 2026-12-14 とし、2026-12-10 に始めた 28 錠のシート (今日は 5 番目) を今日まで服用した状態
    final beginDate = DateTime.parse('2026-12-10');
    final lastTakenDate = DateTime.parse('2026-12-14');
    final typeInfo = PillSheetTypeInfo(
      dosingPeriod: PillSheetType.pillsheet_28_0.dosingPeriod,
      name: PillSheetType.pillsheet_28_0.fullName,
      totalCount: PillSheetType.pillsheet_28_0.totalCount,
      pillSheetTypeReferencePath: PillSheetType.pillsheet_28_0.rawPath,
    );
    for (final MapEntry(key: version, value: pillSheet) in {
      'v1': PillSheet.v1(
        id: 'pill_sheet_id',
        groupIndex: 0,
        beginDate: beginDate,
        lastTakenDate: lastTakenDate,
        createdAt: beginDate,
        typeInfo: typeInfo,
        restDurations: [],
      ),
      'v2': PillSheet.v2(
        id: 'pill_sheet_id',
        groupIndex: 0,
        beginDate: beginDate,
        createdAt: beginDate,
        typeInfo: typeInfo,
        restDurations: [],
        pills: Pill.testGenerateAndIterateTo(
          pillSheetType: PillSheetType.pillsheet_28_0,
          fromDate: beginDate,
          lastTakenDate: lastTakenDate,
          pillTakenCount: 2,
        ),
      ),
    }.entries) {
      for (final (description, deletedAt, expected) in [
        (
          '破棄していないピルシートグループ ($version) の時は、ピル番号・服用日・表示の設定を渡す',
          null,
          {
            'pillSheetLastTakenDate': lastTakenDate.millisecondsSinceEpoch,
            'pillSheetTodayPillNumber': 5,
            // 開始番号が 11 のため、5 日目は 15
            'pillSheetGroupTodayPillNumber': 15,
            'pillSheetEndDisplayPillNumber': 120,
            'settingPillSheetAppearanceMode': 'cyclicSequential',
            'pillSheetGroupPillSheetAppearanceMode': 'cyclicSequential',
          },
        ),
        (
          '破棄したピルシートグループ ($version) の時は、期間が今日を含んでいても、ピルシートグループが無い時と同じ null を渡す',
          lastTakenDate,
          {
            'pillSheetLastTakenDate': null,
            'pillSheetTodayPillNumber': null,
            'pillSheetGroupTodayPillNumber': null,
            'pillSheetEndDisplayPillNumber': null,
            'settingPillSheetAppearanceMode': null,
            'pillSheetGroupPillSheetAppearanceMode': null,
          },
        ),
      ]) {
        test(description, () async {
          TestWidgetsFlutterBinding.ensureInitialized();
          final originalTodayRepository = todayRepository;
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now()).thenReturn(DateTime.parse('2026-12-14'));
          final homeWidgetCalls = <MethodCall>[];
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(homeWidgetChannel, (call) async {
            homeWidgetCalls.add(call);
            return true;
          });
          addTearDown(() {
            todayRepository = originalTodayRepository;
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(homeWidgetChannel, null);
          });

          await syncActivePillSheetValue(
            pillSheetGroup: PillSheetGroup(
              pillSheetIDs: ['pill_sheet_id'],
              pillSheets: [pillSheet],
              createdAt: beginDate,
              deletedAt: deletedAt,
              displayNumberSetting: const PillSheetGroupDisplayNumberSetting(beginPillNumber: 11, endPillNumber: 120),
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            ),
          );

          expect({
            for (final call in homeWidgetCalls.where((call) => call.method == 'saveWidgetData'))
              if (expected.containsKey((call.arguments as Map)['id'])) (call.arguments as Map)['id']: (call.arguments as Map)['data'],
          }, expected);
        });
      }
    }

    // ネイティブ側は {number} を番号に置き換えて表示するため、全言語の書式に {number} がそのまま残ることを確かめる
    for (final locale in AppLocalizations.supportedLocales) {
      test('表示言語が $locale の時は、その言語の番号の書式と、服用済み・シートが無い時・プレミアム会員だけの機能の文言を渡す', () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final homeWidgetCalls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(homeWidgetChannel, (call) async {
          homeWidgetCalls.add(call);
          return true;
        });
        final originalL = L;
        L = lookupAppLocalizations(locale);
        addTearDown(() {
          L = originalL;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(homeWidgetChannel, null);
        });

        await syncActivePillSheetValue(pillSheetGroup: null);

        // saveWidgetData に渡した id と data の対応
        final savedWidgetData = {
          for (final call in homeWidgetCalls.where((call) => call.method == 'saveWidgetData'))
            (call.arguments as Map)['id']: (call.arguments as Map)['data'],
        };
        expect((savedWidgetData['widgetPillNumberFormat'] as String).replaceAll('{number}', '5'), L.withNumber('5'));
        expect((savedWidgetData['widgetDayNumberFormat'] as String).replaceAll('{number}', '5'), L.withDay('5'));
        expect(savedWidgetData['widgetPillNumberFormat'], contains('{number}'));
        expect(savedWidgetData['widgetDayNumberFormat'], contains('{number}'));
        expect(savedWidgetData['widgetAlreadyTakenLabel'], L.alreadyTaken);
        expect(savedWidgetData['widgetPillSheetNotFoundLabel'], L.homeWidgetPillSheetNotFound);
        expect(savedWidgetData['widgetPremiumOnlyLabel'], L.homeWidgetPremiumOnly);
      });
    }
  });

  group('#syncUserStatus', () {
    test('ユーザーが無い時は data: null のまま plugin の saveWidgetData に渡す', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final homeWidgetCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(homeWidgetChannel, (call) async {
        homeWidgetCalls.add(call);
        return true;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(homeWidgetChannel, null),
      );

      await syncUserStatus(user: null);

      expect(
        homeWidgetCalls
            .where((call) => call.method == 'saveWidgetData')
            .single
            .arguments,
        {'id': 'userIsPremiumOrTrial', 'data': null},
      );
    });
  });
}
