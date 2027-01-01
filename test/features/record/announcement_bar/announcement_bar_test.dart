import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/feature_appeal/quick_record/quick_record_announcement_bar.dart';
import 'package:pilll/features/record/components/announcement_bar/components/admob.dart';
import 'package:pilll/features/record/components/announcement_bar/components/recommend_signup_general.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/pilll_ads.dart';
import 'package:pilll/features/premium_introduction/util/discount_deadline.dart';
import 'package:pilll/features/record/components/announcement_bar/components/discount_price_deadline.dart';
import 'package:pilll/features/record/components/announcement_bar/components/ended_pill_sheet.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/record/components/announcement_bar/components/lifetime_offer.dart';
import 'package:pilll/features/record/components/announcement_bar/components/lifetime_subscription_warning.dart';
import 'package:pilll/features/record/components/announcement_bar/components/pilll_ads.dart';
import 'package:pilll/features/record/components/announcement_bar/announcement_bar.dart';
import 'package:pilll/features/record/components/announcement_bar/components/premium_trial_limit.dart';
import 'package:pilll/features/record/components/announcement_bar/components/recommend_signup_premium.dart';
import 'package:pilll/features/record/components/announcement_bar/components/rest_duration.dart';
import 'package:pilll/features/record/components/announcement_bar/components/special_offering.dart';
import 'package:pilll/features/record/components/announcement_bar/components/special_offering2.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/pilll_ads.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history_value.codegen.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/provider/locale.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/provider/app_is_released.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/google_mobile_ads.dart';
import '../../../helper/mock.mocks.dart';
import '../../../helper/purchase.dart';

/// 全 FeatureAppeal をすべて閉じた状態の SharedPreferences 初期値。
/// 既存の AnnouncementBar 優先度 (PilllAds / SpecialOffering / AdMob / PremiumTrialLimit)
/// を期待するテストでは、FeatureAppeal が候補ゼロでなければそちらが優先されるため、本マップを spread で展開する。
Map<String, Object> allFeatureAppealDismissedPrefs() {
  return {
    BoolKey.criticalAlertFeatureAppealIsClosed: true,
    BoolKey.reminderNotificationCustomizeWordFeatureAppealIsClosed: true,
    BoolKey.appearanceModeDateFeatureAppealIsClosed: true,
    BoolKey.recordPillFeatureAppealIsClosed: true,
    BoolKey.menstruationFeatureAppealIsClosed: true,
    BoolKey.calendarDiaryFeatureAppealIsClosed: true,
    BoolKey.futureScheduleFeatureAppealIsClosed: true,
    BoolKey.healthCareIntegrationFeatureAppealIsClosed: true,
    BoolKey.quickRecordFeatureAppealIsClosed: true,
    BoolKey.creatingNewPillSheetFeatureAppealIsClosed: true,
    BoolKey.alarmKitFeatureAppealIsClosed: true,
    BoolKey.todayPillNumberFeatureAppealIsClosed: true,
    BoolKey.restDurationFeatureAppealIsClosed: true,
  };
}

