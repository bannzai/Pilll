import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/lifetime_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/purchase_buttons.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';

/// テスト用のプランに共通の、表示元の offering
const _context = PresentedOfferingContext('offering', null, null);

/// 月額プラン
const _monthlyPackage = Package('monthly', PackageType.monthly,
    StoreProduct('monthly_id', '', '', 480, '¥480', 'JPY'), _context);

/// 年額プラン
const _annualPackage = Package('annual', PackageType.annual,
    StoreProduct('annual_id', '', '', 3600, '¥3,600', 'JPY'), _context);

/// 買い切りプラン
const _lifetimePackage = Package('lifetime', PackageType.lifetime,
    StoreProduct('lifetime_id', '', '', 12000, '¥12,000', 'JPY'), _context);

/// ストアの確認画面の結果を [result] で決める。例外を渡した時は投げる
class _FakePurchase extends Fake implements Purchase {
  /// bool なら購入の結果として返し、それ以外なら例外として投げる値
  final Object result;

  /// 購入を始めたプラン。始めた順
  final purchasedPackages = <Package>[];
  _FakePurchase({required this.result});

  @override
  Future<bool> call(Package package, {required PaywallSource source}) async {
    purchasedPackages.add(package);
    final result = this.result;
    if (result is bool) {
      return result;
    }
    throw result;
  }
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#PurchaseButtons', () {
    /// 月額・年額・買い切りを売る課金画面のボタンを、まだ理由を聞いていない端末で表示する
    Future<void> pumpPurchaseButtons(WidgetTester tester,
        {required _FakePurchase purchase}) async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final isLoading = ValueNotifier(false);
      addTearDown(isLoading.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
            purchaseProvider.overrideWithValue(purchase),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PurchaseButtons(
                  source: PaywallSource.appLaunch,
                  offeringType: OfferingType.premium,
                  monthlyPackage: _monthlyPackage,
                  annualPackage: _annualPackage,
                  lifetimePackage: _lifetimePackage,
                  monthlyPremiumPackage: _monthlyPackage,
                  isLoading: isLoading,
                  lifetimeDiscountRate: null,
                  lifetimePremiumPackage: _lifetimePackage,
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// 表示中の、取り消した理由を聞くシートを返す
    PurchaseCancelSurveySheet surveySheet(WidgetTester tester) =>
        tester.widget(find.byType(PurchaseCancelSurveySheet));

    testWidgets('月額の購入を取り消した時は、年額を案内するシートを出す', (tester) async {
      await pumpPurchaseButtons(tester, purchase: _FakePurchase(result: false));
      tester
          .widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton))
          .onTap(_monthlyPackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).cancelledPackage, _monthlyPackage);
      expect(surveySheet(tester).suggestedPackage, _annualPackage);
    });

    testWidgets('年額の購入を取り消した時は、月額を案内するシートを出す', (tester) async {
      await pumpPurchaseButtons(tester, purchase: _FakePurchase(result: false));
      tester
          .widget<AnnualPurchaseButton>(find.byType(AnnualPurchaseButton))
          .onTap(_annualPackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).suggestedPackage, _monthlyPackage);
    });

    testWidgets('買い切りの購入を取り消した時は、別のプランを案内しない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: _FakePurchase(result: false));
      tester
          .widget<LifetimePurchaseButton>(find.byType(LifetimePurchaseButton))
          .onTap(_lifetimePackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).suggestedPackage, isNull);
    });

    testWidgets('案内したプランを選んで閉じると、そのプランの購入を始める', (tester) async {
      final purchase = _FakePurchase(result: false);
      await pumpPurchaseButtons(tester, purchase: purchase);
      tester
          .widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton))
          .onTap(_monthlyPackage);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(PurchaseCancelSurveySheet)))
          .pop(_annualPackage);
      await tester.pumpAndSettle();

      expect(purchase.purchasedPackages, [_monthlyPackage, _annualPackage]);
      // 2 回目の取り消しではもう聞かない
      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });

    testWidgets('取り消し以外で購入に失敗した時は、理由を聞くシートを出さない', (tester) async {
      await pumpPurchaseButtons(tester,
          purchase:
              _FakePurchase(result: const FormatException('store error')));
      tester
          .widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton))
          .onTap(_monthlyPackage);
      await tester.pumpAndSettle();

      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });
  });
}
