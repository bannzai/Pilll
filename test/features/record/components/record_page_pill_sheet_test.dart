import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_line.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_weekday_line.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/user.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/features/record/components/pill_sheet/components/pill_number.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/mock.mocks.dart';
import '../../../helper/pill_sheet_page_fixture.dart';
import '../../../helper/supported_device.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
  });
  group("#PillNumber", () {
    group("pillSheetAppearanceMode is number", () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;
      testWidgets("it is isPremium or isTrial", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

        final originalTodayRepository = todayRepository;
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-01");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(mockToday);
        addTearDown(() {
          todayRepository = originalTodayRepository;
        });

        const pillNumberForFromMenstruation = 22;
        const durationMenstruation = 4;
        const setting = Setting(
          pillNumberForFromMenstruation: pillNumberForFromMenstruation,
          durationMenstruation: durationMenstruation,
          isOnReminder: true,
          timezoneDatabaseName: null,
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          typeInfo: PillSheetType.pillsheet_21.typeInfo,
          beginDate: mockToday,
          lastTakenDate: null,
          createdAt: now(),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["pill_sheet_id"],
          pillSheets: [pillSheet],
          createdAt: today(),
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        for (int i = 0; i < 28; i++) {
          final pillNumberInPillSheet = i + 1;
          final widget = PillNumber(
            pillSheetGroup: pillSheetGroup,
            pillSheet: pillSheet,
            pillNumberInPillSheet: pillNumberInPillSheet,
            pageIndex: 0,
            setting: setting,
            user: FakeUser(fakeIsPremium: true, fakeIsTrial: true),
          );
          await tester.pumpWidget(MaterialApp(home: widget));

          if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
            expect(
              find.byWidgetPredicate(
                (widget) => widget is MenstruationPillNumber,
              ),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          }
        }
      });
      testWidgets("it is not isPremium and isTrial", (
        WidgetTester tester,
      ) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

        final originalTodayRepository = todayRepository;
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-01");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(mockToday);
        addTearDown(() {
          todayRepository = originalTodayRepository;
        });

        const pillNumberForFromMenstruation = 22;
        const durationMenstruation = 4;
        const setting = Setting(
          pillNumberForFromMenstruation: pillNumberForFromMenstruation,
          durationMenstruation: durationMenstruation,
          isOnReminder: true,
          timezoneDatabaseName: null,
        );

        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          typeInfo: PillSheetType.pillsheet_21.typeInfo,
          beginDate: mockToday,
          lastTakenDate: null,
          createdAt: now(),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["pill_sheet_id"],
          pillSheets: [pillSheet],
          createdAt: today(),
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );

        for (int i = 0; i < 28; i++) {
          final pillNumberInPillSheet = i + 1;
          final widget = PillNumber(
            user: FakeUser(fakeIsPremium: false, fakeIsTrial: false),
            pillSheetGroup: pillSheetGroup,
            pillSheet: pillSheet,
            pillNumberInPillSheet: pillNumberInPillSheet,
            pageIndex: 0,
            setting: setting,
          );
          await tester.pumpWidget(MaterialApp(home: widget));

          if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          }
        }
      });
      testWidgets(
        "setting.pillNumberForFromMenstruation == 0 || setting.durationMenstruation == 0",
        (WidgetTester tester) async {
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

          final originalTodayRepository = todayRepository;
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime.parse("2020-09-01");
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          addTearDown(() {
            todayRepository = originalTodayRepository;
          });

          const pillNumberForFromMenstruation = 0;
          const durationMenstruation = 0;
          const setting = Setting(
            pillNumberForFromMenstruation: pillNumberForFromMenstruation,
            durationMenstruation: durationMenstruation,
            isOnReminder: true,
            timezoneDatabaseName: null,
          );
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            typeInfo: PillSheetType.pillsheet_21.typeInfo,
            beginDate: mockToday,
            lastTakenDate: null,
            createdAt: now(),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id"],
            pillSheets: [pillSheet],
            createdAt: today(),
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );

          for (int i = 0; i < 28; i++) {
            final pillNumberInPillSheet = i + 1;
            final widget = PillNumber(
              user: FakeUser(fakeIsPremium: true, fakeIsTrial: true),
              pillSheetGroup: pillSheetGroup,
              pillSheet: pillSheet,
              pillNumberInPillSheet: pillNumberInPillSheet,
              pageIndex: 0,
              setting: setting,
            );
            await tester.pumpWidget(MaterialApp(home: widget));

            if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            }
          }
        },
      );
    });
    group("pillSheetAppearanceMode is date", () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.date;
      testWidgets("it is isPremium or isTrial", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

        final originalTodayRepository = todayRepository;
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-01");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(mockToday);
        addTearDown(() {
          todayRepository = originalTodayRepository;
        });

        const pillNumberForFromMenstruation = 22;
        const durationMenstruation = 4;
        const setting = Setting(
          pillNumberForFromMenstruation: pillNumberForFromMenstruation,
          durationMenstruation: durationMenstruation,
          isOnReminder: true,
          timezoneDatabaseName: null,
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          typeInfo: PillSheetType.pillsheet_21.typeInfo,
          beginDate: mockToday,
          lastTakenDate: null,
          createdAt: now(),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["pill_sheet_id"],
          pillSheets: [pillSheet],
          createdAt: today(),
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );

        for (int i = 0; i < 28; i++) {
          final pillNumberInPillSheet = i + 1;
          final widget = PillNumber(
            user: FakeUser(fakeIsPremium: true, fakeIsTrial: true),
            pillSheetGroup: pillSheetGroup,
            pillSheet: pillSheet,
            pillNumberInPillSheet: pillNumberInPillSheet,
            pageIndex: 0,
            setting: setting,
          );
          await tester.pumpWidget(MaterialApp(home: widget));

          if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
            expect(
              find.byWidgetPredicate(
                (widget) => widget is MenstruationPillNumber,
              ),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          } else {
            expect(
              find.byWidgetPredicate((widget) => widget is PlainPillNumber),
              findsWidgets,
              reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
            );
          }
        }
      });
      testWidgets(
        "it is not isPremium and isTrial. it is means expired trial or premium user",
        (WidgetTester tester) async {
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

          final originalTodayRepository = todayRepository;
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime.parse("2020-09-01");
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          addTearDown(() {
            todayRepository = originalTodayRepository;
          });

          const pillNumberForFromMenstruation = 22;
          const durationMenstruation = 4;
          const setting = Setting(
            pillNumberForFromMenstruation: pillNumberForFromMenstruation,
            durationMenstruation: durationMenstruation,
            isOnReminder: true,
            timezoneDatabaseName: null,
          );
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            typeInfo: PillSheetType.pillsheet_21.typeInfo,
            beginDate: mockToday,
            lastTakenDate: null,
            createdAt: now(),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id"],
            pillSheets: [pillSheet],
            createdAt: today(),
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );

          for (int i = 0; i < 28; i++) {
            final pillNumberInPillSheet = i + 1;
            final widget = PillNumber(
              user: FakeUser(fakeIsPremium: false, fakeIsTrial: false),
              pillSheetGroup: pillSheetGroup,
              pillSheet: pillSheet,
              pillNumberInPillSheet: pillNumberInPillSheet,
              pageIndex: 0,
              setting: setting,
            );
            await tester.pumpWidget(MaterialApp(home: widget));

            if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            }
          }
        },
      );
      testWidgets(
        "isPremium == true && (setting.pillNumberForFromMenstruation == 0 || setting.durationMenstruation == 0)",
        (WidgetTester tester) async {
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

          final originalTodayRepository = todayRepository;
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime.parse("2020-09-01");
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          addTearDown(() {
            todayRepository = originalTodayRepository;
          });

          const pillNumberForFromMenstruation = 0;
          const durationMenstruation = 0;
          const setting = Setting(
            pillNumberForFromMenstruation: pillNumberForFromMenstruation,
            durationMenstruation: durationMenstruation,
            isOnReminder: true,
            timezoneDatabaseName: null,
          );
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            typeInfo: PillSheetType.pillsheet_21.typeInfo,
            beginDate: mockToday,
            lastTakenDate: null,
            createdAt: now(),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id"],
            pillSheets: [pillSheet],
            createdAt: today(),
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );

          for (int i = 0; i < 28; i++) {
            final pillNumberInPillSheet = i + 1;
            final widget = PillNumber(
              user: FakeUser(fakeIsPremium: true, fakeIsTrial: true),
              pillSheetGroup: pillSheetGroup,
              pillSheet: pillSheet,
              pillNumberInPillSheet: pillNumberInPillSheet,
              pageIndex: 0,
              setting: setting,
            );
            await tester.pumpWidget(MaterialApp(home: widget));

            if (pillNumberInPillSheet < pillNumberForFromMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else if (pillNumberInPillSheet < pillNumberForFromMenstruation + durationMenstruation) {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            } else {
              expect(
                find.byWidgetPredicate((widget) => widget is PlainPillNumber),
                findsWidgets,
                reason: "pillNumberInPillSheet: $pillNumberInPillSheet",
              );
            }
          }
        },
      );
    });
  });
  group("#RecordPagePillSheet.displayPillTakeDate", () {
    test("it is not have rest duration", () {
      final originalTodayRepository = todayRepository;
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-01"));
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-01"));
      addTearDown(() {
        todayRepository = originalTodayRepository;
      });

      final PillSheet pillSheet = PillSheet.v1(
        id: firestoreIDGenerator(),
        typeInfo: PillSheetType.pillsheet_21.typeInfo,
        beginDate: DateTime.parse("2020-09-01"),
        lastTakenDate: null,
        createdAt: now(),
      );

      expect(pillSheet.displayPillTakeDate(1), DateTime.parse("2020-09-01"));
      expect(pillSheet.displayPillTakeDate(2), DateTime.parse("2020-09-02"));
      expect(pillSheet.displayPillTakeDate(3), DateTime.parse("2020-09-03"));

      expect(pillSheet.displayPillTakeDate(10), DateTime.parse("2020-09-10"));
      expect(pillSheet.displayPillTakeDate(11), DateTime.parse("2020-09-11"));
      expect(pillSheet.displayPillTakeDate(12), DateTime.parse("2020-09-12"));

      expect(pillSheet.displayPillTakeDate(26), DateTime.parse("2020-09-26"));
      expect(pillSheet.displayPillTakeDate(27), DateTime.parse("2020-09-27"));
      expect(pillSheet.displayPillTakeDate(28), DateTime.parse("2020-09-28"));
    });
    group("it is have rest duration", () {
      group("it is not ended rest duration", () {
        test(
          "simualte begin rest duration. pillSheet.lastTakenDate is yesterday and restDuration.beginDate is mockToday.",
          () {
            final originalTodayRepository = todayRepository;
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-11"));
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-11"));
            addTearDown(() {
              todayRepository = originalTodayRepository;
            });

            final PillSheet pillSheet = PillSheet.v1(
              id: firestoreIDGenerator(),
              typeInfo: PillSheetType.pillsheet_21.typeInfo,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-10"),
              createdAt: now(),
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2020-09-11"),
                  createdDate: DateTime.parse("2020-09-11"),
                ),
              ],
            );

            expect(
              pillSheet.displayPillTakeDate(1),
              DateTime.parse("2020-09-01"),
            );
            expect(
              pillSheet.displayPillTakeDate(2),
              DateTime.parse("2020-09-02"),
            );
            expect(
              pillSheet.displayPillTakeDate(3),
              DateTime.parse("2020-09-03"),
            );

            expect(
              pillSheet.displayPillTakeDate(10),
              DateTime.parse("2020-09-10"),
            );
            expect(
              pillSheet.displayPillTakeDate(11),
              DateTime.parse("2020-09-11"),
            );
            expect(
              pillSheet.displayPillTakeDate(12),
              DateTime.parse("2020-09-12"),
            );

            expect(
              pillSheet.displayPillTakeDate(26),
              DateTime.parse("2020-09-26"),
            );
            expect(
              pillSheet.displayPillTakeDate(27),
              DateTime.parse("2020-09-27"),
            );
            expect(
              pillSheet.displayPillTakeDate(28),
              DateTime.parse("2020-09-28"),
            );
          },
        );
        test(
          "pillSheet.lastTakenDate is two days ago and restDuration.beginDate from yesterday",
          () {
            final originalTodayRepository = todayRepository;
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-12"));
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-12"));
            addTearDown(() {
              todayRepository = originalTodayRepository;
            });

            final PillSheet pillSheet = PillSheet.v1(
              id: firestoreIDGenerator(),
              typeInfo: PillSheetType.pillsheet_21.typeInfo,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-10"),
              createdAt: now(),
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2020-09-11"),
                  createdDate: DateTime.parse("2020-09-11"),
                ),
              ],
            );

            expect(
              pillSheet.displayPillTakeDate(1),
              DateTime.parse("2020-09-01"),
            );
            expect(
              pillSheet.displayPillTakeDate(2),
              DateTime.parse("2020-09-02"),
            );
            expect(
              pillSheet.displayPillTakeDate(3),
              DateTime.parse("2020-09-03"),
            );

            expect(
              pillSheet.displayPillTakeDate(10),
              DateTime.parse("2020-09-10"),
            );
            expect(
              pillSheet.displayPillTakeDate(11),
              DateTime.parse("2020-09-12"),
            );
            expect(
              pillSheet.displayPillTakeDate(12),
              DateTime.parse("2020-09-13"),
            );

            expect(
              pillSheet.displayPillTakeDate(26),
              DateTime.parse("2020-09-27"),
            );
            expect(
              pillSheet.displayPillTakeDate(27),
              DateTime.parse("2020-09-28"),
            );
            expect(
              pillSheet.displayPillTakeDate(28),
              DateTime.parse("2020-09-29"),
            );
          },
        );
      });
      group("it is ended rest duration", () {
        test(
          "pillSheet.lastTakenDate is yesterday and restDuration.endDate is today",
          () {
            final originalTodayRepository = todayRepository;
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-11"));
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-11"));
            addTearDown(() {
              todayRepository = originalTodayRepository;
            });

            final PillSheet pillSheet = PillSheet.v1(
              id: firestoreIDGenerator(),
              typeInfo: PillSheetType.pillsheet_21.typeInfo,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-10"),
              createdAt: now(),
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2020-09-11"),
                  createdDate: DateTime.parse("2020-09-11"),
                  endDate: DateTime.parse("2020-09-11"),
                ),
              ],
            );

            expect(
              pillSheet.displayPillTakeDate(1),
              DateTime.parse("2020-09-01"),
            );
            expect(
              pillSheet.displayPillTakeDate(2),
              DateTime.parse("2020-09-02"),
            );
            expect(
              pillSheet.displayPillTakeDate(3),
              DateTime.parse("2020-09-03"),
            );

            expect(
              pillSheet.displayPillTakeDate(10),
              DateTime.parse("2020-09-10"),
            );
            expect(
              pillSheet.displayPillTakeDate(11),
              DateTime.parse("2020-09-11"),
            );
            expect(
              pillSheet.displayPillTakeDate(12),
              DateTime.parse("2020-09-12"),
            );

            expect(
              pillSheet.displayPillTakeDate(26),
              DateTime.parse("2020-09-26"),
            );
            expect(
              pillSheet.displayPillTakeDate(27),
              DateTime.parse("2020-09-27"),
            );
            expect(
              pillSheet.displayPillTakeDate(28),
              DateTime.parse("2020-09-28"),
            );
          },
        );

        test(
          "pillSheet.lastTakenDate is two days ago and restDuration.endDate is today",
          () {
            final originalTodayRepository = todayRepository;
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-12"));
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-12"));
            addTearDown(() {
              todayRepository = originalTodayRepository;
            });

            final PillSheet pillSheet = PillSheet.v1(
              id: firestoreIDGenerator(),
              typeInfo: PillSheetType.pillsheet_21.typeInfo,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-10"),
              createdAt: now(),
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2020-09-11"),
                  createdDate: DateTime.parse("2020-09-11"),
                  endDate: DateTime.parse("2020-09-12"),
                ),
              ],
            );

            expect(
              pillSheet.displayPillTakeDate(1),
              DateTime.parse("2020-09-01"),
            );
            expect(
              pillSheet.displayPillTakeDate(2),
              DateTime.parse("2020-09-02"),
            );
            expect(
              pillSheet.displayPillTakeDate(3),
              DateTime.parse("2020-09-03"),
            );

            expect(
              pillSheet.displayPillTakeDate(10),
              DateTime.parse("2020-09-10"),
            );
            expect(
              pillSheet.displayPillTakeDate(11),
              DateTime.parse("2020-09-12"),
            );
            expect(
              pillSheet.displayPillTakeDate(12),
              DateTime.parse("2020-09-13"),
            );

            expect(
              pillSheet.displayPillTakeDate(13),
              DateTime.parse("2020-09-14"),
            );
            expect(
              pillSheet.displayPillTakeDate(14),
              DateTime.parse("2020-09-15"),
            );

            expect(
              pillSheet.displayPillTakeDate(26),
              DateTime.parse("2020-09-27"),
            );
            expect(
              pillSheet.displayPillTakeDate(27),
              DateTime.parse("2020-09-28"),
            );
            expect(
              pillSheet.displayPillTakeDate(28),
              DateTime.parse("2020-09-29"),
            );
          },
        );

        test("Real bug case ", () {
          final originalTodayRepository = todayRepository;
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2022-01-14"));
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2022-01-14"));
          addTearDown(() {
            todayRepository = originalTodayRepository;
          });

          final PillSheet pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            typeInfo: PillSheetType.pillsheet_28_4.typeInfo,
            beginDate: DateTime.parse("2021-12-17"),
            lastTakenDate: DateTime.parse("2022-01-19"),
            createdAt: now(),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2022-01-10"),
                createdDate: DateTime.parse("2022-01-10"),
                endDate: DateTime.parse("2022-01-10"),
              ),
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2022-01-10"),
                createdDate: DateTime.parse("2022-01-10"),
                endDate: DateTime.parse("2022-01-14"),
              ),
            ],
          );

          expect(
            pillSheet.displayPillTakeDate(1),
            DateTime.parse("2021-12-17"),
          );
          expect(
            pillSheet.displayPillTakeDate(24),
            DateTime.parse("2022-01-09"),
          );

          // Bug: Got 2022-01-18
          expect(
            pillSheet.displayPillTakeDate(25),
            DateTime.parse("2022-01-14"),
          );

          expect(
            pillSheet.displayPillTakeDate(26),
            DateTime.parse("2022-01-15"),
          );
          expect(
            pillSheet.displayPillTakeDate(28),
            DateTime.parse("2022-01-17"),
          );
        });
      });
    });
    test(
      "Bugfix 2023-02-11 dev:/users/Ka9rvL7WdFfmV7ZJe24XD9QfBAF2/pill_sheet_groups/pPJ3ncti5k3HfvbxU5Xe",
      () async {
        final originalTodayRepository = todayRepository;
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2023-01-14"));
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2023-01-14"));
        addTearDown(() {
          todayRepository = originalTodayRepository;
        });

        final PillSheet pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          typeInfo: PillSheetType.pillsheet_28_4.typeInfo,
          beginDate: DateTime.parse("2023-01-10"),
          lastTakenDate: null,
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2023-01-17"),
              createdDate: DateTime.parse("2023-01-17"),
              endDate: DateTime.parse("2023-01-24"),
            ),
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2023-02-02"),
              createdDate: DateTime.parse("2023-02-02"),
              endDate: DateTime.parse("2023-02-08"),
            ),
          ],
        );

        expect(pillSheet.displayPillTakeDate(1), DateTime.parse("2023-01-10"));

        expect(pillSheet.displayPillTakeDate(7), DateTime.parse("2023-01-16"));
        expect(pillSheet.displayPillTakeDate(8), DateTime.parse("2023-01-24"));

        expect(pillSheet.displayPillTakeDate(15), DateTime.parse("2023-01-31"));
        expect(pillSheet.displayPillTakeDate(16), DateTime.parse("2023-02-01"));
        expect(pillSheet.displayPillTakeDate(17), DateTime.parse("2023-02-08"));

        expect(pillSheet.displayPillTakeDate(19), DateTime.parse("2023-02-10"));
        expect(pillSheet.displayPillTakeDate(20), DateTime.parse("2023-02-11"));
      },
    );
  });
  group("#RecordPagePillSheet", () {
    setUp(setUpPillSheetPageTest);

    for (final (label, restDurationBeginDate) in [
      ("前日", DateTime(2022, 3, 7)),
      ("同じ日", DateTime(2022, 3, 8)),
    ]) {
      testWidgets("境界値テスト：ピルシートの開始日の$labelに始まったお休みがある時、曜日の行は開始日からのお休みの日数だけずれた木曜日から始まる", (tester) async {
        final pillSheet = PillSheet.v1(
          id: "pill_sheet_id",
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          // 火曜日
          beginDate: DateTime(2022, 3, 8),
          lastTakenDate: null,
          createdAt: DateTime(2022, 3, 8),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: restDurationBeginDate,
              endDate: DateTime(2022, 3, 10),
              createdDate: restDurationBeginDate,
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
              userProvider.overrideWith((ref) => Stream.value(premiumUser)),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RecordPagePillSheet(
                    pillSheetGroup: PillSheetGroup(
                      id: "group_id",
                      pillSheetIDs: ["pill_sheet_id"],
                      pillSheets: [pillSheet],
                      createdAt: DateTime(2022, 3, 8),
                    ),
                    pillSheet: pillSheet,
                    setting: settingWithoutReminder,
                    user: premiumUser,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.widget<PillSheetViewWeekdayLine>(find.byType(PillSheetViewWeekdayLine)).firstWeekday,
          Weekday.Thursday,
        );
      });
    }

    testWidgets("表示言語が hu で日付表示の場合、月日が 1 行に収まり、同じ段のピルの丸の高さが揃う", (tester) async {
      // 今日を含むピルシートでないと、記録画面のピルシートは描けない
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2021, 12, 20));
      todayRepository = mockTodayRepository;
      await initializeDateFormatting('hu');
      final originalLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalLocale);
      Intl.defaultLocale = 'hu';
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // 1 桁と 2 桁の日 (12/31 と 1/1 等) が同じ段に並ぶ期間
      final pillSheet = PillSheet.v1(
        id: "sheet_id",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime(2021, 12, 10),
        lastTakenDate: null,
        createdAt: DateTime(2021, 12, 10),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            userProvider.overrideWith((ref) => Stream.value(premiumUser)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: RecordPagePillSheet(
                  pillSheetGroup: PillSheetGroup(
                    id: "group_id",
                    pillSheetIDs: ["sheet_id"],
                    pillSheets: [pillSheet],
                    createdAt: DateTime(2021, 12, 10),
                    pillSheetAppearanceMode: PillSheetAppearanceMode.date,
                  ),
                  pillSheet: pillSheet,
                  setting: settingWithoutReminder,
                  user: premiumUser,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text("12. 29."), findsOneWidget);
      for (final pillNumberType in [PlainPillNumber, MenstruationPillNumber]) {
        final dateTexts = find.descendant(of: find.byType(pillNumberType), matching: find.byType(Text));
        expect(dateTexts, findsWidgets);
        for (final dateText in dateTexts.evaluate()) {
          // 文字の大きさは 12 で、2 行に折り返すと 24 以上になる
          expect(tester.getSize(find.byWidget(dateText.widget)).height, lessThan(24));
        }
      }
      final sheet = tester.getRect(find.byType(PillSheetViewLayout));
      for (final line in find.byType(PillMarkLine).evaluate()) {
        final pillMarkRects = tester.widgetList(find.descendant(of: find.byWidget(line.widget), matching: find.byType(PillMark))).map(
              (pillMark) => tester.getRect(find.byWidget(pillMark)),
            );
        expect(pillMarkRects.map((rect) => rect.bottom).toSet(), hasLength(1));
        expect(pillMarkRects.first.bottom, lessThanOrEqualTo(sheet.bottom));
      }
    });
  });
}
