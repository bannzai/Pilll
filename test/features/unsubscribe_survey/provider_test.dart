import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/unsubscribe_survey/provider.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/platform/platform.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/mock.mocks.dart';
import '../../helper/purchase.dart';

/// 自動更新の停止を検知した日時
const _unsubscribeDetectedAt = '2026-12-20T00:00:00Z';

/// 既定では、自動更新を止めて期限が残っている契約を返す
EntitlementInfo _entitlementInfo({
  bool isActive = true,
  String? expirationDate = '2026-12-31T00:00:00Z',
  String? unsubscribeDetectedAt = _unsubscribeDetectedAt,
  String? billingIssueDetectedAt,
}) =>
    EntitlementInfo(
      'Premium',
      isActive,
      unsubscribeDetectedAt == null,
      '2026-12-01T00:00:00Z',
      '2026-12-01T00:00:00Z',
      'monthly_id',
      false,
      expirationDate: expirationDate,
      unsubscribeDetectedAt: unsubscribeDetectedAt,
      billingIssueDetectedAt: billingIssueDetectedAt,
    );

void main() {
  group('#isUnsubscribedBeforeExpiration', () {
    final now = DateTime.utc(2026, 12, 25);

    test('自動更新を止めて期限が残っている時は true', () {
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(), now: now), isTrue);
    });

    test('自動更新を止めていない時は false', () {
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(unsubscribeDetectedAt: null), now: now), isFalse);
    });

    test('期限の 1 秒前は true、期限ちょうどと 1 秒後は false', () {
      final expirationDate = DateTime.utc(2026, 12, 31);
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(), now: expirationDate.subtract(const Duration(seconds: 1))), isTrue);
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(), now: expirationDate), isFalse);
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(), now: expirationDate.add(const Duration(seconds: 1))), isFalse);
    });

    test('有効でない時は false', () {
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(isActive: false), now: now), isFalse);
    });

    test('期限の無い買い切りは false', () {
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(expirationDate: null), now: now), isFalse);
    });

    test('支払いの失敗で止まっている時は false', () {
      expect(isUnsubscribedBeforeExpiration(entitlementInfo: _entitlementInfo(billingIssueDetectedAt: '2026-12-21T00:00:00Z'), now: now), isFalse);
    });
  });

  group('#unsubscribeSurveyEntitlementInfoProvider', () {
    /// 今日が 2026-12-25 の時の、理由を聞く対象の契約を返す。shownUnsubscribeDetectedAt は既に聞いた停止の日時。
    /// enabled の既定値は、Remote Config に値が無い利用者と同じ、画面を出す設定にしている
    Future<EntitlementInfo?> read({
      required EntitlementInfo? entitlementInfo,
      bool enabled = true,
      String? shownUnsubscribeDetectedAt,
    }) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime.utc(2026, 12, 25));
      final originalTodayRepository = todayRepository;
      todayRepository = mockTodayRepository;
      addTearDown(() => todayRepository = originalTodayRepository);
      SharedPreferences.setMockInitialValues({
        if (shownUnsubscribeDetectedAt != null)
          IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt: DateTime.parse(shownUnsubscribeDetectedAt).millisecondsSinceEpoch,
      });
      final sharedPreferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
          remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter(unsubscribeSurveyEnabled: enabled)),
          premiumEntitlementInfoProvider.overrideWith((_) async => entitlementInfo),
        ],
      );
      addTearDown(container.dispose);
      container.listen(unsubscribeSurveyEntitlementInfoProvider, (_, __) {});
      container.listen(premiumEntitlementInfoProvider, (_, __) {});
      await container.read(premiumEntitlementInfoProvider.future);
      return container.read(unsubscribeSurveyEntitlementInfoProvider);
    }

    test('まだ聞いていない停止は対象になる', () async {
      expect(await read(entitlementInfo: _entitlementInfo()), _entitlementInfo());
    });

    test('同じ停止で既に聞いた時は対象にならない', () async {
      expect(await read(entitlementInfo: _entitlementInfo(), shownUnsubscribeDetectedAt: _unsubscribeDetectedAt), isNull);
    });

    test('再開した後にもう一度止めた時は、再び対象になる', () async {
      expect(await read(entitlementInfo: _entitlementInfo(), shownUnsubscribeDetectedAt: '2026-10-01T00:00:00Z'), isNotNull);
    });

    test('Remote Config で止めている時は対象にならない', () async {
      expect(await read(entitlementInfo: _entitlementInfo(), enabled: false), isNull);
    });

    test('契約はあっても、自動更新を止めていない時は対象にならない', () async {
      expect(await read(entitlementInfo: _entitlementInfo(unsubscribeDetectedAt: null)), isNull);
    });

    test('購入したことが無い時は対象にならない', () async {
      expect(await read(entitlementInfo: null), isNull);
    });
  });

  group('#premiumEntitlementInfoProvider', () {
    test('RevenueCat から契約の状態を取れない時は、エラーを記録して、理由を聞く対象にしない', () async {
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      mockGetCustomerInfo(() async => throw PlatformException(code: 'network'));
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
          remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
        ],
      );
      addTearDown(container.dispose);
      container.listen(unsubscribeSurveyEntitlementInfoProvider, (_, __) {});

      await expectLater(container.read(premiumEntitlementInfoProvider.future), throwsA(isA<PlatformException>()));
      expect(fakeErrorLogger.recordedErrors, [isA<PlatformException>()]);
      expect(container.read(unsubscribeSurveyEntitlementInfoProvider), isNull);
    });

    /// RevenueCat が [entitlements] を返す時の、Premium の契約を返す
    Future<EntitlementInfo?> readPremium({required Map<String, dynamic> entitlements}) {
      mockGetCustomerInfo(() async => customerInfoJSON(entitlements: entitlements, managementURL: null));
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(premiumEntitlementInfoProvider, (_, __) {});
      return container.read(premiumEntitlementInfoProvider.future);
    }

    /// platform channel が返す、商品 ID が [productIdentifier] の契約
    Map<String, dynamic> entitlementInfoJSON({required String productIdentifier}) => {
          'identifier': 'entitlement',
          'isActive': true,
          'willRenew': false,
          'latestPurchaseDate': '2026-12-01T00:00:00Z',
          'originalPurchaseDate': '2026-12-01T00:00:00Z',
          'productIdentifier': productIdentifier,
          'isSandbox': false,
          'ownershipType': 'PURCHASED',
          'store': 'APP_STORE',
          'periodType': 'NORMAL',
          'verification': 'NOT_REQUESTED',
        };

    test('複数の契約がある時は、Premium の契約を返す', () async {
      expect(
        (await readPremium(entitlements: {
          'other': entitlementInfoJSON(productIdentifier: 'other_id'),
          premiumEntitlements: entitlementInfoJSON(productIdentifier: 'monthly_id'),
        }))
            ?.productIdentifier,
        'monthly_id',
      );
    });

    test('購入したことが無い時は null を返す', () async {
      expect(await readPremium(entitlements: {}), isNull);
    });
  });

  group('#fetchSubscriptionManagementURL', () {
    test('契約したストアの管理画面の URL を返す', () async {
      mockGetCustomerInfo(() async => customerInfoJSON(entitlements: {}, managementURL: 'https://example.com/other-store'));
      expect(await fetchSubscriptionManagementURL(), 'https://example.com/other-store');
    });

    test('RevenueCat が URL を返さない時は、今の端末のストアの管理画面の URL を返す', () async {
      mockGetCustomerInfo(() async => customerInfoJSON(entitlements: {}, managementURL: null));
      expect(await fetchSubscriptionManagementURL(), subscriptionManagementURL);
    });

    test('契約の状態を取れない時は、エラーを記録して、今の端末のストアの管理画面の URL を返す', () async {
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      mockGetCustomerInfo(() async => throw PlatformException(code: 'network'));
      expect(await fetchSubscriptionManagementURL(), subscriptionManagementURL);
      expect(fakeErrorLogger.recordedErrors, [isA<PlatformException>()]);
    });
  });
}
