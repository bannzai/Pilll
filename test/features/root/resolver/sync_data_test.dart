import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/root/resolver/sync_data.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/datetime/day.dart';

void main() {
  group('#SyncDataResolver', () {
    testWidgets('ピルシートグループが変わらなくても、端末の言語が変わった時はウィジェットの文言を渡し直す', (tester) async {
      // home_widget plugin の Dart 側が使う MethodChannel
      const homeWidgetChannel = MethodChannel('home_widget');
      // ウィジェットに渡した服用済みの文言。渡した順に並ぶ
      final alreadyTakenLabels = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(homeWidgetChannel, (call) async {
        if (call.method == 'saveWidgetData' &&
            (call.arguments as Map)['id'] == 'widgetAlreadyTakenLabel') {
          alreadyTakenLabels.add((call.arguments as Map)['data'] as String);
        }
        return true;
      });
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [
          PillSheet.create(PillSheetType.pillsheet_21,
              beginDate: today(), lastTakenDate: null, pillTakenCount: 1),
        ],
        createdAt: now(),
      );
      final originalL = L;
      addTearDown(() {
        L = originalL;
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(homeWidgetChannel, null);
      });

      /// 端末の言語が [locale] の時の画面を組み立てる
      Future<void> pumpWithLocale(Locale locale) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              userProvider.overrideWith((ref) => Stream.value(const User())),
              latestPillSheetGroupProvider
                  .overrideWith((ref) => Stream.value(pillSheetGroup)),
            ],
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              // 本番の AppLocalizationResolver の release ビルドと同じく、Localizations の言語を L に入れる
              builder: (context, child) {
                L = AppLocalizations.of(context)!;
                return child!;
              },
              // ListView に入れるのは、SyncDataResolver の useAutomaticKeepAlive が親に KeepAlive の受け手を前提にするため
              home: ListView(children: const [SyncDataResolver()]),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpWithLocale(const Locale('ja'));
      expect(alreadyTakenLabels.last,
          lookupAppLocalizations(const Locale('ja')).alreadyTaken);

      await pumpWithLocale(const Locale('en'));
      expect(alreadyTakenLabels.last,
          lookupAppLocalizations(const Locale('en')).alreadyTaken);
    });
  });
}
