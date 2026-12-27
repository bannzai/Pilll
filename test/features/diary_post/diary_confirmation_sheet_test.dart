import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/entity/diary.codegen.dart';
import 'package:pilll/features/diary_post/diary_confirmation_sheet.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/diary.dart';

import '../../helper/iphone_duo.dart';
import '../../helper/mock.mocks.dart';

void main() {
  group('#DiaryConfirmationSheet', () {
    testWidgets('iPhone Duo の外側の画面で、日記の中身は時刻・電波の列の手前で止まる', (tester) async {
      await initializeDateFormatting('ja_JP');
      bindIPhoneDuoOuterView(tester);
      final date = DateTime(2022, 3, 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            diaryProvider(date).overrideWith((ref) => Diary(
                date: date,
                createdAt: date,
                physicalConditions: [],
                hasSex: false,
                memo: 'memo')),
          ],
          child: MaterialApp(
              home: Scaffold(body: DiaryConfirmationSheet(date: date))),
        ),
      );

      expect(
        tester
            .getRect(find
                .descendant(
                    of: find.byType(DiaryConfirmationSheet),
                    matching: find.byType(Column))
                .first)
            .right,
        lessThanOrEqualTo(iPhoneDuoOuterSafeAreaRight),
      );
    });
  });
}
