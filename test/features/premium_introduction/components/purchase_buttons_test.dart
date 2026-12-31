import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/lifetime_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/purchase_buttons.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_complete_dialog.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/purchase.dart';

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#PurchaseButtons', () {
    /// 月額・年額・買い切りを売る課金画面のボタンを、まだ理由を聞いていない端末で表示する。
    /// 返す isPaywallShown を false にすると、ボタンのある画面が破棄される。isLoading は課金画面の読み込み中の状態
    Future<({ValueNotifier<bool> isPaywallShown, ValueNotifier<bool> isLoading})> pumpPurchaseButtons(WidgetTester tester,
        {required FakePurchase purchase}) async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final isLoading = ValueNotifier(false);
      addTearDown(isLoading.dispose);
      final isPaywallShown = ValueNotifier(true);
      addTearDown(isPaywallShown.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
            purchaseProvider.overrideWithValue(purchase),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder(
                  valueListenable: isPaywallShown,
                  builder: (_, isShown, __) => isShown
                      ? SingleChildScrollView(
                          child: PurchaseButtons(
                            source: PaywallSource.appLaunch,
                            offeringType: OfferingType.premium,
                            monthlyPackage: monthlyPackage,
                            annualPackage: annualPackage,
                            lifetimePackage: lifetimePackage,
                            monthlyPremiumPackage: monthlyPackage,
                            isLoading: isLoading,
                            lifetimeDiscountRate: null,
                            lifetimePremiumPackage: lifetimePackage,
                          ),
                        )
                      : const SizedBox()),
            ),
          ),
        ),
      );
      return (isPaywallShown: isPaywallShown, isLoading: isLoading);
    }

    for (final (cancelledPackage, tapPurchaseButton) in [
      (monthlyPackage, (WidgetTester tester) => tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage)),
      (annualPackage, (WidgetTester tester) => tester.widget<AnnualPurchaseButton>(find.byType(AnnualPurchaseButton)).onTap(annualPackage)),
      (lifetimePackage, (WidgetTester tester) => tester.widget<LifetimePurchaseButton>(find.byType(LifetimePurchaseButton)).onTap(lifetimePackage)),
    ]) {
      testWidgets('${cancelledPackage.packageType.name} の購入を取り消した時は、そのプランを取り消した理由を聞く', (tester) async {
        final purchase = FakePurchase(results: [false]);
        await pumpPurchaseButtons(tester, purchase: purchase);
        tapPurchaseButton(tester);
        await tester.pumpAndSettle();

        expect(tester.widget<PurchaseCancelSurveySheet>(find.byType(PurchaseCancelSurveySheet)).cancelledPackage, cancelledPackage);
        expect(purchase.purchasedPackages, [cancelledPackage]);
      });
    }

    testWidgets('購入の結果が返る前に課金画面が破棄された時は、完了も理由を聞くシートも出さない', (tester) async {
      for (final isPurchased in [true, false]) {
        final purchaseResult = Completer<bool>();
        final (:isPaywallShown, isLoading: _) = await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [purchaseResult.future]));
        tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
        await tester.pump();
        isPaywallShown.value = false;
        await tester.pump();
        purchaseResult.complete(isPurchased);
        await tester.pumpAndSettle();

        expect(find.byType(PremiumCompleteDialog), findsNothing);
        expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('購入の結果が返る前に購入ボタンだけが消えても、課金画面の読み込み中の表示を戻す', (tester) async {
      final purchaseResult = Completer<bool>();
      final (:isPaywallShown, :isLoading) = await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [purchaseResult.future]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pump();
      expect(isLoading.value, isTrue);
      isPaywallShown.value = false;
      await tester.pump();
      purchaseResult.complete(true);
      await tester.pumpAndSettle();

      expect(isLoading.value, isFalse);
    });

    testWidgets('取り消さずに購入した時は、理由を聞くシートを出さない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [true]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();

      expect(find.byType(PremiumCompleteDialog), findsOneWidget);
      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });

    testWidgets('取り消し以外で購入に失敗した時は、理由を聞くシートを出さない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [const FormatException('store error')]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();

      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });
  });
}
