import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/feature_appeal/future_schedule/future_schedule_help_page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';

void main() {
  group('#FutureScheduleHelpPage', () {
    testWidgets('見出し・本文の Text Widget が表示される', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: FutureScheduleHelpPage()),
        ),
      );
      await tester.pump();

      // 見出しと本文で少なくとも2つの Text が存在する
      expect(find.byType(Text), findsAtLeast(2));
    });

    testWidgets('PrimaryButton が表示される', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: FutureScheduleHelpPage()),
        ),
      );
      await tester.pump();

      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('AppBar と戻るボタンが表示される', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: FutureScheduleHelpPage()),
        ),
      );
      await tester.pump();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    group('表示言語ごとの曜日', () {
      /// [languageCode] の表示言語で機能紹介の画面を描く。変えた表示言語はテストの後に日本語へ戻す。
      Future<void> pumpHelpPage(WidgetTester tester, {required String languageCode}) async {
        await initializeDateFormatting();
        L = lookupAppLocalizations(Locale(languageCode));
        Intl.defaultLocale = languageCode;
        addTearDown(() {
          L = lookupAppLocalizations(const Locale('ja'));
          Intl.defaultLocale = null;
        });
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: FutureScheduleHelpPage()),
          ),
        );
        await tester.pump();
      }

      testWidgets('英語では曜日が英語で日曜日から順に並び、画面に日本語の文字が無い', (tester) async {
        await pumpHelpPage(tester, languageCode: 'en');

        final texts = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data!).toList();
        expect(texts, containsAllInOrder(['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']));
        expect(texts.where((text) => text.contains(RegExp('[ぁ-んァ-ヶ一-龠]'))), isEmpty);
      });

      testWidgets('日本語では曜日が日本語で日曜日から順に並ぶ', (tester) async {
        await pumpHelpPage(tester, languageCode: 'ja');

        expect(
          tester.widgetList<Text>(find.byType(Text)).map((text) => text.data!),
          containsAllInOrder(['日', '月', '火', '水', '木', '金', '土']),
        );
      });

      testWidgets('曜日の略記が枠の幅に収まらない言語でも、曜日は 1 行で出る', (tester) async {
        await pumpHelpPage(tester, languageCode: 'pt');

        // 文字の大きさは 11 のため、2 行に折り返すと高さは 22 以上になる
        expect(tester.getSize(find.text('dom.')).height, lessThan(22));
        // getSize は縮小前、getRect は縮小後の大きさを返す。省略されずに全文が枠の幅 36 に縮んで収まることを確かめる
        expect(tester.getSize(find.text('dom.')).width, greaterThan(36));
        expect(tester.getRect(find.text('dom.')).width, lessThanOrEqualTo(36));
      });
    });
  });
}
