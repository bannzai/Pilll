import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/native/widget.dart';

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
