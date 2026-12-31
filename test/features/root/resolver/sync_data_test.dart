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

/// home_widget plugin の Dart 側が使う MethodChannel を差し替え、ウィジェットに渡した服用済みの文言を渡した順に貯めるリストを返す。
/// 値の削除 (null) もそのまま入る。テストの終わりに、差し替えと L を元に戻す
List<String?> _recordAlreadyTakenLabels(WidgetTester tester) {
  const homeWidgetChannel = MethodChannel('home_widget');
  final alreadyTakenLabels = <String?>[];
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(homeWidgetChannel, (call) async {
    if (call.method == 'saveWidgetData' &&
        (call.arguments as Map)['id'] == 'widgetAlreadyTakenLabel') {
      alreadyTakenLabels.add((call.arguments as Map)['data'] as String?);
    }
    return true;
  });
  final originalL = L;
  addTearDown(() {
    L = originalL;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(homeWidgetChannel, null);
  });
  return alreadyTakenLabels;
}

/// 端末の言語が [locale]、アプリの表示言語が [appLocale] の時の [syncDataResolver] の画面を組み立てる
Future<void> _pumpWithLocale(
  WidgetTester tester, {
  required Locale locale,
  required Locale appLocale,
  required Stream<PillSheetGroup?> pillSheetGroupStream,
  required SyncDataResolver syncDataResolver,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => Stream.value(const User())),
        latestPillSheetGroupProvider
            .overrideWith((ref) => pillSheetGroupStream),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // 本番では AppLocalizationResolver が L を入れる。debug ビルドの開発者オプションでは端末と別の言語になる
        builder: (context, child) {
          L = lookupAppLocalizations(appLocale);
          return child!;
        },
        // ListView に入れるのは、SyncDataResolver の useAutomaticKeepAlive が親に KeepAlive の受け手を前提にするため
        home: ListView(children: [syncDataResolver]),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('#SyncDataResolver', () {
    /// 今日から始まる 1 枚のシートを持ち、まだ服用していないピルシートグループを返す
    PillSheetGroup pillSheetGroup() => PillSheetGroup(
          pillSheetIDs: ['1'],
          pillSheets: [
            PillSheet.create(PillSheetType.pillsheet_21,
                beginDate: today(), lastTakenDate: null, pillTakenCount: 1),
          ],
          createdAt: now(),
        );

    testWidgets('ピルシートグループが変わらなくても、端末の言語が変わった時はウィジェットの文言を渡し直す', (tester) async {
      final alreadyTakenLabels = _recordAlreadyTakenLabels(tester);
      final group = pillSheetGroup();
      for (final locale in const [Locale('ja'), Locale('en')]) {
        await _pumpWithLocale(
          tester,
          locale: locale,
          appLocale: locale,
          pillSheetGroupStream: Stream.value(group),
          // 同じインスタンスを渡すと親の作り直しでは build されず、端末の言語への依存だけで build される
          syncDataResolver: const SyncDataResolver(),
        );
        expect(alreadyTakenLabels.last,
            lookupAppLocalizations(locale).alreadyTaken);
      }
    });

    testWidgets('端末の言語が変わらなくても、アプリの表示言語が変わった時はウィジェットの文言を渡し直す', (tester) async {
      final alreadyTakenLabels = _recordAlreadyTakenLabels(tester);
      final group = pillSheetGroup();
      for (final appLocale in const [Locale('en'), Locale('fr')]) {
        await _pumpWithLocale(
          tester,
          locale: const Locale('en'),
          appLocale: appLocale,
          pillSheetGroupStream: Stream.value(group),
          // L は変わっても build を起こさないため、別のインスタンスを渡して build し直させる
          // ignore: prefer_const_constructors
          syncDataResolver: SyncDataResolver(),
        );
        expect(alreadyTakenLabels.last,
            lookupAppLocalizations(appLocale).alreadyTaken);
      }
    });

    testWidgets('ピルシートグループの取得に失敗している時は、言語が変わってもウィジェットに値を渡さない', (tester) async {
      final alreadyTakenLabels = _recordAlreadyTakenLabels(tester);
      for (final locale in const [Locale('ja'), Locale('en')]) {
        await _pumpWithLocale(
          tester,
          locale: locale,
          appLocale: locale,
          pillSheetGroupStream: Stream.error(Exception('取得に失敗')),
          syncDataResolver: const SyncDataResolver(),
        );
      }
      expect(alreadyTakenLabels, isEmpty);
    });
  });
}