void main() {
  const totalCountOfActionForTakenPillForLongTimeUser = 14;

  setUp(() {
    /// 下のコードはもう不要だが、iOSで固定しておく
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    // 一部のバー(LifetimeOfferなど)は表示時にanalytics.setUserProperties(try/catch無し)を呼ぶため、
    // Firebase未初期化のテストで例外にならないようFakeに差し替える
    analytics = FakeAnalytics();
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(375.0, 667.0),
      );
    }
  });

  group('notification bar appearance content type', () {
    group('for it is not premium user', () {
      testWidgets('#DiscountPriceDeadline', (WidgetTester tester) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);

        when(mockTodayRepository.now()).thenReturn(mockToday);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday,
          beginDate: mockToday.subtract(
            // NOTE: Into rest duration and notification duration
            const Duration(days: 25),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith((ref) {
                return Stream.value(
                  User(
                    isPremium: false,
                    trialDeadlineDate: mockToday.subtract(
                      const Duration(days: 1),
                    ),
                    beginTrialDate: mockToday.subtract(const Duration(days: 2)),
                    discountEntitlementDeadlineDate: mockToday.add(
                      const Duration(days: 2),
                    ),
                  ),
                );
              }),
              isLinkedProvider.overrideWithValue(false),
              isJaLocaleProvider.overrideWithValue(true),
              hiddenCountdownDiscountDeadlineProvider(
                discountEntitlementDeadlineDate: mockToday.subtract(
                  const Duration(days: 1),
                ),
              ).overrideWith((provider) => false),
              durationToDiscountPriceDeadlineProvider(
                discountEntitlementDeadlineDate: mockToday.subtract(
                  const Duration(days: 1),
                ),
              ).overrideWithValue(const Duration(seconds: 1000)),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
              annualPackageProvider.overrideWith(
                (ref, user) => FakeRevenueCatPackage(),
              ),
              monthlyPackageProvider.overrideWith(
                (ref, user) => FakeRevenueCatPackage(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pump();

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate((widget) => widget is DiscountPriceDeadline),
          findsOneWidget,
        );
      });

      testWidgets('#PremiumTrialLimitAnnouncementBar', (
        WidgetTester tester,
      ) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);
        final n = today();

        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(n);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday,
          beginDate: mockToday.subtract(
            // NOTE: Not into rest duration and notification duration
            const Duration(days: 10),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
          ...allFeatureAppealDismissedPrefs(),
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith(
                (ref) => Stream.value(
                  User(
                    isPremium: false,
                    trialDeadlineDate: mockToday.add(const Duration(days: 1)),
                    beginTrialDate: null,
                    discountEntitlementDeadlineDate: null,
                  ),
                ),
              ),
              isLinkedProvider.overrideWithValue(true),
              isJaLocaleProvider.overrideWithValue(true),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pump();

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate(
            (widget) => widget is PremiumTrialLimitAnnouncementBar,
          ),
          findsOneWidget,
        );
      });
      testWidgets('#EndedPillSheet', (WidgetTester tester) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);
        final n = today();

        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(n);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday.subtract(const Duration(days: 1)),
          beginDate: mockToday.subtract(
            // NOTE: To deactive pill sheet
            const Duration(days: 30),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith(
                (ref) => Stream.value(
                  const User(
                    isPremium: false,
                    trialDeadlineDate: null,
                    beginTrialDate: null,
                    discountEntitlementDeadlineDate: null,
                  ),
                ),
              ),
              isLinkedProvider.overrideWithValue(true),
              isJaLocaleProvider.overrideWithValue(true),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate((widget) => widget is EndedPillSheet),
          findsOneWidget,
        );
      });

      group("#AdMob", () {
        testWidgets('!isPremium and !isTrial', (WidgetTester tester) async {
          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: today().subtract(const Duration(days: 1)),
            beginDate: today().subtract(const Duration(days: 25)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            ...allFeatureAppealDismissedPrefs(),
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: false,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(true),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith((ref) => Stream.value(null)),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget,
          );
        });
        testWidgets('use is premium', (WidgetTester tester) async {
          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: today().subtract(const Duration(days: 1)),
            beginDate: today().subtract(const Duration(days: 25)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith((ref) => Stream.value(null)),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate((widget) => widget is AdMob),
            findsNothing,
          );
        });
        testWidgets('user is trial', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2021, 04, 29);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday.subtract(const Duration(days: 1)),
            beginDate: mockToday.subtract(const Duration(days: 25)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    User(
                      isPremium: false,
                      trialDeadlineDate: mockToday.add(const Duration(days: 1)),
                      beginTrialDate: mockToday.subtract(
                        const Duration(days: 2),
                      ),
                      discountEntitlementDeadlineDate: mockToday.add(
                        const Duration(days: 2),
                      ),
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith((ref) => Stream.value(null)),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate((widget) => widget is AdMob),
            findsNothing,
          );
        });
      });
      group("#PilllAdsAnnouncementBar", () {
        testWidgets(
          'today is before 2022-08-10, pilll-ads is start 2022-08-10',
          (WidgetTester tester) async {
            final mockTodayRepository = MockTodayService();
            final mockToday = DateTime(
              2022,
              08,
              10,
            ).subtract(const Duration(seconds: 1));

            when(mockTodayRepository.now()).thenReturn(mockToday);
            todayRepository = mockTodayRepository;

            var pillSheet = PillSheet.create(
              PillSheetType.pillsheet_21,
              lastTakenDate: mockToday.subtract(const Duration(days: 1)),
              beginDate: mockToday.subtract(const Duration(days: 25)),
              pillTakenCount: 1,
            );
            final pillSheetGroup = PillSheetGroup(
              pillSheetIDs: ["1"],
              pillSheets: [pillSheet],
              createdAt: now(),
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            );

            SharedPreferences.setMockInitialValues({
              IntKey.totalCountOfActionForTakenPill:
                  totalCountOfActionForTakenPillForLongTimeUser,
            });
            final sharedPreferences = await SharedPreferences.getInstance();
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appIsReleasedProvider.overrideWith((ref) => true),
                  latestPillSheetGroupProvider.overrideWith(
                    (ref) => Stream.value(pillSheetGroup),
                  ),
                  userProvider.overrideWith(
                    (ref) => Stream.value(
                      const User(
                        isPremium: false,
                        trialDeadlineDate: null,
                        beginTrialDate: null,
                        discountEntitlementDeadlineDate: null,
                      ),
                    ),
                  ),
                  isLinkedProvider.overrideWithValue(false),
                  isJaLocaleProvider.overrideWithValue(true),
                  pilllAdsProvider.overrideWith(
                    (ref) => Stream.value(
                      PilllAds(
                        pilllAdID: null,
                        description: 'これは広告用のテキスト',
                        destinationURL: 'https://github.com/bannzai',
                        endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                        startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                        hexColor: '#111111',
                        imageURL: null,
                      ),
                    ),
                  ),
                  sharedPreferencesProvider.overrideWith(
                    (ref) => sharedPreferences,
                  ),
                  remoteConfigParameterProvider.overrideWithValue(
                    RemoteConfigParameter(),
                  ),
                ],
                child: const MaterialApp(
                  home: Material(child: AnnouncementBar()),
                ),
              ),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));

            debugDefaultTargetPlatformOverride = null;

            expect(
              find.byWidgetPredicate(
                (widget) => widget is PilllAdsAnnouncementBar,
              ),
              findsNothing,
            );
          },
        );
        testWidgets('today is 2022-08-10, pilll-ads is start 2022-08-10', (
          WidgetTester tester,
        ) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 10);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday.subtract(const Duration(days: 1)),
            beginDate: mockToday.subtract(const Duration(days: 25)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            ...allFeatureAppealDismissedPrefs(),
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: false,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(true),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsOneWidget,
          );
        });
        testWidgets('today is 2022-08-11, pilll-ads is start 2022-08-10', (
          WidgetTester tester,
        ) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 11);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday.subtract(const Duration(days: 1)),
            beginDate: mockToday.subtract(const Duration(days: 25)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            ...allFeatureAppealDismissedPrefs(),
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: false,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(true),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsOneWidget,
          );
        });
        testWidgets(
          'now is 2022-08-23T23:59:59, pilll-ads is end 2022-08-23T23:59:59',
          (WidgetTester tester) async {
            final mockTodayRepository = MockTodayService();
            final mockToday = DateTime(2022, 08, 23, 23, 59, 59);

            when(mockTodayRepository.now()).thenReturn(mockToday);
            todayRepository = mockTodayRepository;

            var pillSheet = PillSheet.create(
              PillSheetType.pillsheet_21,
              lastTakenDate: mockToday.subtract(const Duration(days: 1)),
              beginDate: mockToday.subtract(const Duration(days: 25)),
              pillTakenCount: 1,
            );
            final pillSheetGroup = PillSheetGroup(
              pillSheetIDs: ["1"],
              pillSheets: [pillSheet],
              createdAt: now(),
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            );

            SharedPreferences.setMockInitialValues({
              IntKey.totalCountOfActionForTakenPill:
                  totalCountOfActionForTakenPillForLongTimeUser,
              ...allFeatureAppealDismissedPrefs(),
            });
            final sharedPreferences = await SharedPreferences.getInstance();
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appIsReleasedProvider.overrideWith((ref) => true),
                  latestPillSheetGroupProvider.overrideWith(
                    (ref) => Stream.value(pillSheetGroup),
                  ),
                  userProvider.overrideWith(
                    (ref) => Stream.value(
                      const User(
                        isPremium: false,
                        trialDeadlineDate: null,
                        beginTrialDate: null,
                        discountEntitlementDeadlineDate: null,
                      ),
                    ),
                  ),
                  isLinkedProvider.overrideWithValue(true),
                  isJaLocaleProvider.overrideWithValue(true),
                  pilllAdsProvider.overrideWith(
                    (ref) => Stream.value(
                      PilllAds(
                        pilllAdID: null,
                        description: 'これは広告用のテキスト',
                        destinationURL: 'https://github.com/bannzai',
                        endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                        startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                        hexColor: '#111111',
                        imageURL: null,
                      ),
                    ),
                  ),
                  sharedPreferencesProvider.overrideWith(
                    (ref) => sharedPreferences,
                  ),
                  remoteConfigParameterProvider.overrideWithValue(
                    RemoteConfigParameter(),
                  ),
                ],
                child: const MaterialApp(
                  home: Material(child: AnnouncementBar()),
                ),
              ),
            );
            await tester.pump();

            debugDefaultTargetPlatformOverride = null;

            expect(
              find.byWidgetPredicate(
                (widget) => widget is PilllAdsAnnouncementBar,
              ),
              findsOneWidget,
            );
          },
        );
        testWidgets(
          'now is 2022-08-24T00:00:00, pilll-ads is end 2022-08-23T23:59:59',
          (WidgetTester tester) async {
            final mockTodayRepository = MockTodayService();
            final mockToday = DateTime(2022, 08, 24);

            when(mockTodayRepository.now()).thenReturn(mockToday);
            todayRepository = mockTodayRepository;

            var pillSheet = PillSheet.create(
              PillSheetType.pillsheet_21,
              lastTakenDate: mockToday.subtract(const Duration(days: 1)),
              beginDate: mockToday.subtract(const Duration(days: 25)),
              pillTakenCount: 1,
            );
            final pillSheetGroup = PillSheetGroup(
              pillSheetIDs: ["1"],
              pillSheets: [pillSheet],
              createdAt: now(),
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            );

            SharedPreferences.setMockInitialValues({
              IntKey.totalCountOfActionForTakenPill:
                  totalCountOfActionForTakenPillForLongTimeUser,
            });
            final sharedPreferences = await SharedPreferences.getInstance();
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appIsReleasedProvider.overrideWith((ref) => true),
                  latestPillSheetGroupProvider.overrideWith(
                    (ref) => Stream.value(pillSheetGroup),
                  ),
                  userProvider.overrideWith(
                    (ref) => Stream.value(
                      const User(
                        isPremium: false,
                        trialDeadlineDate: null,
                        beginTrialDate: null,
                        discountEntitlementDeadlineDate: null,
                      ),
                    ),
                  ),
                  isLinkedProvider.overrideWithValue(false),
                  isJaLocaleProvider.overrideWithValue(true),
                  pilllAdsProvider.overrideWith(
                    (ref) => Stream.value(
                      PilllAds(
                        pilllAdID: null,
                        description: 'これは広告用のテキスト',
                        destinationURL: 'https://github.com/bannzai',
                        endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                        startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                        hexColor: '#111111',
                        imageURL: null,
                      ),
                    ),
                  ),
                  sharedPreferencesProvider.overrideWith(
                    (ref) => sharedPreferences,
                  ),
                  remoteConfigParameterProvider.overrideWithValue(
                    RemoteConfigParameter(),
                  ),
                ],
                child: const MaterialApp(
                  home: Material(child: AnnouncementBar()),
                ),
              ),
            );
            await tester.pump();

            debugDefaultTargetPlatformOverride = null;

            expect(
              find.byWidgetPredicate(
                (widget) => widget is PilllAdsAnnouncementBar,
              ),
              findsNothing,
            );
          },
        );
      });
    });

    group('for it is premium user', () {
      group('#LifetimeSubscriptionWarningAnnouncementBar', () {
        testWidgets('lifetime購入者で閉じていない場合は表示される', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2021, 04, 29);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(const Duration(days: 10)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ['1'],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            BoolKey.lifetimeSubscriptionWarningIsClosed: false,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(true),
                isJaLocaleProvider.overrideWithValue(true),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
                isLifetimePurchasedProvider.overrideWith(
                  (ref) => Future.value(true),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is LifetimeSubscriptionWarningAnnouncementBar,
            ),
            findsOneWidget,
          );
        });

        testWidgets('lifetime購入者で閉じた場合は表示されない', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2021, 04, 29);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(const Duration(days: 10)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ['1'],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            BoolKey.lifetimeSubscriptionWarningIsClosed: true,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(true),
                isJaLocaleProvider.overrideWithValue(true),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
                isLifetimePurchasedProvider.overrideWith(
                  (ref) => Future.value(true),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is LifetimeSubscriptionWarningAnnouncementBar,
            ),
            findsNothing,
          );
        });

        testWidgets('lifetime購入者でない場合は表示されない', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2021, 04, 29);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(const Duration(days: 10)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ['1'],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            BoolKey.lifetimeSubscriptionWarningIsClosed: false,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
                isLifetimePurchasedProvider.overrideWith(
                  (ref) => Future.value(false),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is LifetimeSubscriptionWarningAnnouncementBar,
            ),
            findsNothing,
          );
          // lifetime購入者でない場合、isLinkedProvider=falseなのでRecommendSignupForPremiumAnnouncementBarが表示される
          expect(
            find.byWidgetPredicate(
              (widget) => widget is RecommendSignupForPremiumAnnouncementBar,
            ),
            findsOneWidget,
          );
        });

        testWidgets('isLifetimePurchasedがloadingの場合は表示されない', (
          WidgetTester tester,
        ) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2021, 04, 29);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(const Duration(days: 10)),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ['1'],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
            BoolKey.lifetimeSubscriptionWarningIsClosed: false,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
                // 永遠にresolveしないFuture（loading状態）
                isLifetimePurchasedProvider.overrideWith(
                  (ref) => Completer<bool>().future,
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is LifetimeSubscriptionWarningAnnouncementBar,
            ),
            findsNothing,
          );
          // loading時はisLinkedProvider=falseなのでRecommendSignupForPremiumAnnouncementBarが表示される
          expect(
            find.byWidgetPredicate(
              (widget) => widget is RecommendSignupForPremiumAnnouncementBar,
            ),
            findsOneWidget,
          );
        });
      });

      group("#PilllAdsAnnouncementBar", () {
        testWidgets('today is before 2022-08-10', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(
            2022,
            08,
            10,
          ).subtract(const Duration(seconds: 1));

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
        testWidgets('today is 2022-08-10', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 10);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
        testWidgets('today is 2022-08-11', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 11);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
        testWidgets('now is 2022-08-23T23:59:59', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 23, 23, 59, 59);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
        testWidgets('now is 2022-08-23T23:59:59 and already closed', (
          WidgetTester tester,
        ) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 23, 23, 59, 59);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
        testWidgets('now is 2022-08-24T00:00:00', (WidgetTester tester) async {
          final mockTodayRepository = MockTodayService();
          final mockToday = DateTime(2022, 08, 24);

          when(mockTodayRepository.now()).thenReturn(mockToday);
          when(mockTodayRepository.now()).thenReturn(mockToday);
          todayRepository = mockTodayRepository;

          var pillSheet = PillSheet.create(
            PillSheetType.pillsheet_21,
            lastTakenDate: mockToday,
            beginDate: mockToday.subtract(
              // NOTE: Not into rest duration and notification duration
              const Duration(days: 10),
            ),
            pillTakenCount: 1,
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          SharedPreferences.setMockInitialValues({
            IntKey.totalCountOfActionForTakenPill:
                totalCountOfActionForTakenPillForLongTimeUser,
          });
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appIsReleasedProvider.overrideWith((ref) => true),
                latestPillSheetGroupProvider.overrideWith(
                  (ref) => Stream.value(pillSheetGroup),
                ),
                userProvider.overrideWith(
                  (ref) => Stream.value(
                    const User(
                      isPremium: true,
                      trialDeadlineDate: null,
                      beginTrialDate: null,
                      discountEntitlementDeadlineDate: null,
                    ),
                  ),
                ),
                isLinkedProvider.overrideWithValue(false),
                isJaLocaleProvider.overrideWithValue(true),
                pilllAdsProvider.overrideWith(
                  (ref) => Stream.value(
                    PilllAds(
                      pilllAdID: null,
                      description: 'これは広告用のテキスト',
                      destinationURL: 'https://github.com/bannzai',
                      endDateTime: DateTime(2022, 8, 23, 23, 59, 59),
                      startDateTime: DateTime(2022, 8, 10, 0, 0, 0),
                      hexColor: '#111111',
                      imageURL: null,
                    ),
                  ),
                ),
                sharedPreferencesProvider.overrideWith(
                  (ref) => sharedPreferences,
                ),
                remoteConfigParameterProvider.overrideWithValue(
                  RemoteConfigParameter(),
                ),
              ],
              child: const MaterialApp(
                home: Material(child: AnnouncementBar()),
              ),
            ),
          );
          await tester.pump();

          debugDefaultTargetPlatformOverride = null;

          expect(
            find.byWidgetPredicate(
              (widget) => widget is PilllAdsAnnouncementBar,
            ),
            findsNothing,
          );
        });
      });
      testWidgets('#RecommendSignupForPremiumAnnouncementBar', (
        WidgetTester tester,
      ) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);

        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(mockToday);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday,
          beginDate: mockToday.subtract(
            // NOTE: Not into rest duration and notification duration
            const Duration(days: 10),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith(
                (ref) => Stream.value(
                  const User(
                    isPremium: true,
                    trialDeadlineDate: null,
                    beginTrialDate: null,
                    discountEntitlementDeadlineDate: null,
                  ),
                ),
              ),
              isLinkedProvider.overrideWithValue(false),
              isJaLocaleProvider.overrideWithValue(true),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pump();

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate(
            (widget) => widget is RecommendSignupForPremiumAnnouncementBar,
          ),
          findsOneWidget,
        );
      });

      testWidgets('#RestDurationAnnouncementBar', (WidgetTester tester) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);

        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(mockToday);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday,
          beginDate: mockToday.subtract(
            // NOTE: Into rest duration and notification duration
            const Duration(days: 25),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith(
                (ref) => Stream.value(
                  const User(
                    isPremium: true,
                    trialDeadlineDate: null,
                    beginTrialDate: null,
                    discountEntitlementDeadlineDate: null,
                  ),
                ),
              ),
              isLinkedProvider.overrideWithValue(true),
              isJaLocaleProvider.overrideWithValue(true),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pump();

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate(
            (widget) => widget is RestDurationAnnouncementBar,
          ),
          findsOneWidget,
        );
      });
      testWidgets('#EndedPillSheet', (WidgetTester tester) async {
        final mockTodayRepository = MockTodayService();
        final mockToday = DateTime(2021, 04, 29);
        final n = today();

        when(mockTodayRepository.now()).thenReturn(mockToday);
        when(mockTodayRepository.now()).thenReturn(n);
        todayRepository = mockTodayRepository;

        var pillSheet = PillSheet.create(
          PillSheetType.pillsheet_21,
          lastTakenDate: mockToday.subtract(const Duration(days: 1)),
          beginDate: mockToday.subtract(
            // NOTE: To deactive pill sheet
            const Duration(days: 30),
          ),
          pillTakenCount: 1,
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        SharedPreferences.setMockInitialValues({
          IntKey.totalCountOfActionForTakenPill:
              totalCountOfActionForTakenPillForLongTimeUser,
        });
        final sharedPreferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appIsReleasedProvider.overrideWith((ref) => true),
              latestPillSheetGroupProvider.overrideWith(
                (ref) => Stream.value(pillSheetGroup),
              ),
              userProvider.overrideWith(
                (ref) => Stream.value(
                  const User(
                    isPremium: true,
                    trialDeadlineDate: null,
                    beginTrialDate: null,
                    discountEntitlementDeadlineDate: null,
                  ),
                ),
              ),
              isLinkedProvider.overrideWithValue(true),
              isJaLocaleProvider.overrideWithValue(true),
              sharedPreferencesProvider.overrideWith(
                (ref) => sharedPreferences,
              ),
              remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(),
              ),
            ],
            child: const MaterialApp(home: Material(child: AnnouncementBar())),
          ),
        );
        await tester.pump();

        debugDefaultTargetPlatformOverride = null;

        expect(
          find.byWidgetPredicate((widget) => widget is EndedPillSheet),
          findsOneWidget,
        );
      });
    });
  });

  group('#FeatureAppealIntegration', () {
    testWidgets(
        '未認証 + トライアル残り15日 + FeatureAppeal 候補あり → FeatureAppeal が RecommendSignupGeneral より優先される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 15)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is QuickRecordAnnouncementBar),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsNothing,
      );
    });

    testWidgets(
        '未認証 + トライアル中 + FeatureAppeal 全dismiss → RecommendSignupGeneralAnnouncementBar が表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues(allFeatureAppealDismissedPrefs());
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 15)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '未認証 + トライアル残り10日以内 + FeatureAppeal 全dismiss → PremiumTrialLimit が RecommendSignupGeneral より優先される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues(allFeatureAppealDismissedPrefs());
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 5)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is PremiumTrialLimitAnnouncementBar),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsNothing,
      );
    });

    testWidgets('当日閉じ済み + 未認証 + トライアル残り15日 → RecommendSignupGeneral が表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
        StringKey.featureAppealLastDismissedDate: mockToday.toIso8601String(),
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 15)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '認証済み + トライアル残り15日 + FeatureAppeal 候補あり → FeatureAppealBarsContainer が表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 15)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      // ローテーションロジック自体は feature_appeal_bars_container_test.dart で網羅的にテスト済み
      expect(
        find.byWidgetPredicate(
            (widget) => widget is QuickRecordAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '認証済み + トライアル中 + FeatureAppeal 全 dismiss → PremiumTrialLimitAnnouncementBar にフォールバックする',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues(allFeatureAppealDismissedPrefs());
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 5)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is PremiumTrialLimitAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '認証済み + Premium + FeatureAppeal 候補あり → FeatureAppealBarsContainer が RestDuration より上位に表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                const User(
                  isPremium: true,
                  trialDeadlineDate: null,
                  beginTrialDate: null,
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      // mockToday=epoch → daysBetween=0 → index 0 = QuickRecordAnnouncementBar
      // ローテーションロジック自体は feature_appeal_bars_container_test.dart で網羅的にテスト済み
      expect(
        find.byWidgetPredicate(
            (widget) => widget is QuickRecordAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '認証済み + トライアル残り15日 + FeatureAppeal 全dismiss → PremiumTrialLimit (低優先度パス) が表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues(allFeatureAppealDismissedPrefs());
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 15)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is PremiumTrialLimitAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets(
        '当日閉じ済み + 未認証 + トライアル残り10日以内 → PremiumTrialLimit が RecommendSignupGeneral より優先される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
        StringKey.featureAppealLastDismissedDate: mockToday.toIso8601String(),
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate: mockToday.add(const Duration(days: 8)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 1)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is PremiumTrialLimitAnnouncementBar),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsNothing,
      );
    });

    testWidgets('非トライアル + 全dismiss + 認証済み → AdMob にフォールバックする', (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues(allFeatureAppealDismissedPrefs());
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate:
                      mockToday.subtract(const Duration(days: 1)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 30)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate((widget) => widget is AdMob),
        findsOneWidget,
      );
    });

    testWidgets(
        '割引期限保有 + 非トライアル + 未認証 → DiscountPriceDeadline が認証推奨より上位を維持する (リグレッション防止)',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate:
                      mockToday.subtract(const Duration(days: 1)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 30)),
                  discountEntitlementDeadlineDate:
                      mockToday.add(const Duration(days: 2)),
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            hiddenCountdownDiscountDeadlineProvider(
              discountEntitlementDeadlineDate:
                  mockToday.add(const Duration(days: 2)),
            ).overrideWith((provider) => false),
            durationToDiscountPriceDeadlineProvider(
              discountEntitlementDeadlineDate:
                  mockToday.add(const Duration(days: 2)),
            ).overrideWithValue(const Duration(seconds: 1000)),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
            annualPackageProvider
                .overrideWith((ref, user) => FakeRevenueCatPackage()),
            monthlyPackageProvider
                .overrideWith((ref, user) => FakeRevenueCatPackage()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate((widget) => widget is DiscountPriceDeadline),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsNothing,
      );
    });

    testWidgets(
        '非トライアル + 未認証 + FeatureAppeal 候補あり → FeatureAppeal も RecommendSignupGeneral も表示されない (トライアル中限定への変更のリグレッション防止)',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      final pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        beginDate: mockToday.subtract(const Duration(days: 5)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: mockToday,
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(pillSheetGroup)),
            userProvider.overrideWith(
              (ref) => Stream.value(
                User(
                  isPremium: false,
                  trialDeadlineDate:
                      mockToday.subtract(const Duration(days: 1)),
                  beginTrialDate: mockToday.subtract(const Duration(days: 30)),
                  discountEntitlementDeadlineDate: null,
                ),
              ),
            ),
            isLinkedProvider.overrideWithValue(false),
            isJaLocaleProvider.overrideWithValue(true),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;

      expect(
        find.byWidgetPredicate(
            (widget) => widget is QuickRecordAnnouncementBar),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
            (widget) => widget is RecommendSignupGeneralAnnouncementBar),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate((widget) => widget is AdMob),
        findsOneWidget,
      );
    });
  });

  group('#LifetimeOfferAnnouncementBar', () {
    // 買い切りオファーの表示条件（RC有効・買い切り未購入・割引package取得済み・利用日数340日）を満たした状態でAnnouncementBarを表示する
    Future<SharedPreferences> pumpAnnouncementBar(
      WidgetTester tester, {
      required User user,
      Map<String, Object> initialSharedPreferencesValues = const {},
      DateTime? lifetimeOfferEntitlementExpirationDate,
      FakeTick? fakeTick,
      int? usageDays,
      DateTime? pillSheetBeginDate,
      PilllAds? pilllAds,
    }) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2026, 7, 3);

      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      var pillSheet = PillSheet.create(
        PillSheetType.pillsheet_21,
        lastTakenDate: mockToday,
        // 10日前に始めた21錠のシートは今日を含み、ピルシート終了の表示 (EndedPillSheet) にならないため
        beginDate:
            pillSheetBeginDate ?? mockToday.subtract(const Duration(days: 10)),
        pillTakenCount: 1,
      );
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ['1'],
        pillSheets: [pillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      SharedPreferences.setMockInitialValues({
        IntKey.totalCountOfActionForTakenPill:
            totalCountOfActionForTakenPillForLongTimeUser,
        ...allFeatureAppealDismissedPrefs(),
        ...initialSharedPreferencesValues,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => true),
            latestPillSheetGroupProvider.overrideWith(
              (ref) => Stream.value(pillSheetGroup),
            ),
            userProvider.overrideWith((ref) => Stream.value(user)),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(true),
            pilllAdsProvider.overrideWith((ref) => Stream.value(pilllAds)),
            sharedPreferencesProvider.overrideWith(
              (ref) => sharedPreferences,
            ),
            // 本物のTickはTimer.periodicを作りpending timerでテストが失敗するためFakeに差し替える
            tickProvider.overrideWith(
                () => fakeTick ?? FakeTick(fakeDateTime: mockToday)),
            remoteConfigParameterProvider.overrideWithValue(
              RemoteConfigParameter(lifetimeOfferEnabled: true),
            ),
            isLifetimePurchasedProvider.overrideWith(
              (ref) => Future.value(false),
            ),
            lifetimeDiscountPackageProvider.overrideWith(
              (ref) => FakeRevenueCatPackage(),
            ),
            lifetimeOfferEntitlementExpirationDateProvider.overrideWith(
              (ref) => Future.value(lifetimeOfferEntitlementExpirationDate),
            ),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  // 340日は既定のRemote Config（335 < n < 355）で通常のオファーの表示期間内になる利用日数
                  fakeCreationTime:
                      mockToday.subtract(Duration(days: usageDays ?? 340)),
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;
      return sharedPreferences;
    }

    testWidgets('非プレミアム・非トライアルユーザーで表示条件を満たす場合は表示される',
        (WidgetTester tester) async {
      await pumpAnnouncementBar(
        tester,
        user: User(
          isPremium: false,
          trialDeadlineDate:
              DateTime(2026, 7, 3).subtract(const Duration(days: 290)),
          beginTrialDate:
              DateTime(2026, 7, 3).subtract(const Duration(days: 335)),
          discountEntitlementDeadlineDate:
              DateTime(2026, 7, 3).subtract(const Duration(days: 280)),
        ),
      );

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsOneWidget,
      );
    });

    group('トライアル終了後の割引の期限内の利用者', () {
      // トライアルは 2026-07-01 に終わり、割引の期限は 2026-07-05 (今日 2026-07-03 より後) のため、DiscountPriceDeadline の表示条件を満たす。
      // 利用日数100日は既定のRemote Config（335 < n < 355）で通常のオファーの表示期間外
      final userInDiscountDeadline = User(
        isPremium: false,
        trialDeadlineDate: DateTime(2026, 7, 1),
        beginTrialDate: DateTime(2026, 6, 1),
        discountEntitlementDeadlineDate: DateTime(2026, 7, 5),
      );

      testWidgets('運営が付与した買い切りオファーの期限内は、割引の期限表示より先に買い切りオファーのバーを表示する',
          (WidgetTester tester) async {
        await pumpAnnouncementBar(
          tester,
          user: userInDiscountDeadline,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
          usageDays: 100,
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferAnnouncementBar),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) => widget is DiscountPriceDeadline),
          findsNothing,
        );
      });

      testWidgets('運営の付与が無い時は、これまでどおり割引の期限表示を出す', (WidgetTester tester) async {
        await pumpAnnouncementBar(
          tester,
          user: userInDiscountDeadline,
          usageDays: 100,
        );

        expect(
          find.byWidgetPredicate((widget) => widget is DiscountPriceDeadline),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferAnnouncementBar),
          findsNothing,
        );
      });

      testWidgets('付与の期限を過ぎると、割引の期限表示に戻る', (WidgetTester tester) async {
        final fakeTick = FakeTick(fakeDateTime: DateTime(2026, 7, 3));
        await pumpAnnouncementBar(
          tester,
          user: userInDiscountDeadline,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
          fakeTick: fakeTick,
          usageDays: 100,
        );

        fakeTick.setFakeDateTime(dateTime: DateTime(2026, 7, 3, 13));
        await tester.pump();
        await tester.pump();

        expect(
          find.byWidgetPredicate((widget) => widget is DiscountPriceDeadline),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferAnnouncementBar),
          findsNothing,
        );
      });
    });

    group('運営が付与した買い切りオファーの期限内で、ほかのバーの表示条件も満たす利用者', () {
      // トライアルも割引の期限も終わった利用者。利用日数100日は既定のRemote Config（335 < n < 355）で通常のオファーの表示期間外
      final userAfterDiscountDeadline = User(
        isPremium: false,
        trialDeadlineDate: DateTime(2026, 5, 1),
        beginTrialDate: DateTime(2026, 4, 1),
        discountEntitlementDeadlineDate: DateTime(2026, 5, 5),
      );

      testWidgets('ピルシートが終了していても、ピルシート終了の表示より先に買い切りオファーのバーを表示する',
          (WidgetTester tester) async {
        await pumpAnnouncementBar(
          tester,
          user: userAfterDiscountDeadline,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
          usageDays: 100,
          // 40日前に始めた21錠のシートは今日を含まず、activePillSheet が null になる
          pillSheetBeginDate:
              DateTime(2026, 7, 3).subtract(const Duration(days: 40)),
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferAnnouncementBar),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) => widget is EndedPillSheet),
          findsNothing,
        );
      });

      testWidgets('純広告の配信中でも、純広告より先に買い切りオファーのバーを表示する',
          (WidgetTester tester) async {
        await pumpAnnouncementBar(
          tester,
          user: userAfterDiscountDeadline,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
          usageDays: 100,
          pilllAds: PilllAds(
            pilllAdID: null,
            description: 'これは広告用のテキスト',
            destinationURL: 'https://github.com/bannzai',
            // 今日 2026-07-03 を含む配信期間
            startDateTime: DateTime(2026, 7, 1),
            endDateTime: DateTime(2026, 7, 10, 23, 59, 59),
            hexColor: '#111111',
            imageURL: null,
          ),
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferAnnouncementBar),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) => widget is PilllAdsAnnouncementBar),
          findsNothing,
        );
      });

      group('トライアル中の利用者', () {
        // トライアルの期限 2026-07-08 が今日 2026-07-03 の 5 日後で、残り 10 日以内のトライアルの案内 (PremiumTrialLimitAnnouncementBar) の対象
        final userInTrial = User(
          isPremium: false,
          trialDeadlineDate: DateTime(2026, 7, 8),
          beginTrialDate: DateTime(2026, 6, 8),
        );

        testWidgets('付与の期限内は、トライアルの案内より先に買い切りオファーのバーを表示する',
            (WidgetTester tester) async {
          await pumpAnnouncementBar(
            tester,
            user: userInTrial,
            lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
            usageDays: 100,
          );

          expect(
            find.byWidgetPredicate(
                (widget) => widget is LifetimeOfferAnnouncementBar),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
                (widget) => widget is PremiumTrialLimitAnnouncementBar),
            findsNothing,
          );
        });

        testWidgets('運営の付与が無い時は、これまでどおりトライアルの案内を表示する',
            (WidgetTester tester) async {
          await pumpAnnouncementBar(
            tester,
            user: userInTrial,
            usageDays: 100,
          );

          expect(
            find.byWidgetPredicate(
                (widget) => widget is PremiumTrialLimitAnnouncementBar),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
                (widget) => widget is LifetimeOfferAnnouncementBar),
            findsNothing,
          );
        });
      });
    });

    testWidgets('プレミアム（買い切り未購入）ユーザーでも表示される', (WidgetTester tester) async {
      await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: true,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
      );

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsOneWidget,
      );
    });

    testWidgets('バーの初回表示時に表示期限の起点となる初回表示時刻が記録される', (WidgetTester tester) async {
      final sharedPreferences = await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: false,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
      );

      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        DateTime(2026, 7, 3).toIso8601String(),
      );
    });

    testWidgets(
        '運営が付与した買い切りオファーの表示中は初回表示時刻を記録せず、バーを表示したまま付与の期限を過ぎて通常のオファーに切り替わった時に記録する',
        (WidgetTester tester) async {
      // 付与の期限: 2026-07-03 12:00。表示した時の現在時刻(tick)は2026-07-03 00:00で、その後13:00へ進める。
      // 利用日数340日は通常のオファーの表示期間内のため、付与の期限を過ぎてもバーは表示されたまま
      final fakeTick = FakeTick(fakeDateTime: DateTime(2026, 7, 3));
      final sharedPreferences = await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: false,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
        lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
        fakeTick: fakeTick,
      );

      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        isNull,
      );

      fakeTick.setFakeDateTime(dateTime: DateTime(2026, 7, 3, 13));
      await tester.pump();
      await tester.pump();

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsOneWidget,
      );
      // 初回表示時刻は now()（todayRepositoryのモックで2026-07-03 00:00）で記録される
      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        DateTime(2026, 7, 3).toIso8601String(),
      );
    });

    testWidgets('通常のオファーの表示期間外の利用者では、付与の期限を過ぎるとバーが消え、初回表示時刻を記録しない',
        (WidgetTester tester) async {
      // 利用日数100日は既定のRemote Config（335 < n < 355）で通常のオファーの表示期間外
      final fakeTick = FakeTick(fakeDateTime: DateTime(2026, 7, 3));
      final sharedPreferences = await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: false,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
        lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
        fakeTick: fakeTick,
        usageDays: 100,
      );

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsOneWidget,
      );

      fakeTick.setFakeDateTime(dateTime: DateTime(2026, 7, 3, 13));
      await tester.pump();
      await tester.pump();

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsNothing,
      );
      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        isNull,
      );
    });

    testWidgets('表示期限までの残り時間がカウントダウン表示される', (WidgetTester tester) async {
      // 初回表示時刻: 2026-07-02 09:00、現在時刻(tick): 2026-07-03 00:00 → 残り9時間
      await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: false,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
        initialSharedPreferencesValues: {
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
        },
      );

      expect(find.textContaining('残り 09:00:00'), findsOneWidget);
    });

    testWidgets('表示期限を過ぎている場合は表示されない', (WidgetTester tester) async {
      // 初回表示時刻: 2026-07-01 09:00、現在時刻(tick): 2026-07-03 00:00 → 期限(24時間)超過
      await pumpAnnouncementBar(
        tester,
        user: const User(
          isPremium: true,
          trialDeadlineDate: null,
          beginTrialDate: null,
          discountEntitlementDeadlineDate: null,
        ),
        initialSharedPreferencesValues: {
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              DateTime(2026, 7, 1, 9, 0, 0).toIso8601String(),
        },
      );

      expect(
        find.byWidgetPredicate(
            (widget) => widget is LifetimeOfferAnnouncementBar),
        findsNothing,
      );
    });
  });

  group('#AdMob より先に判定する告知と、その判定に使う値の読み込み待ち', () {
    // 利用 390〜400 日目は飲み忘れの特別オファー (SpecialOfferingAnnouncementBar2) の対象期間 (RemoteConfigParameter の既定値)
    const daysInSpecialOffering2Period = 395;
    const daysBeforeSpecialOffering2Period = 300;
    // 利用日数で出る特別オファーを閉じた状態。利用日数を変えたテストで、AdMob より先にそれらの告知が当たらないようにする
    const specialOfferingsClosed = {
      BoolKey.specialOfferingIsClosed: true,
      BoolKey.specialOfferingIsClosed2: true,
    };

    // 2 日前に服用を記録し、1 日前の記録が無い履歴 (pumpAnnouncementBar の今日は 2024-01-01)
    final missedOneDayHistories = [
      PillSheetModifiedHistory(
        id: 'taken',
        actionType: PillSheetModifiedActionType.takenPill.name,
        estimatedEventCausingDate: DateTime(2023, 12, 30),
        createdAt: DateTime(2023, 12, 30),
        value: const PillSheetModifiedHistoryValue(),
        beforePillSheetGroup: null,
        afterPillSheetGroup: null,
      ),
    ];

    /// AnnouncementBar を表示し、google_mobile_ads のプラットフォームチャネルで呼ばれたメソッド名を返す。
    /// AdMob より先に判定する値 ([appIsReleased]・[pilllAds]・[pillSheetModifiedHistories]) を引数で差し替える。
    /// [firebaseUserCreationDaysAgo] は利用開始から今日までの日数で、null なら利用開始日を取得できていない状態にする。
    /// [specialOfferingUserCreationDateTimeOffset] は年額の特別オファーの対象になる、利用開始からの日数。
    /// [purchaseOfferings] は、年額か月額の特別オファーの対象の時と、買い切りオファー (lifetimeOfferEnabled) を有効にした時に AdMob の前に待つ。
    /// 買い切りオファーを有効にした時は、[isLifetimePurchased]・[lifetimeOfferEntitlementExpirationDate] と、
    /// 利用 3 年以上の無料ユーザーでは [hasPurchasedAnyProduct] も AdMob の前に待つ
    Future<List<String>> pumpAnnouncementBar(
      WidgetTester tester, {
      required User user,
      required Future<bool> appIsReleased,
      required Stream<PilllAds?> pilllAds,
      required Stream<List<PillSheetModifiedHistory>>
          pillSheetModifiedHistories,
      int? firebaseUserCreationDaysAgo,
      Map<String, Object> initialSharedPreferencesValues = const {},
      // 買い切りオファーは Remote Config の既定値 (RemoteConfigParameterDefaultValues.lifetimeOfferEnabled) で無効
      bool lifetimeOfferEnabled = false,
      // null なら買い切りを買っていない状態 (無料ユーザーの通常の状態) にする
      Future<bool>? isLifetimePurchased,
      // null なら RevenueCat の Offering が 1 つも無い状態 (買い切りオファーのパッケージが無く、オファーを出さない) にする
      Future<Offerings>? purchaseOfferings,
      // null なら RevenueCat での購入履歴が無い状態 (無料ユーザーの通常の状態) にする
      Future<bool>? hasPurchasedAnyProduct,
      // null なら割引の Offering に月額のパッケージが無い状態 (purchaseOfferings の既定の、Offering が 1 つも無い状態と同じ) にする
      Package? monthlyDiscountPackage,
      // null なら運営が買い切りオファーを付与していない状態 (ほとんどの利用者の状態) にする
      Future<DateTime?>? lifetimeOfferEntitlementExpirationDate,
      // 自社広告は日本語のロケールで出すため、既定は自社広告の待ちが効く日本語にする
      bool isJaLocale = true,
      // 既定は Remote Config の既定値と同じにし、年額の特別オファーの対象にしない
      int specialOfferingUserCreationDateTimeOffset =
          RemoteConfigParameterDefaultValues
              .specialOfferingUserCreationDateTimeOffset,
    }) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2024, 1, 1);
      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues({
        ...allFeatureAppealDismissedPrefs(),
        ...initialSharedPreferencesValues,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      final calledMethods =
          mockGoogleMobileAdsChannel(tester, adSizeHeight: Future.value(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appIsReleasedProvider.overrideWith((ref) => appIsReleased),
            pilllAdsProvider.overrideWith((ref) => pilllAds),
            pillSheetModifiedHistoriesWithRangeProvider(
              begin: mockToday.subtract(const Duration(days: 30)),
              end: mockToday,
            ).overrideWith((ref) => pillSheetModifiedHistories),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                firebaseUserCreationDaysAgo == null
                    ? null
                    : FakeFirebaseAuthUser(
                        fakeCreationTime: mockToday.subtract(
                            Duration(days: firebaseUserCreationDaysAgo))),
              ),
            ),
            latestPillSheetGroupProvider.overrideWith(
              (ref) => Stream.value(
                PillSheetGroup(
                  pillSheetIDs: ['1'],
                  pillSheets: [
                    PillSheet.create(
                      PillSheetType.pillsheet_21,
                      lastTakenDate: mockToday,
                      beginDate: mockToday.subtract(const Duration(days: 5)),
                      pillTakenCount: 1,
                    ),
                  ],
                  createdAt: mockToday,
                  pillSheetAppearanceMode: PillSheetAppearanceMode.number,
                ),
              ),
            ),
            userProvider.overrideWith((ref) => Stream.value(user)),
            isLinkedProvider.overrideWithValue(true),
            isJaLocaleProvider.overrideWithValue(isJaLocale),
            isLifetimePurchasedProvider.overrideWith(
                (ref) => isLifetimePurchased ?? Future.value(false)),
            purchaseOfferingsProvider.overrideWith((ref) =>
                purchaseOfferings ?? Future.value(const Offerings({}))),
            hasPurchasedAnyProductProvider.overrideWith(
                (ref) => hasPurchasedAnyProduct ?? Future.value(false)),
            monthlyDiscountPackageProvider
                .overrideWith((ref) => monthlyDiscountPackage),
            lifetimeOfferEntitlementExpirationDateProvider.overrideWith((ref) =>
                lifetimeOfferEntitlementExpirationDate ?? Future.value(null)),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(
                    lifetimeOfferEnabled: lifetimeOfferEnabled,
                    specialOfferingUserCreationDateTimeOffset:
                        specialOfferingUserCreationDateTimeOffset)),
          ],
          child: const MaterialApp(home: Material(child: AnnouncementBar())),
        ),
      );
      await tester.pump();
      await tester.pump();

      // main の setUp が iOS に固定した値を、テストの終わりに戻す (flutter_test はテストの終わりに null かを検査する)
      debugDefaultTargetPlatformOverride = null;
      return calledMethods;
    }

    /// 本番の flavor にする。ストアの公開状況で AdMob を出し分ける分岐は本番の flavor だけで動くため
    void useProductionFlavor() {
      final flavor = Environment.flavor;
      Environment.flavor = Flavor.PRODUCTION;
      addTearDown(() => Environment.flavor = flavor);
    }

    const freeUser = User(isPremium: false);
    final trialUser = User(
      isPremium: false,
      beginTrialDate: DateTime(2023, 12, 20),
      trialDeadlineDate: DateTime(2024, 1, 20),
    );

    group('本番の flavor で、ストアの公開状況 (appIsReleasedProvider) を取得している間', () {
      testWidgets('トライアル中のユーザーには AdMob を出さず、広告もリクエストしない', (tester) async {
        useProductionFlavor();
        expect(
          await pumpAnnouncementBar(
            tester,
            user: trialUser,
            appIsReleased: Completer<bool>().future,
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('プレミアムのユーザーには、取得を待たずにプレミアム向けの告知を出す', (tester) async {
        useProductionFlavor();
        await pumpAnnouncementBar(
          tester,
          user: const User(isPremium: true),
          appIsReleased: Completer<bool>().future,
          pilllAds: Stream.value(null),
          pillSheetModifiedHistories: Stream.value([]),
          isLifetimePurchased: Future.value(true),
        );
        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeSubscriptionWarningAnnouncementBar),
          findsOneWidget,
        );
      });

      testWidgets('トライアル中でない無料ユーザーにも、取得が終わるまで AdMob を出さない', (tester) async {
        useProductionFlavor();
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Completer<bool>().future,
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });
    });

    group('本番の flavor で、ストアの公開状況を取得した後', () {
      testWidgets('ストアに未公開の版なら、トライアル中のユーザーにも AdMob を出す', (tester) async {
        useProductionFlavor();
        expect(
          await pumpAnnouncementBar(
            tester,
            user: trialUser,
            appIsReleased: Future.value(false),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('ストアに公開済みの版なら、トライアル中のユーザーには AdMob を出さない', (tester) async {
        useProductionFlavor();
        expect(
          await pumpAnnouncementBar(
            tester,
            user: trialUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('ストアに公開済みの版なら、トライアル中でない無料ユーザーに AdMob を出す', (tester) async {
        useProductionFlavor();
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });
    });

    group('Pilll の自社広告 (pilllAdsProvider)', () {
      testWidgets('読み込んでいる間は AdMob を出さず、広告もリクエストしない', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: StreamController<PilllAds?>().stream,
            pillSheetModifiedHistories: Stream.value([]),
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('日本語以外のロケールでも、デバッグビルドでは読み込んでいる間は AdMob を出さない',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: StreamController<PilllAds?>().stream,
            pillSheetModifiedHistories: Stream.value([]),
            isJaLocale: false,
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('読み込みに失敗したら、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.error(Exception('pilll_ads の取得に失敗')),
            pillSheetModifiedHistories: Stream.value([]),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });
    });

    group('#SpecialOfferingAnnouncementBar', () {
      testWidgets('特別価格の年額が通常の年額より安ければ出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          isEmpty,
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsOneWidget);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsNothing);
      });

      testWidgets('特別価格の年額が通常の年額より高ければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 32.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('特別価格の年額が通常の年額と同じなら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 29.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('特別価格の年額が取れなければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: null,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('通常の年額が取れなければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 25.99,
                annualPremiumPrice: null,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('ストアの商品の取得に失敗したら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            // pumpAnnouncementBar は provider が購読する前に await するため、受け手の無い失敗としてテストが落ちないよう ignore で受け手を付けておく
            purchaseOfferings: Future<Offerings>.error(Exception('Offering の取得に失敗'))..ignore(),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('ストアの商品を読み込んでいる間は、AdMob も出さない', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          isEmpty,
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsNothing);
      });

      testWidgets('特別価格の年額だけが通常より高ければ、次の順番の月額の特別オファーを出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 32.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          isEmpty,
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsOneWidget);
        expect(find.byType(AdMob), findsNothing);
      });

      testWidgets('特別価格の年額が安くても、帯を閉じた後なら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            initialSharedPreferencesValues: {BoolKey.specialOfferingIsClosed: true},
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('特別価格の年額が安くても、対象になる日の前日なら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period + 1,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('帯を閉じた後なら、ストアの商品の読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            specialOfferingUserCreationDateTimeOffset: daysInSpecialOffering2Period,
            initialSharedPreferencesValues: {BoolKey.specialOfferingIsClosed: true},
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });
    });

    group('#SpecialOfferingAnnouncementBar2', () {
      testWidgets('特別価格の月額が通常の月額より安ければ出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          isEmpty,
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsOneWidget);
        expect(find.byType(AdMob), findsNothing);
      });

      testWidgets('飲み忘れがあっても、特別価格の月額が通常の月額より高ければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 25.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 4.49,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、特別価格の月額が通常の月額と同じなら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 25.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.99,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、特別価格の月額が取れなければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 25.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: null,
                monthlyPremiumPrice: 3.99,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、通常の月額が取れなければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 25.99,
                annualPremiumPrice: 29.99,
                monthlySpecialPrice: 3.49,
                monthlyPremiumPrice: null,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、ストアの商品の取得に失敗したら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            // pumpAnnouncementBar は provider が購読する前に await するため、受け手の無い失敗としてテストが落ちないよう ignore で受け手を付けておく
            purchaseOfferings: Future<Offerings>.error(Exception('Offering の取得に失敗'))..ignore(),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('特別価格の月額が安くても、飲み忘れが無ければ出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('ストアの商品を読み込んでいる間は、AdMob も出さない', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          isEmpty,
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsNothing);
      });

      testWidgets('飲み忘れが無ければ、ストアの商品の読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(const <PillSheetModifiedHistory>[]),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあり特別価格の月額が安くても、対象期間の前なら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysBeforeSpecialOffering2Period,
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあり特別価格の月額が安くても、帯を閉じた後なら出さず、AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            initialSharedPreferencesValues: {BoolKey.specialOfferingIsClosed2: true},
            purchaseOfferings: Future.value(
              specialAndPremiumOfferings(
                annualSpecialPrice: 3600,
                annualPremiumPrice: 4800,
                monthlySpecialPrice: 480,
                monthlyPremiumPrice: 600,
              ),
            ),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、対象期間の前なら、ストアの商品の読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysBeforeSpecialOffering2Period,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });

      testWidgets('飲み忘れがあっても、帯を閉じた後なら、ストアの商品の読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value(missedOneDayHistories),
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            initialSharedPreferencesValues: {BoolKey.specialOfferingIsClosed2: true},
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byType(SpecialOfferingAnnouncementBar), findsNothing);
        expect(find.byType(SpecialOfferingAnnouncementBar2), findsNothing);
        expect(find.byType(AdMob), findsOneWidget);
      });
    });

    group('服用履歴 (pillSheetModifiedHistoriesWithRangeProvider) を読み込んでいる間', () {
      testWidgets('飲み忘れの特別オファーの対象期間で、オファーを閉じていなければ AdMob を出さない',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories:
                StreamController<List<PillSheetModifiedHistory>>().stream,
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('飲み忘れの特別オファーの対象期間でも、オファーを閉じていれば履歴を待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories:
                StreamController<List<PillSheetModifiedHistory>>().stream,
            firebaseUserCreationDaysAgo: daysInSpecialOffering2Period,
            initialSharedPreferencesValues: {
              BoolKey.specialOfferingIsClosed2: true
            },
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('飲み忘れの特別オファーの対象期間の前なら、履歴を待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories:
                StreamController<List<PillSheetModifiedHistory>>().stream,
            firebaseUserCreationDaysAgo: daysBeforeSpecialOffering2Period,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });
    });

    group(
        '買い切りオファーが有効な時、買い切りの購入状況 (isLifetimePurchasedProvider) と RevenueCat の Offering (purchaseOfferingsProvider) を',
        () {
      testWidgets('買い切りの購入状況を読み込んでいる間は AdMob を出さない', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            isLifetimePurchased: Completer<bool>().future,
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('RevenueCat の Offering を読み込んでいる間は AdMob を出さない',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('運営が付与した買い切りオファーの期限を読み込んでいる間は AdMob を出さない', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            lifetimeOfferEntitlementExpirationDate:
                Completer<DateTime?>().future,
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets('運営が付与した買い切りオファーの期限を取得できなかったら、付与なしとして待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            // pumpAnnouncementBar は provider が購読する前に await するため、受け手の無い失敗としてテストが落ちないよう ignore で受け手を付けておく
            lifetimeOfferEntitlementExpirationDate:
                Future<DateTime?>.error(Exception('付与の期限の取得に失敗'))..ignore(),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('どちらも読み込んだ後、買い切りオファーの対象でなければ AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('利用 3 年以上の無料ユーザーで、RevenueCat の購入履歴を読み込んでいる間は AdMob を出さない',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            firebaseUserCreationDaysAgo: monthly300OfferUsageDaysSince,
            initialSharedPreferencesValues: specialOfferingsClosed,
            lifetimeOfferEnabled: true,
            hasPurchasedAnyProduct: Completer<bool>().future,
            monthlyDiscountPackage: FakeRevenueCatPackage(),
          ),
          isEmpty,
        );
        expect(
            find.byWidgetPredicate((widget) => widget is AdMob), findsNothing);
      });

      testWidgets(
          '利用 3 年以上の無料ユーザーで、RevenueCat の購入履歴を読み込んだ後、オファーの対象でなければ AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            firebaseUserCreationDaysAgo: monthly300OfferUsageDaysSince,
            initialSharedPreferencesValues: specialOfferingsClosed,
            lifetimeOfferEnabled: true,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('利用 3 年の 1 日前の無料ユーザーには、RevenueCat の購入履歴の読み込みを待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            firebaseUserCreationDaysAgo: monthly300OfferUsageDaysSince - 1,
            initialSharedPreferencesValues: specialOfferingsClosed,
            lifetimeOfferEnabled: true,
            hasPurchasedAnyProduct: Completer<bool>().future,
            monthlyDiscountPackage: FakeRevenueCatPackage(),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('利用開始日を取得できていない無料ユーザーには、RevenueCat の購入履歴の読み込みを待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            hasPurchasedAnyProduct: Completer<bool>().future,
            monthlyDiscountPackage: FakeRevenueCatPackage(),
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets(
          '利用 3 年以上の無料ユーザーでも、割引の Offering にオファーのパッケージが無ければ、RevenueCat の購入履歴の読み込みを待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            firebaseUserCreationDaysAgo: monthly300OfferUsageDaysSince,
            initialSharedPreferencesValues: specialOfferingsClosed,
            lifetimeOfferEnabled: true,
            hasPurchasedAnyProduct: Completer<bool>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('買い切りの購入状況を取得できなかったら、Offering の読み込みを待たずに AdMob を出す',
          (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            // pumpAnnouncementBar は provider が購読する前に await するため、受け手の無い失敗としてテストが落ちないよう ignore で受け手を付けておく。
            // ignore は後から付いた受け手 (FutureProvider) にも失敗を届ける
            isLifetimePurchased:
                Future<bool>.error(Exception('買い切りの購入状況の取得に失敗'))..ignore(),
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('買い切りを買っていれば、Offering の読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            lifetimeOfferEnabled: true,
            isLifetimePurchased: Future.value(true),
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });

      testWidgets('買い切りオファーが無効なら、読み込みを待たずに AdMob を出す', (tester) async {
        expect(
          await pumpAnnouncementBar(
            tester,
            user: freeUser,
            appIsReleased: Future.value(true),
            pilllAds: Stream.value(null),
            pillSheetModifiedHistories: Stream.value([]),
            isLifetimePurchased: Completer<bool>().future,
            purchaseOfferings: Completer<Offerings>().future,
          ),
          contains('AdSize#getLargeAnchoredAdaptiveBannerAdSize'),
        );
        expect(find.byWidgetPredicate((widget) => widget is AdMob),
            findsOneWidget);
      });
    });
  });
}
