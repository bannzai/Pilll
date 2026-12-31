// ブラウザを開かずに確かめるため、url_launcher が内部で使う platform interface を差し替える
// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/inquiry/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../helper/fake.dart';
import '../../helper/purchase.dart';

/// ブラウザを開かずに、開こうとした URL を記録する Fake
class _FakeURLLauncher extends UrlLauncherPlatform {
  _FakeURLLauncher({required this.canOpen});

  /// URL を開けたか
  final bool canOpen;

  /// 開こうとした URL (開こうとした順)
  final launchedURLs = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launchedURLs.add(url);
    return canOpen;
  }
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#UnsubscribeSurveySheet', () {
    testWidgets('最初は理由の選択肢をすべて出し、自由入力と案内は出さない', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: UnsubscribeSurveySheet(productIdentifier: 'annual_id'))));

      expect(find.text(L.unsubscribeSurveyTitle), findsOneWidget);
      expect(find.byType(AppOutlinedButton), findsNWidgets(UnsubscribeReason.values.length));
      expect(find.byType(UnsubscribeSurveyGuidance), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('理由を選んだ後は、その理由に合わせた案内と管理画面を開くボタンを出す', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: UnsubscribeSurveySheet(productIdentifier: 'annual_id'))));
      tester.widget<AppOutlinedButton>(find.widgetWithText(AppOutlinedButton, UnsubscribeReason.freeIsEnough.label)).onPressed!();
      await tester.pump();

      expect(find.byType(UnsubscribeReasonList), findsNothing);
      expect(find.text(L.unsubscribeSurveyGuidanceFreeIsEnough), findsOneWidget);
      expect(find.text(L.unsubscribeSurveyOpenManagement), findsOneWidget);
      expect(find.text(L.contactUs), findsNothing);
      final event = (analytics as FakeAnalytics).loggedEvents.single;
      expect(event.name, 'unsubscribe_survey_reason_selected');
      expect(event.parameters, {'reason': 'free_is_enough', 'product_identifier': 'annual_id'});
    });
  });

  group('#UnsubscribeSurveyGuidance', () {
    testWidgets('使いにくい所や不具合があった人には、お問い合わせと管理画面を開くボタンを出す', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: UnsubscribeSurveyGuidance(productIdentifier: 'annual_id', reason: UnsubscribeReason.trouble)),
        ),
      );

      expect(find.text(L.unsubscribeSurveyGuidanceTrouble), findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, L.contactUs), findsOneWidget);
      expect(find.widgetWithText(AppOutlinedButton, L.unsubscribeSurveyOpenManagement), findsOneWidget);
    });

    testWidgets('お問い合わせのボタンは、シートと置き換えてお問い合わせの画面を開き、記録する', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (builderContext) {
              context = builderContext;
              return const Scaffold();
            },
          ),
        ),
      );
      showUnsubscribeSurveySheet(context, productIdentifier: 'annual_id');
      await tester.pumpAndSettle();
      tester.widget<AppOutlinedButton>(find.widgetWithText(AppOutlinedButton, UnsubscribeReason.trouble.label)).onPressed!();
      await tester.pumpAndSettle();
      await tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, L.contactUs)).onPressed!();
      await tester.pumpAndSettle();

      expect(find.byType(InquiryPage), findsOneWidget);
      final event = (analytics as FakeAnalytics).loggedEvents.last;
      expect(event.name, 'unsubscribe_survey_inquiry_pressed');
      expect(event.parameters, {'product_identifier': 'annual_id'});

      Navigator.of(tester.element(find.byType(InquiryPage))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(InquiryPage), findsNothing);
      expect(find.byType(UnsubscribeSurveySheet), findsNothing);
    });

    testWidgets('管理画面を開くボタンは、契約したストアの定期購入の管理画面を開いて記録する', (tester) async {
      mockPurchasesMethodChannel(() async => customerInfoJSON(entitlements: {}, managementURL: 'https://example.com/management'));
      final urlLauncher = _FakeURLLauncher(canOpen: true);
      final originalURLLauncher = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = urlLauncher;
      addTearDown(() => UrlLauncherPlatform.instance = originalURLLauncher);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: UnsubscribeSurveyGuidance(productIdentifier: 'annual_id', reason: UnsubscribeReason.price)),
        ),
      );
      await tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed!();

      expect(urlLauncher.launchedURLs, ['https://example.com/management']);
      final event = (analytics as FakeAnalytics).loggedEvents.single;
      expect(event.name, 'unsubscribe_survey_manage_pressed');
      expect(event.parameters, {'reason': 'price', 'product_identifier': 'annual_id'});
    });

    testWidgets('使いにくい所や不具合があった人に出す管理画面のボタンも、定期購入の管理画面を開いて記録する', (tester) async {
      mockPurchasesMethodChannel(() async => customerInfoJSON(entitlements: {}, managementURL: 'https://example.com/management'));
      final urlLauncher = _FakeURLLauncher(canOpen: true);
      final originalURLLauncher = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = urlLauncher;
      addTearDown(() => UrlLauncherPlatform.instance = originalURLLauncher);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: UnsubscribeSurveyGuidance(productIdentifier: 'annual_id', reason: UnsubscribeReason.trouble)),
        ),
      );
      await tester.widget<AppOutlinedButton>(find.widgetWithText(AppOutlinedButton, L.unsubscribeSurveyOpenManagement)).onPressed!();

      expect(urlLauncher.launchedURLs, ['https://example.com/management']);
      final event = (analytics as FakeAnalytics).loggedEvents.single;
      expect(event.name, 'unsubscribe_survey_manage_pressed');
      expect(event.parameters, {'reason': 'trouble', 'product_identifier': 'annual_id'});
    });

    testWidgets('管理画面の URL を取れない時は、別のストアを開かずにエラーを表示して記録する', (tester) async {
      mockPurchasesMethodChannel(() async => throw PlatformException(code: 'network'));
      final urlLauncher = _FakeURLLauncher(canOpen: true);
      final originalURLLauncher = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = urlLauncher;
      addTearDown(() => UrlLauncherPlatform.instance = originalURLLauncher);
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: UnsubscribeSurveyGuidance(productIdentifier: 'annual_id', reason: UnsubscribeReason.price)),
        ),
      );
      await tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed!();
      await tester.pump();

      expect(urlLauncher.launchedURLs, isEmpty);
      expect(find.byType(ErrorAlert), findsOneWidget);
      expect(fakeErrorLogger.recordedErrors, [isA<PlatformException>()]);
    });

    testWidgets('管理画面を開けなかった時は、エラーを表示して記録する', (tester) async {
      mockPurchasesMethodChannel(() async => customerInfoJSON(entitlements: {}, managementURL: 'https://example.com/management'));
      final originalURLLauncher = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = _FakeURLLauncher(canOpen: false);
      addTearDown(() => UrlLauncherPlatform.instance = originalURLLauncher);
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: UnsubscribeSurveyGuidance(productIdentifier: 'annual_id', reason: UnsubscribeReason.price)),
        ),
      );
      await tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed!();
      await tester.pump();

      expect(find.byType(ErrorAlert), findsOneWidget);
      expect(fakeErrorLogger.recordedErrors, [isA<Exception>()]);
    });
  });
}
