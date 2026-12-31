import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/sheet/sheet_close_button.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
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
    /// 返した値を false にすると、ボタンのある画面が破棄される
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

    /// 表示中の、取り消した理由を聞くシートを返す
    PurchaseCancelSurveySheet surveySheet(WidgetTester tester) => tester.widget(find.byType(PurchaseCancelSurveySheet));

    testWidgets('月額の購入を取り消した時は、年額を案内するシートを出す', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).cancelledPackage, monthlyPackage);
      expect(surveySheet(tester).suggestedPackage, annualPackage);
    });

    testWidgets('年額の購入を取り消した時は、月額を案内するシートを出す', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false]));
      tester.widget<AnnualPurchaseButton>(find.byType(AnnualPurchaseButton)).onTap(annualPackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).suggestedPackage, monthlyPackage);
    });

    testWidgets('買い切りの購入を取り消した時は、別のプランを案内しない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false]));
      tester.widget<LifetimePurchaseButton>(find.byType(LifetimePurchaseButton)).onTap(lifetimePackage);
      await tester.pumpAndSettle();

      expect(surveySheet(tester).suggestedPackage, isNull);
    });

    /// 記録された、案内からの購入のイベントのパラメータ
    Iterable<Map<String, dynamic>?> suggestedPlanPurchasedParameters() => (analytics as FakeAnalytics)
        .loggedEvents
        .where((event) => event.name == 'purchase_cancel_survey_plan_purchased')
        .map((event) => event.parameters);

    /// 表示中のシートで理由を選び、案内されたプランの購入ボタンを押した時の処理を呼ぶ
    Future<void> purchaseSuggestedPlan(WidgetTester tester) async {
      tester.widget<AppOutlinedButton>(find.byType(AppOutlinedButton).first).onPressed!();
      await tester.pumpAndSettle();
      tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, L.purchaseCancelSurveyPurchaseSuggestedPlan)).onPressed!();
      await tester.pumpAndSettle();
    }

    testWidgets('案内したプランの購入もまた取り消した時は、2 回目は聞かない', (tester) async {
      final purchase = FakePurchase(results: [false, false]);
      await pumpPurchaseButtons(tester, purchase: purchase);
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      await purchaseSuggestedPlan(tester);

      expect(purchase.purchasedPackages, [monthlyPackage, annualPackage]);
      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      expect(suggestedPlanPurchasedParameters(), isEmpty);
    });

    testWidgets('案内したプランの購入ボタンは、押したことをプランと一緒に記録する', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false, false]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      await purchaseSuggestedPlan(tester);

      expect(
        (analytics as FakeAnalytics).loggedEvents.singleWhere((event) => event.name == 'purchase_cancel_survey_plan_pressed').parameters,
        {'paywall_source': PaywallSource.appLaunch.value, 'package_type': 'annual', 'product_identifier': 'annual_id'},
      );
    });

    testWidgets('理由を聞くシートを閉じた時は、案内したプランの購入を始めない', (tester) async {
      final purchase = FakePurchase(results: [false]);
      await pumpPurchaseButtons(tester, purchase: purchase);
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      tester.widget<IconButton>(find.descendant(of: find.byType(SheetCloseButton), matching: find.byType(IconButton))).onPressed!();
      await tester.pumpAndSettle();

      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      expect(purchase.purchasedPackages, [monthlyPackage]);
    });

    testWidgets('案内したプランの購入ボタンを押す前に課金画面が破棄された時は、購入を始めない', (tester) async {
      final purchase = FakePurchase(results: [false]);
      final (:isPaywallShown, isLoading: _) = await pumpPurchaseButtons(tester, purchase: purchase);
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      isPaywallShown.value = false;
      await tester.pumpAndSettle();
      await purchaseSuggestedPlan(tester);

      expect(purchase.purchasedPackages, [monthlyPackage]);
    });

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

    testWidgets('案内したプランの購入の結果が返る前に課金画面が破棄されても、案内からの購入を記録する', (tester) async {
      final purchaseResult = Completer<bool>();
      final (:isPaywallShown, isLoading: _) = await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false, purchaseResult.future]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      await purchaseSuggestedPlan(tester);
      isPaywallShown.value = false;
      await tester.pump();
      purchaseResult.complete(true);
      await tester.pumpAndSettle();

      expect(suggestedPlanPurchasedParameters(), hasLength(1));
      expect(find.byType(PremiumCompleteDialog), findsNothing);
    });

    testWidgets('案内したプランを購入した時は、案内からの購入を記録して完了を表示する', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [false, true]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();
      await purchaseSuggestedPlan(tester);

      expect(suggestedPlanPurchasedParameters(), [
        {'paywall_source': PaywallSource.appLaunch.value, 'package_type': 'annual', 'product_identifier': 'annual_id'},
      ]);
      expect(find.byType(PremiumCompleteDialog), findsOneWidget);
    });

    testWidgets('取り消さずに購入した時は、理由を聞くシートを出さず、案内からの購入としても記録しない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [true]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();

      expect(find.byType(PremiumCompleteDialog), findsOneWidget);
      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      expect(suggestedPlanPurchasedParameters(), isEmpty);
    });

    testWidgets('取り消し以外で購入に失敗した時は、理由を聞くシートを出さない', (tester) async {
      await pumpPurchaseButtons(tester, purchase: FakePurchase(results: [const FormatException('store error')]));
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pumpAndSettle();

      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });
  });
}
