import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/components/organisms/calendar/week/week_calendar.dart';
import 'package:pilll/entity/diary.codegen.dart';
import 'package:pilll/entity/schedule.codegen.dart';
import 'package:pilll/features/calendar/components/diary_or_schedule/diary_or_schedule_sheet.dart';
import 'package:pilll/features/diary_post/diary_confirmation_sheet.dart';
import 'package:pilll/features/diary_post/page.dart';
import 'package:pilll/features/schedule_post/page.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/diary.dart';
import 'package:pilll/provider/diary_setting.dart';
import 'package:pilll/provider/schedule.dart';
import 'package:pilll/provider/user.dart';

import '../../../../helper/mock.mocks.dart';

void main() {
  group('#transitionWhenCalendarDayTapped', () {
    group('予定がある日の選択シート', () {
      final date = DateTime(2022, 3, 2);
      final diary = Diary(
        date: date,
        createdAt: date,
        physicalConditions: [],
        hasSex: false,
        memo: '保存した日記',
      );

      // 選択シートを開いた状態にする。diariesStream はシートを開いた後の日記の一覧
      Future<void> openSheet(
        WidgetTester tester, {
        required List<Diary> diariesWhenOpened,
        required Stream<List<Diary>> diariesStream,
      }) async {
        await initializeDateFormatting('ja_JP');
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
              diariesForMonthProvider
                  .overrideWith((ref, month) => diariesStream),
              userProvider.overrideWith((ref) => const Stream.empty()),
              diarySettingProvider.overrideWith((ref) => const Stream.empty()),
              schedulesForDateProvider
                  .overrideWith((ref, date) => const Stream.empty()),
            ],
            child: const MaterialApp(home: Scaffold()),
          ),
        );
        transitionWhenCalendarDayTapped(
          tester.element(find.byType(Scaffold)),
          date: date,
          diaries: diariesWhenOpened,
          schedules: [
            Schedule(title: '通院', date: date, createdDateTime: date),
          ],
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      // 遷移先は読み込み中の表示のアニメーションが続くことがあるため、pumpAndSettle を使わない
      Future<void> showDiary(WidgetTester tester) async {
        tester
            .widget<DiaryOrScheduleSheet>(find.byType(DiaryOrScheduleSheet))
            .showDiary();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('シートを開いた後に日記を削除した時は、空の日記の投稿画面が開く', (tester) async {
        final diaries = StreamController<List<Diary>>();
        addTearDown(diaries.close);
        diaries.add([diary]);
        await openSheet(
          tester,
          diariesWhenOpened: [diary],
          diariesStream: diaries.stream,
        );

        diaries.add([]);
        await tester.pump();
        await tester.pump();
        await showDiary(tester);

        expect(find.byType(DiaryConfirmationSheet), findsNothing);
        final page = tester.widget<DiaryPostPage>(find.byType(DiaryPostPage));
        expect(page.date, date);
        expect(page.diary, isNull);
      });

      testWidgets('シートを開いた後に日記を保存した時は、保存した日記の確認シートが開く', (tester) async {
        final diaries = StreamController<List<Diary>>();
        addTearDown(diaries.close);
        diaries.add([]);
        await openSheet(
          tester,
          diariesWhenOpened: [],
          diariesStream: diaries.stream,
        );

        diaries.add([diary]);
        await tester.pump();
        await tester.pump();
        await showDiary(tester);

        expect(find.byType(DiaryPostPage), findsNothing);
        expect(find.byType(DiaryConfirmationSheet), findsOneWidget);
        expect(find.text('保存した日記'), findsOneWidget);
      });

      testWidgets('日記がある日は、日記の確認シートが開く', (tester) async {
        await openSheet(
          tester,
          diariesWhenOpened: [diary],
          diariesStream: Stream.value([diary]),
        );

        await showDiary(tester);

        expect(find.byType(DiaryPostPage), findsNothing);
        expect(find.text('保存した日記'), findsOneWidget);
      });

      testWidgets('前後の日にだけ日記がある日は、空の日記の投稿画面が開く', (tester) async {
        final otherDayDiaries = [
          diary.copyWith(date: DateTime(2022, 3, 1)),
          diary.copyWith(date: DateTime(2022, 3, 3)),
        ];
        await openSheet(
          tester,
          diariesWhenOpened: otherDayDiaries,
          diariesStream: Stream.value(otherDayDiaries),
        );

        await showDiary(tester);

        expect(find.byType(DiaryConfirmationSheet), findsNothing);
        expect(
          tester.widget<DiaryPostPage>(find.byType(DiaryPostPage)).diary,
          isNull,
        );
      });

      testWidgets('日記の一覧を読み込み中の時は、シートを開いた時にあった日記の確認シートが開く', (tester) async {
        await openSheet(
          tester,
          diariesWhenOpened: [diary],
          diariesStream: const Stream.empty(),
        );

        await showDiary(tester);

        expect(find.byType(DiaryPostPage), findsNothing);
        expect(find.byType(DiaryConfirmationSheet), findsOneWidget);
      });

      testWidgets('「予定を記入」は、その日の予定の投稿画面が開く', (tester) async {
        await openSheet(
          tester,
          diariesWhenOpened: [diary],
          diariesStream: Stream.value([diary]),
        );

        tester
            .widget<DiaryOrScheduleSheet>(find.byType(DiaryOrScheduleSheet))
            .showSchedule();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(
          tester.widget<SchedulePostPage>(find.byType(SchedulePostPage)).date,
          date,
        );
      });
    });
  });
}
