import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history_value.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/pill_sheet_modified_history_card.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../helper/fake.dart';
import '../../../../helper/mock.mocks.dart';

void main() {
  final mockToday = DateTime(2026, 9, 10);

  setUp(() {
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    when(mockTodayRepository.now()).thenReturn(mockToday);
    todayRepository = mockTodayRepository;
  });

  PillSheetModifiedHistory createdPillSheetHistory(int index) {
    return PillSheetModifiedHistory(
      id: 'history_$index',
      actionType: PillSheetModifiedActionType.createdPillSheet.name,
      estimatedEventCausingDate: mockToday.subtract(Duration(days: index)),
      createdAt: mockToday.subtract(Duration(days: index)),
      value: const PillSheetModifiedHistoryValue(),
      beforePillSheetGroup: null,
      afterPillSheetGroup: null,
    );
  }

  Widget subject(
      {required User user, required List<PillSheetModifiedHistory> histories}) {
    return ProviderScope(
      child: MaterialApp(
        home: Material(
          child: SingleChildScrollView(
            child: CalendarPillSheetModifiedHistoryCard(
                histories: histories, user: user),
          ),
        ),
      ),
    );
  }

  group('#CalendarPillSheetModifiedHistoryCard', () {
    // iPhone 相当の画面幅。カードの横幅でロックオーバーレイの必要な高さが決まるため実機に寄せる
    setUp(() {
      final view = TestWidgetsFlutterBinding.ensureInitialized()
          .platformDispatcher
          .views
          .first;
      view.physicalSize = const Size(1170, 2532);
      view.devicePixelRatio = 3.0;
      addTearDown(view.reset);
    });

    testWidgets('無料ユーザーで服薬変更履歴が1件だけでも、ロックオーバーレイがオーバーフローせず「くわしくみる」が表示される',
        (tester) async {
      await tester.pumpWidget(subject(
          user: const User(isPremium: false),
          histories: [createdPillSheetHistory(0)]));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(L.viewMoreDetails), findsOneWidget);
    });

    testWidgets('無料ユーザーでロックオーバーレイが履歴リストより高い場合、「くわしくみる」がカードの内側に収まる',
        (tester) async {
      await tester.pumpWidget(subject(
          user: const User(isPremium: false),
          histories: [createdPillSheetHistory(0)]));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(AppOutlinedButton)).bottom,
        lessThanOrEqualTo(tester
            .getRect(find.byType(CalendarPillSheetModifiedHistoryCard))
            .bottom),
      );
    });

    testWidgets('無料ユーザーで服薬変更履歴が十分にある場合も、オーバーフローせず「くわしくみる」が表示される',
        (tester) async {
      await tester.pumpWidget(
        subject(
            user: const User(isPremium: false),
            histories: List.generate(10, createdPillSheetHistory)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(L.viewMoreDetails), findsOneWidget);
    });

    testWidgets('プレミアム会員の場合、ロックオーバーレイを表示しない', (tester) async {
      await tester.pumpWidget(subject(
          user: const User(isPremium: true),
          histories: [createdPillSheetHistory(0)]));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(L.viewMoreDetails), findsNothing);
    });

    // iPhone 16 Pro の画面幅。タミル語の見出しで Premium の札がはみ出すことを実際に確かめた幅
    const iPhone16ProPhysicalSize = Size(1206, 2622);

    testWidgets('表示言語がタミル語の無料ユーザーの場合、見出しが折り返し、Premium の札がカードの中身の幅に収まる',
        (tester) async {
      tester.view.physicalSize = iPhone16ProPhysicalSize;
      L = lookupAppLocalizations(const Locale('ta'));
      addTearDown(() => L = lookupAppLocalizations(const Locale('ja')));

      await tester.pumpWidget(
          subject(user: const User(isPremium: false), histories: []));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // 見出しの文字サイズは 20 で、2 行以上に折り返すと高さが 40 以上になる
      expect(tester.getSize(find.text(L.medicationHistory)).height,
          greaterThanOrEqualTo(40));
      // 16 はカードの中身の右の余白
      expect(
        tester.getRect(find.byType(PremiumBadge)).right,
        lessThanOrEqualTo(tester
                .getRect(find.byType(CalendarPillSheetModifiedHistoryCard))
                .right -
            16),
      );
    });

    testWidgets('表示言語が日本語の無料ユーザーの場合、見出しと Premium の札が間を空けずに 1 行に並ぶ',
        (tester) async {
      tester.view.physicalSize = iPhone16ProPhysicalSize;

      await tester.pumpWidget(
          subject(user: const User(isPremium: false), histories: []));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final titleRect = tester.getRect(find.text('服用履歴'));
      final badgeRect = tester.getRect(find.byType(PremiumBadge));
      // テストのフォントは 1 文字が文字サイズの正方形 (20)。4 文字の見出しは字間を足しても幅 100 に満たず、2 行になると高さが 40 以上になる
      expect(titleRect.width, lessThan(100));
      expect(titleRect.height, lessThan(40));
      expect(badgeRect.left, titleRect.right + 8);
      expect(badgeRect.center.dy, titleRect.center.dy);
    });
  });
}
