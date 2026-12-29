import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/feature_appeal/quick_record/quick_record_help_page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/user.dart';

void main() {
  group('#QuickRecordHelpPage', () {
    List<Override> helpPageProviderOverrides() {
      return [
        userProvider.overrideWith((ref) => Stream.value(const User())),
        settingProvider.overrideWith(
          (ref) => Stream.value(
            const Setting(
              pillNumberForFromMenstruation: 22,
              durationMenstruation: 5,
              isOnReminder: false,
              timezoneDatabaseName: null,
            ),
          ),
        ),
      ];
    }

    testWidgets('見出し・本文の Text Widget が表示される', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: helpPageProviderOverrides(),
          child: const MaterialApp(home: QuickRecordHelpPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Text), findsAtLeast(2));
    });

    testWidgets('PrimaryButton が表示される', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: helpPageProviderOverrides(),
          child: const MaterialApp(home: QuickRecordHelpPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('AppBar と戻るボタンが表示される', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: helpPageProviderOverrides(),
          child: const MaterialApp(home: QuickRecordHelpPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('英語では画面に日本語の文字が無く、日本語の写った GIF も出ない', (tester) async {
      await initializeDateFormatting();
      L = lookupAppLocalizations(const Locale('en'));
      Intl.defaultLocale = 'en';
      addTearDown(() {
        L = lookupAppLocalizations(const Locale('ja'));
        Intl.defaultLocale = null;
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: helpPageProviderOverrides(),
          child: const MaterialApp(home: QuickRecordHelpPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widgetList<Text>(find.byType(Text)).map((text) => text.data!).where((text) => text.contains(RegExp('[ぁ-んァ-ヶ一-龠]'))),
        isEmpty,
      );
      expect(
        tester.widgetList<Image>(find.byType(Image)).map((image) => (image.image as AssetImage).assetName),
        isNot(contains(endsWith('-quick-record.gif'))),
      );
    });

    testWidgets('日本語では GIF が角を丸く切り抜かれて出る', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: helpPageProviderOverrides(),
          child: const MaterialApp(home: QuickRecordHelpPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ClipRRect>(
              find.ancestor(
                of: find.byWidgetPredicate(
                  (widget) => widget is Image && (widget.image as AssetImage).assetName.endsWith('-quick-record.gif'),
                ),
                matching: find.byType(ClipRRect),
              ),
            )
            .borderRadius,
        BorderRadius.circular(12),
      );
    });
  });
}
