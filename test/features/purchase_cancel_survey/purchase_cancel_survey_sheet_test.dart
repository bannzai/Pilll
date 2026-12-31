import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/purchase.dart';

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#showPurchaseCancelSurveySheet', () {
    /// 購入を取り消した直後に、シートを出す関数を呼んだ状態を作る
    Future<SharedPreferences> showSheet(WidgetTester tester, {required bool enabled, required Map<String, Object> preferences}) async {
      SharedPreferences.setMockInitialValues(preferences);
      final sharedPreferences = await SharedPreferences.getInstance();
      late BuildContext context;
      late WidgetRef ref;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter(purchaseCancelSurveyEnabled: enabled)),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (consumerContext, consumerRef, _) {
                context = consumerContext;
                ref = consumerRef;
                return const Scaffold();
              },
            ),
          ),
        ),
      );
      showPurchaseCancelSurveySheet(
        context,
        ref,
        cancelledPackage: monthlyPackage,
        source: PaywallSource.appLaunch,
      );
      await tester.pumpAndSettle();
      return sharedPreferences;
    }

    testWidgets('まだ出していない端末では、シートを出して表示済みを保存する', (tester) async {
      expect((await showSheet(tester, enabled: true, preferences: {})).getBool(BoolKey.purchaseCancelSurveyShown), isTrue);
      expect(find.byType(PurchaseCancelSurveySheet), findsOneWidget);
      final event = (analytics as FakeAnalytics).loggedEvents.single;
      expect(event.name, 'purchase_cancel_survey_viewed');
      expect(event.parameters, {'paywall_source': PaywallSource.appLaunch.value, 'package_type': 'monthly', 'product_identifier': 'monthly_id'});
    });

    testWidgets('表示済みの端末では、シートを出さない', (tester) async {
      await showSheet(tester, enabled: true, preferences: {BoolKey.purchaseCancelSurveyShown: true});

      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
      expect((analytics as FakeAnalytics).loggedEvents, isEmpty);
    });

    testWidgets('Remote Config で止めている時は、シートを出さず表示済みも保存しない', (tester) async {
      expect((await showSheet(tester, enabled: false, preferences: {})).getBool(BoolKey.purchaseCancelSurveyShown), isNull);
      expect(find.byType(PurchaseCancelSurveySheet), findsNothing);
    });
  });

  group('#PurchaseCancelSurveySheet', () {
    testWidgets('月額プランを取り消した時は、最初に理由の選択肢をすべて出す', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PurchaseCancelSurveySheet(
              cancelledPackage: monthlyPackage,
              source: PaywallSource.appLaunch,
            ),
          ),
        ),
      );

      expect(find.text(L.purchaseCancelSurveyTitle), findsOneWidget);
      expect(find.byType(AppOutlinedButton), findsNWidgets(PurchaseCancelReason.values.length));
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('買い切りを取り消した時は、自動更新や解約の不安の選択肢だけを出さない', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PurchaseCancelSurveySheet(
              cancelledPackage: lifetimePackage,
              source: PaywallSource.appLaunch,
            ),
          ),
        ),
      );

      expect(find.text(PurchaseCancelReason.renewal.label), findsNothing);
      expect(find.byType(AppOutlinedButton), findsNWidgets(PurchaseCancelReason.values.length - 1));
    });

    /// 価格を理由にする選択肢 (PurchaseCancelReason.price)を押した時の処理を呼び、選んだ後の状態にする
    Future<void> pumpReasonSelected(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PurchaseCancelSurveySheet(
              cancelledPackage: monthlyPackage,
              source: PaywallSource.appLaunch,
            ),
          ),
        ),
      );
      tester.widget<AppOutlinedButton>(find.widgetWithText(AppOutlinedButton, PurchaseCancelReason.price.label)).onPressed!();
      await tester.pump();
    }

    testWidgets('理由を選んだ後は、理由を記録してお礼だけを出す', (tester) async {
      await pumpReasonSelected(tester);

      expect(find.byType(PurchaseCancelSurveyThanks), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(PurchaseCancelReasonList), findsNothing);
      final event = (analytics as FakeAnalytics).loggedEvents.single;
      expect(event.name, 'purchase_cancel_survey_reason_selected');
      expect(event.parameters, {
        'reason': 'price',
        'paywall_source': PaywallSource.appLaunch.value,
        'package_type': 'monthly',
        'product_identifier': 'monthly_id',
      });
    });
  });
}
