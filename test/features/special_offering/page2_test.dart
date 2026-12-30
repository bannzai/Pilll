import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_complete_dialog.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/features/special_offering/page2.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/purchase.dart';

void main() {
  group('#SpecialOfferingPageBody', () {
    /// 月額の特別案内の画面で、購入の結果が [result] になる購入ボタンの処理を呼ぶ
    Future<void> purchaseWithResult(WidgetTester tester, {required Object result}) async {
      analytics = FakeAnalytics();
      // iPhone 17 の論理解像度
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final specialOfferingIsClosed = ValueNotifier(false);
      addTearDown(specialOfferingIsClosed.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
            purchaseProvider.overrideWithValue(FakePurchase(results: [result])),
            monthlyPremiumPackageProvider.overrideWith((_) => monthlyPackage),
            monthlySpecialOfferingPackageProvider.overrideWith((_) => monthlyPackage),
          ],
          child: MaterialApp(
            home: Material(
              child: SpecialOfferingPageBody(
                user: const User(),
                specialOfferingIsClosed2: specialOfferingIsClosed,
                source: PaywallSource.appLaunch,
              ),
            ),
          ),
        ),
      );
      tester.widget<MonthlyPurchaseButton>(find.byType(MonthlyPurchaseButton)).onTap(monthlyPackage);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('取り消した時は、別のプランを案内せずに理由だけを聞く', (tester) async {
      await purchaseWithResult(tester, result: false);

      final sheet = tester.widget<PurchaseCancelSurveySheet>(find.byType(PurchaseCancelSurveySheet));
      expect(sheet.cancelledPackage, monthlyPackage);
      expect(sheet.suggestedPackage, isNull);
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
}
