import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/lifetime_offer/lifetime_offer_copy_variant.dart';
import 'package:pilll/features/lifetime_offer/page.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/root/resolver/show_lifetime_offer_on_app_launch.dart';
import 'package:pilll/features/root/resolver/show_paywall_on_app_launch.dart';
import 'package:pilll/provider/app_is_released.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/mock.mocks.dart';

class _LifetimeFakeProduct extends Fake implements StoreProduct {
  @override
  String get priceString => '';
  @override
  double get price => 12000;
}

class _LifetimeFakePackage extends Fake implements Package {
  @override
  StoreProduct get storeProduct => _LifetimeFakeProduct();
  @override
  PackageType get packageType => PackageType.lifetime;
}

void main() {
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    // showLifetimeOfferPage の logScreenView がFirebase未初期化の例外を投げるためFakeに差し替える
    analytics = FakeAnalytics();
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(414.0, 896.0),
      );
    }
  });

  group('#ShowLifetimeOfferOnAppLaunch', () {
    // 買い切りオファーの表示条件を満たした状態でResolverを起動する
    Future<SharedPreferences> pumpShowLifetimeOfferOnAppLaunch(
      WidgetTester tester, {
      Map<String, Object> initialSharedPreferencesValues = const {},
      bool shownPaywallOnThisAppLaunch = false,
      // 周期0の通常のオファーの表示期間（既定 335 < n < 355）の内から選ぶ
      int usageDays = 340,
      DateTime? lifetimeOfferEntitlementExpirationDate,
      // true なら付与の期限を取得し終わらない状態にする
      bool isLifetimeOfferEntitlementExpirationDateLoading = false,
    }) async {
      final mockTodayRepository = MockTodayService();
      final mockToday = DateTime(2026, 7, 3);

      when(mockTodayRepository.now()).thenReturn(mockToday);
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues(initialSharedPreferencesValues);
      final sharedPreferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            // 本物のTickはTimer.periodicを作りpumpAndSettleが完了しないためFakeに差し替える
            tickProvider.overrideWith(() => FakeTick(fakeDateTime: mockToday)),
            remoteConfigParameterProvider.overrideWithValue(
              RemoteConfigParameter(lifetimeOfferEnabled: true),
            ),
            isLifetimePurchasedProvider.overrideWith(
              (ref) => Future.value(false),
            ),
            lifetimeOfferEntitlementExpirationDateProvider.overrideWith(
              (ref) => isLifetimeOfferEntitlementExpirationDateLoading
                  ? Completer<DateTime?>().future
                  : Future.value(lifetimeOfferEntitlementExpirationDate),
            ),
            lifetimeDiscountPackageProvider.overrideWith(
              (ref) => _LifetimeFakePackage(),
            ),
            monthlyDiscountPackageProvider.overrideWith(
              (ref) => _LifetimeFakePackage(),
            ),
            hasPurchasedAnyProductProvider.overrideWith(
              (ref) => Future.value(false),
            ),
            lifetimePremiumPackageProvider.overrideWith(
              (ref) => _LifetimeFakePackage(),
            ),
            lifetimeDiscountRateProvider.overrideWith((ref) => 40.0),
            appIsReleasedProvider.overrideWith((ref) => true),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  fakeCreationTime:
                      mockToday.subtract(Duration(days: usageDays)),
                ),
              ),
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
            shownPaywallOnThisAppLaunchProvider.overrideWith(
              (ref) => shownPaywallOnThisAppLaunch,
            ),
          ],
          child: MaterialApp(
            home: ShowLifetimeOfferOnAppLaunch(
              builder: (_) => const Scaffold(body: SizedBox.shrink()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      debugDefaultTargetPlatformOverride = null;
      return sharedPreferences;
    }

    testWidgets('表示条件を満たし未表示の場合は起動時にモーダルが表示され、表示済みフラグと初回表示時刻が周期のキーに記録される',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(tester);

      expect(
        find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
        findsOneWidget,
      );
      expect(
        sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 0)),
        isTrue,
      );
      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        DateTime(2026, 7, 3).toIso8601String(),
      );
    });

    testWidgets('初回表示時刻がセット済みの場合は上書きされない（set-if-absent）',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(
        tester,
        initialSharedPreferencesValues: {
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
        },
      );

      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
      );
    });

    testWidgets('運営が付与した買い切りオファーの期限内は、モーダルが表示されず、表示済みフラグと初回表示時刻も記録されない',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(tester,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 10));

      expect(find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
          findsNothing);
      expect(
          sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 0)),
          isNull);
      expect(
          sharedPreferences
              .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
          isNull);
    });

    testWidgets(
        '運営が付与した買い切りオファーの期限の取得中は、利用日数が周期の範囲内でもモーダルが表示されず、表示済みフラグと初回表示時刻も記録されない',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(tester,
          isLifetimeOfferEntitlementExpirationDateLoading: true);

      expect(find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
          findsNothing);
      expect(
          sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 0)),
          isNull);
      expect(
          sharedPreferences
              .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
          isNull);
    });

    testWidgets('運営が付与した買い切りオファーの期限を過ぎていれば、通常どおりモーダルが表示される',
        (WidgetTester tester) async {
      await pumpShowLifetimeOfferOnAppLaunch(tester,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 2));

      expect(find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
          findsOneWidget);
    });

    // 起動したまま時刻を進め、付与の期限（2026-07-10 00:00:00）を過ぎた状態にする
    Future<void> passGrantExpiration(WidgetTester tester) async {
      (ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
              .read(tickProvider.notifier) as FakeTick)
          .setFakeDateTime(dateTime: DateTime(2026, 7, 10, 0, 0, 1));
      await tester.pumpAndSettle();
    }

    testWidgets(
        '起動中に運営が付与した買い切りオファーの期限を過ぎても、その起動ではモーダルが表示されず、表示済みフラグと初回表示時刻も記録されない',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(tester,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 10));
      await passGrantExpiration(tester);

      expect(find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
          findsNothing);
      expect(
          sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 0)),
          isNull);
      expect(
          sharedPreferences
              .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
          isNull);
    });

    testWidgets(
        '利用3年以上で、付与の期限を過ぎた後に提示するプランの判定をやり直して表示条件が一度falseになっても、その起動ではモーダルが表示されない',
        (WidgetTester tester) async {
      await pumpShowLifetimeOfferOnAppLaunch(tester,
          // 3年以上（1095日以上）で周期内の日数が表示期間の範囲内（1435 % 365 = 340）
          usageDays: 1435,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 10));
      await passGrantExpiration(tester);

      expect(find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
          findsNothing);
    });

    testWidgets('オファー画面を開いたまま運営が付与した買い切りオファーの期限を過ぎても、2枚目のオファー画面が重ならない',
        (WidgetTester tester) async {
      await pumpShowLifetimeOfferOnAppLaunch(tester,
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 10));
      // お知らせバーのタップと同じ関数で画面を開く
      unawaited(showLifetimeOfferPage(
        tester.element(find.byType(Scaffold)),
        source: PaywallSource.lifetimeOfferBar,
        copyVariant: LifetimeOfferCopyVariant.defaultVariant,
        isMonthly300Offer: false,
      ));
      await tester.pumpAndSettle();
      await passGrantExpiration(tester);

      // 背面のルートの画面も数えるため skipOffstage: false にする
      expect(
          find.byWidgetPredicate((widget) => widget is LifetimeOfferPage,
              skipOffstage: false),
          findsOneWidget);
    });

    testWidgets('表示済みフラグが立っている場合はモーダルが表示されない', (WidgetTester tester) async {
      await pumpShowLifetimeOfferOnAppLaunch(
        tester,
        initialSharedPreferencesValues: {
          lifetimeOfferAutoModalShownKey(cycle: 0): true,
        },
      );

      expect(
        find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
        findsNothing,
      );
    });

    testWidgets('前周期（1年目）で表示済みでも、新しい周期（2年目）では再度モーダルが表示され周期のキーにフラグが立つ',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(
        tester,
        usageDays: 705,
        initialSharedPreferencesValues: {
          lifetimeOfferAutoModalShownKey(cycle: 0): true,
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              DateTime(2025, 7, 1, 9, 0, 0).toIso8601String(),
        },
      );

      expect(
        find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
        findsOneWidget,
      );
      expect(
        sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 1)),
        isTrue,
      );
      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 1)),
        DateTime(2026, 7, 3).toIso8601String(),
      );
    });

    testWidgets('モーダルを表示した起動では起動時自動モーダルの共有フラグ(shownPaywallOnThisAppLaunch)が立つ',
        (WidgetTester tester) async {
      await pumpShowLifetimeOfferOnAppLaunch(tester);

      expect(
          ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
              .read(shownPaywallOnThisAppLaunchProvider),
          isTrue);
    });

    testWidgets('同一起動で起動時ペイウォールが表示済みの場合はモーダルが表示されず、フラグも初回表示時刻も記録されない',
        (WidgetTester tester) async {
      final sharedPreferences = await pumpShowLifetimeOfferOnAppLaunch(
        tester,
        shownPaywallOnThisAppLaunch: true,
      );

      expect(
        find.byWidgetPredicate((widget) => widget is LifetimeOfferPage),
        findsNothing,
      );
      expect(
        sharedPreferences.getBool(lifetimeOfferAutoModalShownKey(cycle: 0)),
        isNull,
      );
      expect(
        sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)),
        isNull,
      );
    });
  });
}
