import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/root/resolver/show_paywall_on_app_launch.dart';
import 'package:pilll/features/root/resolver/show_unsubscribe_survey_on_app_launch.dart';
import 'package:pilll/features/unsubscribe_survey/provider.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';

/// 自動更新を止めて期限が残っている契約
const _entitlementInfo = EntitlementInfo(
  'Premium',
  true,
  false,
  '2026-12-01T00:00:00Z',
  '2026-12-01T00:00:00Z',
  'monthly_id',
  false,
  expirationDate: '2026-12-31T00:00:00Z',
  unsubscribeDetectedAt: '2026-12-20T00:00:00Z',
);

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#ShowUnsubscribeSurveyOnAppLaunch', () {
    /// アプリを開いた状態にし、表示済みの記録を確かめるための SharedPreferences を返す。
    /// 真偽値の引数の既定値は、ほかの画面が何も出ていない、いちばん多い起動の状態にしている
    Future<SharedPreferences> pumpResolver(
      WidgetTester tester, {
      required EntitlementInfo? entitlementInfo,
      bool shownPaywallOnThisAppLaunch = false,
      // Home が先に別のダイアログを開いた起動にする
      bool isOtherDialogShown = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final surveyTarget = StateProvider<EntitlementInfo?>(
          (_) => isOtherDialogShown ? null : entitlementInfo);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            unsubscribeSurveyEntitlementInfoProvider
                .overrideWith((ref) => ref.watch(surveyTarget)),
            shownPaywallOnThisAppLaunchProvider
                .overrideWith((_) => shownPaywallOnThisAppLaunch),
          ],
          child: MaterialApp(
            home: ShowUnsubscribeSurveyOnAppLaunch(
                builder: (_) => const Scaffold(body: Text('home'))),
          ),
        ),
      );
      if (isOtherDialogShown) {
        final context = tester.element(find.text('home'));
        showDialog(
            context: context,
            builder: (_) => const AlertDialog(title: Text('other dialog')));
        await tester.pumpAndSettle();
        ProviderScope.containerOf(context).read(surveyTarget.notifier).state =
            entitlementInfo;
      }
      await tester.pumpAndSettle();
      return sharedPreferences;
    }

    testWidgets('対象の時は、シートを出してその停止を表示済みにする', (tester) async {
      final sharedPreferences =
          await pumpResolver(tester, entitlementInfo: _entitlementInfo);

      expect(find.byType(UnsubscribeSurveySheet), findsOneWidget);
      expect(find.text('home'), findsOneWidget);
      // 同じ起動で、ほかの自動表示の画面が後から重ならない
      expect(
          ProviderScope.containerOf(tester.element(find.text('home')))
              .read(shownPaywallOnThisAppLaunchProvider),
          isTrue);
      expect(
          sharedPreferences
              .getInt(IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt),
          DateTime.utc(2026, 12, 20).millisecondsSinceEpoch);
    });

    testWidgets('対象でない時は、シートを出さない', (tester) async {
      await pumpResolver(tester, entitlementInfo: null);

      expect(find.byType(UnsubscribeSurveySheet), findsNothing);
    });

    testWidgets('同じ起動で課金画面などを出した時は、シートを出さず次の起動に回す', (tester) async {
      expect(
          (await pumpResolver(tester,
                  entitlementInfo: _entitlementInfo,
                  shownPaywallOnThisAppLaunch: true))
              .getInt(IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt),
          isNull);
      expect(find.byType(UnsubscribeSurveySheet), findsNothing);
    });

    testWidgets('別のダイアログが開いている時は、重ねずに次の起動に回す', (tester) async {
      expect(
          (await pumpResolver(tester,
                  entitlementInfo: _entitlementInfo, isOtherDialogShown: true))
              .getInt(IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt),
          isNull);
      expect(find.text('other dialog'), findsOneWidget);
      expect(find.byType(UnsubscribeSurveySheet), findsNothing);
    });
  });
}
