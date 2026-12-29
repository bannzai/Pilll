import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/features/feature_appeal/quick_record/quick_record_notification_sample.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../helper/mock.mocks.dart';

void main() {
  group('#QuickRecordNotificationSample', () {
    /// 今日を 2026/10/15 に固定し、[languageCode] の表示言語で通知の見本を描く。変えた表示言語と今日はテストの後に戻す。
    Future<void> pumpSample(
      WidgetTester tester, {
      required String languageCode,
    }) async {
      await initializeDateFormatting();
      L = lookupAppLocalizations(Locale(languageCode));
      Intl.defaultLocale = languageCode;
      final originalTodayRepository = todayRepository;
      final todayService = MockTodayService();
      when(todayService.now()).thenReturn(DateTime(2026, 10, 15));
      todayRepository = todayService;
      addTearDown(() {
        L = lookupAppLocalizations(const Locale('ja'));
        Intl.defaultLocale = null;
        todayRepository = originalTodayRepository;
      });
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: QuickRecordNotificationSample()),
        ),
      );
      await tester.pump();
    }

    /// 画面に出ている画像のアセットのパスを、出ている順に返す。
    Iterable<String> assetNames(WidgetTester tester) => tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName);

    testWidgets('英語では通知のタイトルとアクションが英語で出て、日本語の写った GIF は出ない', (tester) async {
      await pumpSample(tester, languageCode: 'en');

      expect(
        tester.widgetList<Text>(find.byType(Text)).map((text) => text.data),
        ['Pilll', '💊 10/15 (Thu) No. 1', 'Taken'],
      );
      expect(assetNames(tester), ['images/pilll_icon.png']);
    });

    testWidgets('ドイツ語では通知のタイトルとアクションがドイツ語で出て、日本語の写った GIF は出ない', (tester) async {
      await pumpSample(tester, languageCode: 'de');

      expect(
        tester.widgetList<Text>(find.byType(Text)).map((text) => text.data),
        ['Pilll', '💊 15.10. (Do.) 1. Pille', 'Eingenommen'],
      );
      expect(assetNames(tester), ['images/pilll_icon.png']);
    });

    testWidgets('日本語では端末を録画した GIF だけが出る', (tester) async {
      await pumpSample(tester, languageCode: 'ja');

      expect(assetNames(tester).single, endsWith('-quick-record.gif'));
      expect(find.byType(Text), findsNothing);
    });
  });
}
