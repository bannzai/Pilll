import 'dart:async';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/app.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/lifetime_offer/lifetime_offer_copy_variant.dart';
import 'package:pilll/features/lifetime_offer/page.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_complete_dialog.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/iphone_duo.dart';
import '../../helper/mock.mocks.dart';
import '../../helper/purchase.dart';

class _LifetimeFakeProduct extends Fake implements StoreProduct {
  @override
  String get identifier => 'lifetime_id';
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
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(414.0, 896.0),
      );
    }
  });

  group('#LifetimeOfferPageBody', () {
    Future<void> pumpLifetimeOfferPageBody(
      WidgetTester tester, {
      required User user,
      bool isLifetimePurchased = false,
      bool hasLifetimeDiscountPackage = true,
      Map<String, Object> initialSharedPreferencesValues = const {},
      LifetimeOfferCopyVariant copyVariant =
          LifetimeOfferCopyVariant.defaultVariant,
      bool isMonthly300Offer = false,
      DateTime? lifetimeOfferEntitlementExpirationDate,
      FakeTick? fakeTick,
      ThemeData? theme,
      FakePurchase? purchase,
    }) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues(initialSharedPreferencesValues);
      final sharedPreferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            if (purchase != null) purchaseProvider.overrideWithValue(purchase),
            // 本物のTickはTimer.periodicを作りpending timerでテストが失敗するためFakeに差し替える
            // 時刻を進めないテストは、利用日数340日の利用者が通常のオファーの表示期間内になる2026-07-03で固定する
            tickProvider.overrideWith(
                () => fakeTick ?? FakeTick(fakeDateTime: DateTime(2026, 7, 3))),
            lifetimeOfferEntitlementExpirationDateProvider.overrideWith(
              (ref) => Future.value(lifetimeOfferEntitlementExpirationDate),
            ),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
            lifetimeDiscountPackageProvider.overrideWith(
              (ref) =>
                  hasLifetimeDiscountPackage ? _LifetimeFakePackage() : null,
            ),
            monthlyDiscountPackageProvider.overrideWith(
              (ref) => _LifetimeFakePackage(),
            ),
            lifetimePremiumPackageProvider.overrideWith(
              (ref) => _LifetimeFakePackage(),
            ),
            lifetimeDiscountRateProvider.overrideWith((ref) => 40.0),
            isLifetimePurchasedProvider.overrideWith(
              (ref) => Future.value(isLifetimePurchased),
            ),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  fakeCreationTime:
                      DateTime(2026, 7, 3).subtract(const Duration(days: 340)),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: theme,
            home: Material(
              child: LifetimeOfferPageBody(
                user: user,
                source: PaywallSource.lifetimeOfferAppLaunch,
                copyVariant: copyVariant,
                isMonthly300Offer: isMonthly300Offer,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      debugDefaultTargetPlatformOverride = null;
    }

    group('訴求コピーのバリアント', () {
      testWidgets('defaultバリアントで現行の訴求コピーが表示される', (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          copyVariant: LifetimeOfferCopyVariant.defaultVariant,
        );

        expect(find.text('長く使ってくださっている方へ\n買い切りプランのご案内です'), findsOneWidget);
        expect(find.text('一度の購入で、ずっとプレミアム。\n月々のお支払いは不要です'), findsNothing);
      });

      testWidgets('ownershipバリアントで所有価値訴求のコピーが表示される',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          copyVariant: LifetimeOfferCopyVariant.ownership,
        );

        expect(find.text('一度の購入で、ずっとプレミアム。\n月々のお支払いは不要です'), findsOneWidget);
        expect(find.text('長く使ってくださっている方へ\n買い切りプランのご案内です'), findsNothing);
      });
    });

    testWidgets('月額300円プランでは月額向け訴求と価格カードが表示される', (WidgetTester tester) async {
      await pumpLifetimeOfferPageBody(
        tester,
        user: const User(isPremium: false),
        isMonthly300Offer: true,
      );

      expect(find.text('長くご愛顧いただいている皆様へ\n月額プランのご案内です'), findsOneWidget);
      expect(find.byType(Monthly300OfferPriceCard), findsOneWidget);
      expect(find.byType(LifetimeOfferPriceCard), findsNothing);
    });

    group('#LifetimeOfferSubscriptionCancelNotice', () {
      testWidgets('月額・年額プランで課金中（プレミアムかつ買い切り未購入）の場合は解約誘導文言が表示される',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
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
              (widget) => widget is LifetimeOfferSubscriptionCancelNotice),
          findsOneWidget,
        );
      });

      testWidgets('非課金ユーザーの場合は解約誘導文言が表示されない', (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferSubscriptionCancelNotice),
          findsNothing,
        );
      });

      testWidgets('プレミアムでも買い切り購入済みの場合は解約誘導文言が表示されない',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: true,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          isLifetimePurchased: true,
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferSubscriptionCancelNotice),
          findsNothing,
        );
      });
    });

    group('#LifetimeOfferPriceCard', () {
      testWidgets('割引packageが取得できている場合は価格カードが表示される',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
        );

        expect(
          find.byWidgetPredicate((widget) => widget is LifetimeOfferPriceCard),
          findsOneWidget,
        );
      });

      testWidgets('割引packageが取得できない場合はインジケータが表示される',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          hasLifetimeDiscountPackage: false,
        );

        expect(
          find.byWidgetPredicate((widget) => widget is ScaffoldIndicator),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) => widget is LifetimeOfferPriceCard),
          findsNothing,
        );
      });
    });

    group('利用日数の表示', () {
      testWidgets('creationTimeからの経過日数が表示される', (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
        );

        expect(
            find.text('Pilllを使い始めて340日', findRichText: true), findsOneWidget);
      });
    });

    group('#LifetimeOfferCountdownText', () {
      testWidgets('残り時間のカウントダウンが表示される（初回表示前は満額の24時間）',
          (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
        );

        expect(
          find.byWidgetPredicate(
              (widget) => widget is LifetimeOfferCountdownText),
          findsOneWidget,
        );
        expect(find.text('残り 24:00:00'), findsOneWidget);
      });
    });

    group('購入ボタンの無効化', () {
      testWidgets('表示期限切れの場合は購入ボタンが無効化され、終了メッセージが表示される',
          (WidgetTester tester) async {
        // 初回表示時刻: 2026-07-01 09:00 → 期限は+24時間の2026-07-02 09:00。現在時刻(tick)は2026-07-03で期限切れ
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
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
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull,
        );
        expect(find.text('このオファーは終了しました'), findsOneWidget);
      });

      testWidgets('買い切り購入済みの場合は購入ボタンが無効化される', (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: true,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          isLifetimePurchased: true,
        );

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull,
        );
      });

      testWidgets('運営が付与した買い切りオファーの期限内は購入ボタンが有効で、付与の期限までの残り時間が表示される',
          (WidgetTester tester) async {
        // 付与の期限: 2026-07-03 12:00、現在時刻(tick): 2026-07-03 00:00 → 残り12時間
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 3, 12),
        );

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull,
        );
        expect(find.text('残り 12:00:00'), findsOneWidget);
      });

      testWidgets(
          '運営が付与した買い切りオファーの期限内に開いたページで付与の期限を過ぎると、通常のオファーの初回表示前でも購入ボタンが無効化され、終了メッセージが表示される',
          (WidgetTester tester) async {
        // 付与の期限: 2026-07-03 12:00。開いた時の現在時刻(tick)は2026-07-03 00:00で、その後13:00へ進める。
        // 通常のオファーの初回表示時刻は未記録のため、付与の期限を過ぎると通常の表示期限は未確定になる
        final fakeTick = FakeTick(fakeDateTime: DateTime(2026, 7, 3));
        await pumpLifetimeOfferPageBody(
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

        fakeTick.setFakeDateTime(dateTime: DateTime(2026, 7, 3, 13));
        await tester.pump();
        await tester.pump();

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull,
        );
        expect(find.text('このオファーは終了しました'), findsOneWidget);
      });

      testWidgets('付与の期限を過ぎた後に開いたページは、通常のオファーの表示期限内なら購入ボタンが有効',
          (WidgetTester tester) async {
        // 付与の期限: 2026-07-02 12:00（開く前に終了済み）、現在時刻(tick): 2026-07-03 00:00。通常のオファーの初回表示時刻は未記録
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          lifetimeOfferEntitlementExpirationDate: DateTime(2026, 7, 2, 12),
        );

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull,
        );
        expect(find.text('残り 24:00:00'), findsOneWidget);
      });

      testWidgets('期限内かつ未購入の場合は購入ボタンが有効', (WidgetTester tester) async {
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
        );

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull,
        );
      });
    });

    group('購入の結果', () {
      /// 購入の結果が [result] になる購入ボタンの処理を呼ぶ
      Future<void> purchaseWithResult(WidgetTester tester, {required Object result}) async {
        analytics = FakeAnalytics();
        await pumpLifetimeOfferPageBody(tester, user: const User(isPremium: false), purchase: FakePurchase(results: [result]));
        tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, '期間限定の価格で購入する')).onPressed!();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('取り消した時は、別のプランを案内せずに理由だけを聞く', (tester) async {
        await purchaseWithResult(tester, result: false);

        expect(tester.widget<PurchaseCancelSurveySheet>(find.byType(PurchaseCancelSurveySheet)).suggestedPackage, isNull);
      });

      testWidgets('購入の結果が返る前に画面が破棄された時は、理由を聞かない', (tester) async {
        final purchaseResult = Completer<bool>();
        await purchaseWithResult(tester, result: purchaseResult.future);
        await tester.pumpWidget(const SizedBox());
        purchaseResult.complete(false);
        await tester.pump();

        expect((analytics as FakeAnalytics).loggedEvents.where((event) => event.name == 'purchase_cancel_survey_viewed'), isEmpty);
      });

      testWidgets('購入した時は、完了を表示して理由は聞かない', (tester) async {
        await purchaseWithResult(tester, result: true);

        expect(find.byType(PremiumCompleteDialog), findsOneWidget);
        expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      });

      testWidgets('購入に失敗した時は、エラーを表示して理由は聞かない', (tester) async {
        await purchaseWithResult(tester, result: const FormatException('store error'));

        expect(find.byType(ErrorAlert), findsOneWidget);
        expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      });
    });

    group('閉じるボタンの×と背景の絵', () {
      /// 画面を本番と同じテーマ・アイコンのフォント・背景の絵で描き、×の形が周りの色と見分けられることを確かめる。
      /// 画面の大きさと inset は、呼ぶ前に tester.view に設定しておく
      Future<void> expectCloseIconDistinguishable(WidgetTester tester) async {
        await tester.runAsync(
          (FontLoader('MaterialIcons')
                ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
              .load,
        );
        // 絵の読み込みが描画に間に合わないと、絵の無い画面を確かめてしまうため、先に画像のキャッシュに載せる
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('images/lifetime_offer_background.jpg'),
            tester.element(find.byType(SizedBox)),
          ),
        );
        await pumpLifetimeOfferPageBody(
          tester,
          user: const User(
            isPremium: false,
            trialDeadlineDate: null,
            beginTrialDate: null,
            discountEntitlementDeadlineDate: null,
          ),
          theme: appThemeData,
        );

        final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first);
        final pixels = (await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ImageByteFormat.rawRgba);
          image.dispose();
          return bytes;
        }))!;
        final center = tester.getCenter(find.byIcon(Icons.close));
        // ×の中心から dx, dy だけ離れた画素の明るさ
        double luminanceAt({required int dx, required int dy}) {
          final offset =
              ((center.dy.toInt() + dy) * boundary.size.width.toInt() +
                      center.dx.toInt() +
                      dx) *
                  4;
          return Color.fromARGB(
            pixels.getUint8(offset + 3),
            pixels.getUint8(offset),
            pixels.getUint8(offset + 1),
            pixels.getUint8(offset + 2),
          ).computeLuminance();
        }

        // Icon の既定の大きさ 24px の半分 (https://api.flutter.dev/flutter/widgets/Icon/size.html )
        for (var dy = -12; dy < 12; dy++) {
          for (var dx = -12; dx < 12; dx++) {
            // ×の線は中心を通る太さ 2px の 2 本の対角線で、線の縁は背景と混ざった色になるため、縁から 1px 以上離れた画素だけを見る。
            // 対角線からの距離 2px (太さの半分 1px + 1px) は、dx と dy の差では 2 * √2 = 2.8px に当たる
            if ((dx.abs() - dy.abs()).abs() <= 3) {
              continue;
            }
            // 操作部品の形と隣り合う色に求められるコントラスト比 (WCAG 2.2 の 1.4.11)
            expect(
              (luminanceAt(dx: dx, dy: dy) + 0.05) /
                  (luminanceAt(dx: 0, dy: 0) + 0.05),
              greaterThanOrEqualTo(3),
              reason: '×の中心から ($dx, $dy) の画素',
            );
          }
        }
      }

      testWidgets('iPhone Duo を閉じた画面で、×の周りに濃い色の絵が重ならない', (tester) async {
        bindIPhoneDuoOuterView(tester);
        await expectCloseIconDistinguishable(tester);
      });

      testWidgets('iPhone Duo を開いた画面で、×の周りに濃い色の絵が重ならない', (tester) async {
        bindIPhoneDuoInnerView(tester);
        await expectCloseIconDistinguishable(tester);
      });

      // 縦長の iPhone と、対応する中で最も小さい iPhone の論理解像度と上の inset
      for (final (name, size, topInset) in const [
        ('iPhone 17', Size(402, 874), 62.0),
        ('iPhone SE', Size(375, 667), 20.0),
      ]) {
        testWidgets('$name の画面で、×の周りに濃い色の絵が重ならない', (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.view.padding = FakeViewPadding(top: topInset);
          addTearDown(tester.view.reset);
          await expectCloseIconDistinguishable(tester);
        });
      }
    });
  });
}
