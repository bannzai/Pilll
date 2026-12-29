import 'package:flutter/rendering.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/features/record/components/button/cancel_button.dart';
import 'package:pilll/features/record/components/button/record_page_button.dart';
import 'package:pilll/features/record/components/button/taken_button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helper/fake.dart';
import '../../helper/mock.mocks.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(375.0, 667.0),
      );
    }
  });
  group('appearance taken button type', () {
    testWidgets('today pill not taken', (WidgetTester tester) async {
      final yesterday = today().subtract(const Duration(days: 1));
      final pillSheet = PillSheet.v1(
        id: firestoreIDGenerator(),
        typeInfo: PillSheetType.pillsheet_21.typeInfo,
        beginDate: yesterday,
        lastTakenDate: yesterday,
        createdAt: now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
          ],
          child: MaterialApp(
            home: RecordPageButton(
              pillSheetGroup: PillSheetGroup(
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetIDs: ["id"],
              ),
              currentPillSheet: pillSheet,
              userIsPremiumOtTrial: false,
              user: FakeUser(),
              setting: const Setting(
                pillNumberForFromMenstruation: 1,
                durationMenstruation: 4,
                reminderTimes: [],
                timezoneDatabaseName: null,
                partnerNotificationTime: null,
                partnerNotificationMessage: null,
                isOnReminder: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byWidgetPredicate((widget) => widget is TakenButton),
        findsOneWidget,
      );
    });
  });
  testWidgets('today pill is already taken', (WidgetTester tester) async {
    final pillSheet = PillSheet.v1(
      id: firestoreIDGenerator(),
      typeInfo: PillSheetType.pillsheet_21.typeInfo,
      beginDate: today(),
      lastTakenDate: today(),
      createdAt: now(),
    );

    expect(true, pillSheet.todayPillIsAlreadyTaken);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
        ],
        child: MaterialApp(
          home: RecordPageButton(
            pillSheetGroup: PillSheetGroup(
              pillSheets: [pillSheet],
              createdAt: now(),
              pillSheetIDs: ["id"],
            ),
            currentPillSheet: pillSheet,
            userIsPremiumOtTrial: false,
            user: FakeUser(),
            setting: const Setting(
              pillNumberForFromMenstruation: 1,
              durationMenstruation: 4,
              reminderTimes: [],
              timezoneDatabaseName: null,
              partnerNotificationTime: null,
              partnerNotificationMessage: null,
              isOnReminder: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.byWidgetPredicate((widget) => widget is CancelButton),
      findsOneWidget,
    );
  });
}
