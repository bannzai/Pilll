import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/initial_setting/premium_trial/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/mock.mocks.dart';

void main() {
  group('#IntiialSettingPremiumTrialStartPage', () {
    /// 表示言語を [languageCode] にして、初期設定の最後の画面を [size] の画面に描く。変えた表示言語はテストの後に戻す。
    Future<void> pumpPage(WidgetTester tester, {required String languageCode, required Size size}) async {
      await initializeDateFormatting();
      L = lookupAppLocalizations(Locale(languageCode));
      Intl.defaultLocale = languageCode;
      addTearDown(() {
        L = lookupAppLocalizations(const Locale('ja'));
        Intl.defaultLocale = null;
      });
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      // overrideWith の引数は同期の関数で await できないため、先に取得しておく
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
            userProvider.overrideWith((ref) => Stream.value(const User())),
          ],
          child: MaterialApp(
            // 画面は user の取得後にだけ表示される前提で userProvider の値を読む
            home: Consumer(
              builder: (context, ref, _) => ref.watch(userProvider).hasValue ? const IntiialSettingPremiumTrialStartPage() : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    /// 画面に出ている画像のアセットのパスを、出ている順に返す。
    Iterable<String> assetNames(WidgetTester tester) =>
        tester.widgetList<Image>(find.byType(Image)).map((image) => (image.image as AssetImage).assetName);

    testWidgets('英語では画面に日本語の文字が無く、通知の見本が英語で出て、日本語の写った GIF は出ない', (tester) async {
      await pumpPage(tester, languageCode: 'en', size: const Size(390, 844));

      expect(tester.widgetList<Text>(find.byType(Text)).map((text) => text.data!).where((text) => text.contains(RegExp('[ぁ-んァ-ヶ一-龠]'))), isEmpty);
      expect(assetNames(tester), isNot(contains(endsWith('-quick-record.gif'))));
      expect(find.text('Taken'), findsOneWidget);
    });

    testWidgets('日本語では端末を録画した GIF が、角を切り抜かれずに出る', (tester) async {
      await pumpPage(tester, languageCode: 'ja', size: const Size(390, 844));

      expect(assetNames(tester), contains(endsWith('-quick-record.gif')));
      expect(find.byType(ClipRRect), findsNothing);
    });

    testWidgets('説明が収まらない低い画面 (iPhone SE 第 1 世代) のドイツ語でも、はみ出さず、開始のボタンが画面の中に出る', (tester) async {
      await pumpPage(tester, languageCode: 'de', size: const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, greaterThan(0));
      expect(tester.getRect(find.byType(AppOutlinedButton)).bottom, lessThanOrEqualTo(568));
    });
  });
}
