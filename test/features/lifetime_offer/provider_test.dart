import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/mock.mocks.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('#isMonthly300OfferProvider', () {
    Future<bool> readIsMonthly300Offer(
        {required int usageDays,
        required bool isPremium,
        bool hasMonthlyPackage = true,
        FutureOr<bool> hasPurchasedAnyProduct = false}) async {
      final container = ProviderContainer(
        overrides: [
          userProvider
              .overrideWith((ref) => Stream.value(User(isPremium: isPremium))),
          lifetimeOfferUsageDaysProvider.overrideWith((ref) => usageDays),
          monthlyDiscountPackageProvider.overrideWith(
              (ref) => hasMonthlyPackage ? FakeRevenueCatPackage() : null),
          hasPurchasedAnyProductProvider
              .overrideWith((ref) => hasPurchasedAnyProduct),
          lifetimeOfferEntitlementExpirationDateProvider
              .overrideWith((ref) => Future.value(null)),
        ],
      );
      addTearDown(container.dispose);
      await container.read(userProvider.future);
      await container
          .read(lifetimeOfferEntitlementExpirationDateProvider.future);
      await container.read(hasPurchasedAnyProductProvider.future);
      return container.read(isMonthly300OfferProvider)!;
    }

    test('無料ユーザーは利用1095日から月額300円プランを優先する', () async {
      expect(await readIsMonthly300Offer(usageDays: 1094, isPremium: false),
          isFalse);
      expect(await readIsMonthly300Offer(usageDays: 1095, isPremium: false),
          isTrue);
    });

    test('3年以上でもプレミアムユーザーには買い切りプランを提示する', () async {
      expect(await readIsMonthly300Offer(usageDays: 1095, isPremium: true),
          isFalse);
    });

    test('3年以上でも購入履歴がある無料ユーザーには買い切りプランを提示する', () async {
      expect(
          await readIsMonthly300Offer(
              usageDays: 1095, isPremium: false, hasPurchasedAnyProduct: true),
          isFalse);
    });

    test('購入履歴の取得中はオファープランを確定しない', () async {
      final container = ProviderContainer(
        overrides: [
          userProvider.overrideWith(
              (ref) => Stream.value(const User(isPremium: false))),
          lifetimeOfferUsageDaysProvider.overrideWith((ref) => 1095),
          monthlyDiscountPackageProvider
              .overrideWith((ref) => FakeRevenueCatPackage()),
          hasPurchasedAnyProductProvider
              .overrideWith((ref) => Completer<bool>().future),
          lifetimeOfferEntitlementExpirationDateProvider
              .overrideWith((ref) => Future.value(null)),
        ],
      );
      addTearDown(container.dispose);
      await container.read(userProvider.future);
      await container
          .read(lifetimeOfferEntitlementExpirationDateProvider.future);

      expect(container.read(isMonthly300OfferProvider), isNull);
    });

    test('月額300円Packageを取得できない場合は買い切りプランへフォールバックする', () async {
      expect(
          await readIsMonthly300Offer(
              usageDays: 1095, isPremium: false, hasMonthlyPackage: false),
          isFalse);
    });
  });

  group('#shouldShowLifetimeOfferProvider', () {
    group('利用日数の境界値（既定 335 < n < 355 の排他境界）', () {
      // 表示条件のうち利用日数以外はすべて満たした状態で判定結果を返す
      Future<bool> readShouldShowLifetimeOffer({required int usageDays}) async {
        final mockTodayRepository = MockTodayService();
        when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
        todayRepository = mockTodayRepository;

        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(
                RemoteConfigParameter(lifetimeOfferEnabled: true)),
            isLifetimePurchasedProvider
                .overrideWith((ref) => Future.value(false)),
            lifetimeDiscountPackageProvider
                .overrideWith((ref) => FakeRevenueCatPackage()),
            lifetimeOfferEntitlementExpirationDateProvider
                .overrideWith((ref) => Future.value(null)),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  fakeCreationTime:
                      DateTime(2026, 7, 3).subtract(Duration(days: usageDays)),
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final subscription =
            container.listen(shouldShowLifetimeOfferProvider, (_, __) {});
        await container.read(isLifetimePurchasedProvider.future);
        await container.read(firebaseUserStateProvider.future);
        await container
            .read(lifetimeOfferEntitlementExpirationDateProvider.future);
        return subscription.read();
      }

      test('利用日数が335日（開始境界と同値）の場合は表示されない', () async {
        expect(await readShouldShowLifetimeOffer(usageDays: 335), isFalse);
      });

      test('利用日数が336日（開始境界+1）の場合は表示される', () async {
        expect(await readShouldShowLifetimeOffer(usageDays: 336), isTrue);
      });

      test('利用日数が354日（終了境界-1）の場合は表示される', () async {
        expect(await readShouldShowLifetimeOffer(usageDays: 354), isTrue);
      });

      test('利用日数が355日（終了境界と同値）の場合は表示されない', () async {
        expect(await readShouldShowLifetimeOffer(usageDays: 355), isFalse);
      });

      group('2年目以降（365日周期で毎年同じ時期に表示される）', () {
        test('利用日数が700日（2年目の開始境界と同値: 700 % 365 = 335）の場合は表示されない', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 700), isFalse);
        });

        test('利用日数が701日（2年目の開始境界+1: 701 % 365 = 336）の場合は表示される', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 701), isTrue);
        });

        test('利用日数が719日（2年目の終了境界-1: 719 % 365 = 354）の場合は表示される', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 719), isTrue);
        });

        test('利用日数が720日（2年目の終了境界と同値: 720 % 365 = 355）の場合は表示されない', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 720), isFalse);
        });

        test('利用日数が1066日（3年目: 1066 % 365 = 336）の場合は表示される', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 1066), isTrue);
        });

        test('利用日数が400日（2年目だが周期内の日数が範囲外: 400 % 365 = 35）の場合は表示されない', () async {
          expect(await readShouldShowLifetimeOffer(usageDays: 400), isFalse);
        });
      });
    });

    group('利用日数以外の表示条件', () {
      // 表示対象の利用日数（340日）で、利用日数以外の条件を1つずつ崩して検証する
      Future<bool> readShouldShowLifetimeOffer({
        RemoteConfigParameter? remoteConfigParameter,
        FutureOr<bool>? isLifetimePurchased = false,
        bool isLifetimePurchasedThrows = false,
        bool hasLifetimeDiscountPackage = true,
        bool hasUserCreationTime = true,
      }) async {
        final mockTodayRepository = MockTodayService();
        when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
        todayRepository = mockTodayRepository;

        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider.overrideWithValue(
                remoteConfigParameter ??
                    RemoteConfigParameter(lifetimeOfferEnabled: true)),
            isLifetimePurchasedProvider.overrideWith((ref) =>
                isLifetimePurchasedThrows
                    ? throw Exception('failed to fetch customer info')
                    : isLifetimePurchased!),
            lifetimeDiscountPackageProvider.overrideWith((ref) =>
                hasLifetimeDiscountPackage ? FakeRevenueCatPackage() : null),
            lifetimeOfferEntitlementExpirationDateProvider
                .overrideWith((ref) => Future.value(null)),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  fakeCreationTime: hasUserCreationTime
                      ? DateTime(2026, 7, 3).subtract(const Duration(days: 340))
                      : null,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final subscription =
            container.listen(shouldShowLifetimeOfferProvider, (_, __) {});
        await container.read(firebaseUserStateProvider.future);
        await container
            .read(lifetimeOfferEntitlementExpirationDateProvider.future);
        return subscription.read();
      }

      test('すべての条件を満たす場合は表示される', () async {
        expect(
            await readShouldShowLifetimeOffer(
                isLifetimePurchased: Future.value(false)),
            isTrue);
      });

      test('Remote ConfigのlifetimeOfferEnabledがfalseの場合は表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
              remoteConfigParameter: RemoteConfigParameter()),
          isFalse,
        );
      });

      test('買い切り購入済みの場合は表示されない', () async {
        expect(
            await readShouldShowLifetimeOffer(
                isLifetimePurchased: Future.value(true)),
            isFalse);
      });

      test('買い切り購入状態のロード中は表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
              isLifetimePurchased: Completer<bool>().future),
          isFalse,
        );
      });

      test('買い切り購入状態の取得がエラーの場合は表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(isLifetimePurchasedThrows: true),
          isFalse,
        );
      });

      test('Discount offeringのlifetime packageが取得できない場合（Android相当）は表示されない',
          () async {
        expect(
            await readShouldShowLifetimeOffer(
                hasLifetimeDiscountPackage: false),
            isFalse);
      });

      test('FirebaseAuthのcreationTimeが取得できない場合は表示されない', () async {
        expect(await readShouldShowLifetimeOffer(hasUserCreationTime: false),
            isFalse);
      });
    });

    group('表示期限', () {
      // 表示期限以外の表示条件をすべて満たした状態で、初回表示時刻と現在時刻(tick)を操作して判定結果を返す。
      // firstDisplayedDateTimeは firstDisplayedCycle の周期番号付きキーに保存する
      Future<bool> readShouldShowLifetimeOffer({
        required String? firstDisplayedDateTime,
        required DateTime tick,
        int firstDisplayedCycle = 0,
        // 周期0の通常のオファーの表示期間（既定 335 < n < 355）の内から選ぶ
        int usageDays = 340,
        int lifetimeOfferDurationHours =
            RemoteConfigParameterDefaultValues.lifetimeOfferDurationHours,
      }) async {
        final mockTodayRepository = MockTodayService();
        when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
        todayRepository = mockTodayRepository;

        SharedPreferences.setMockInitialValues({
          if (firstDisplayedDateTime != null)
            lifetimeOfferFirstDisplayedDateTimeKey(cycle: firstDisplayedCycle):
                firstDisplayedDateTime,
        });
        final sharedPreferences = await SharedPreferences.getInstance();

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            tickProvider.overrideWith(() => FakeTick(fakeDateTime: tick)),
            remoteConfigParameterProvider.overrideWithValue(
              RemoteConfigParameter(
                lifetimeOfferEnabled: true,
                lifetimeOfferDurationHours: lifetimeOfferDurationHours,
              ),
            ),
            isLifetimePurchasedProvider
                .overrideWith((ref) => Future.value(false)),
            lifetimeDiscountPackageProvider
                .overrideWith((ref) => FakeRevenueCatPackage()),
            lifetimeOfferEntitlementExpirationDateProvider
                .overrideWith((ref) => Future.value(null)),
            firebaseUserStateProvider.overrideWith(
              (ref) => Stream.value(
                FakeFirebaseAuthUser(
                  fakeCreationTime:
                      DateTime(2026, 7, 3).subtract(Duration(days: usageDays)),
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final subscription =
            container.listen(shouldShowLifetimeOfferProvider, (_, __) {});
        await container.read(isLifetimePurchasedProvider.future);
        await container.read(firebaseUserStateProvider.future);
        await container
            .read(lifetimeOfferEntitlementExpirationDateProvider.future);
        return subscription.read();
      }

      test('初回表示前（初回表示時刻が未セット）の場合は表示される', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime: null,
            tick: DateTime(2026, 7, 3, 9, 0, 0),
          ),
          isTrue,
        );
      });

      test('初回表示から24時間ちょうど（期限と同時刻）の場合は表示される', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
            tick: DateTime(2026, 7, 3, 9, 0, 0),
          ),
          isTrue,
        );
      });

      test('初回表示から24時間+1秒の場合は表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
            tick: DateTime(2026, 7, 3, 9, 0, 1),
          ),
          isFalse,
        );
      });

      test('Remote Configで表示期間を48時間にした場合は24時間経過後も表示される', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2026, 7, 1, 9, 0, 0).toIso8601String(),
            tick: DateTime(2026, 7, 2, 9, 0, 1),
            lifetimeOfferDurationHours: 48,
          ),
          isTrue,
        );
      });

      test('Remote Configで表示期間を48時間にした場合は48時間+1秒で表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2026, 7, 1, 9, 0, 0).toIso8601String(),
            tick: DateTime(2026, 7, 3, 9, 0, 1),
            lifetimeOfferDurationHours: 48,
          ),
          isFalse,
        );
      });

      test('前周期（1年目）の初回表示時刻は今周期（2年目）の表示期限に影響しない', () async {
        // 1年目のキー(_0)に期限切れの初回表示時刻が残っていても、2年目(usageDays: 705 → cycle 1)では未表示扱いになる
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2025, 7, 1, 9, 0, 0).toIso8601String(),
            firstDisplayedCycle: 0,
            usageDays: 705,
            tick: DateTime(2026, 7, 3, 9, 0, 0),
          ),
          isTrue,
        );
      });

      test('今周期（2年目）の初回表示時刻が期限切れの場合は表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
            firstDisplayedDateTime:
                DateTime(2026, 7, 1, 9, 0, 0).toIso8601String(),
            firstDisplayedCycle: 1,
            usageDays: 705,
            tick: DateTime(2026, 7, 3, 9, 0, 0),
          ),
          isFalse,
        );
      });
    });
  });

  group('#lifetimeOfferDeadlineProvider', () {
    // 初回表示時刻（firstDisplayedCycleの周期番号付きキーに保存）とRemote Configの表示期間を操作して表示期限を返す
    Future<DateTime?> readDeadline({
      required String? firstDisplayedDateTime,
      int firstDisplayedCycle = 0,
      // 周期0の通常のオファーの表示期間（既定 335 < n < 355）の内から選ぶ
      int usageDays = 340,
      int lifetimeOfferDurationHours =
          RemoteConfigParameterDefaultValues.lifetimeOfferDurationHours,
    }) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues({
        if (firstDisplayedDateTime != null)
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: firstDisplayedCycle):
              firstDisplayedDateTime,
      });
      final sharedPreferences = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
          remoteConfigParameterProvider.overrideWithValue(
            RemoteConfigParameter(
              lifetimeOfferDurationHours: lifetimeOfferDurationHours,
            ),
          ),
          firebaseUserStateProvider.overrideWith(
            (ref) => Stream.value(
              FakeFirebaseAuthUser(
                fakeCreationTime:
                    DateTime(2026, 7, 3).subtract(Duration(days: usageDays)),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription =
          container.listen(lifetimeOfferDeadlineProvider, (_, __) {});
      await container.read(firebaseUserStateProvider.future);
      return subscription.read();
    }

    test('初回表示時刻が未セットの場合はnullを返す', () async {
      expect(await readDeadline(firstDisplayedDateTime: null), isNull);
    });

    test('初回表示時刻から既定24時間後の期限を返す', () async {
      expect(
        await readDeadline(
          firstDisplayedDateTime:
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
        ),
        DateTime(2026, 7, 3, 9, 0, 0),
      );
    });

    test('Remote Configの表示期間（48時間）に応じた期限を返す', () async {
      expect(
        await readDeadline(
          firstDisplayedDateTime:
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
          lifetimeOfferDurationHours: 48,
        ),
        DateTime(2026, 7, 4, 9, 0, 0),
      );
    });

    test('前周期（1年目）の初回表示時刻は参照せず、今周期（2年目）が未表示ならnullを返す', () async {
      expect(
        await readDeadline(
          firstDisplayedDateTime:
              DateTime(2025, 7, 1, 9, 0, 0).toIso8601String(),
          firstDisplayedCycle: 0,
          usageDays: 705,
        ),
        isNull,
      );
    });

    test('今周期（2年目）の初回表示時刻から期限を返す', () async {
      expect(
        await readDeadline(
          firstDisplayedDateTime:
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
          firstDisplayedCycle: 1,
          usageDays: 705,
        ),
        DateTime(2026, 7, 3, 9, 0, 0),
      );
    });
  });

  group('#lifetimeOfferRemainingDurationProvider', () {
    // 初回表示時刻（周期0のキーに保存）と現在時刻(tick)を操作して残り時間を返す
    Future<Duration> readRemainingDuration({
      required String? firstDisplayedDateTime,
      required DateTime tick,
    }) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues({
        if (firstDisplayedDateTime != null)
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              firstDisplayedDateTime,
      });
      final sharedPreferences = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
          tickProvider.overrideWith(() => FakeTick(fakeDateTime: tick)),
          remoteConfigParameterProvider
              .overrideWithValue(RemoteConfigParameter()),
          firebaseUserStateProvider.overrideWith(
            (ref) => Stream.value(
              FakeFirebaseAuthUser(
                fakeCreationTime:
                    DateTime(2026, 7, 3).subtract(const Duration(days: 340)),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription =
          container.listen(lifetimeOfferRemainingDurationProvider, (_, __) {});
      await container.read(firebaseUserStateProvider.future);
      return subscription.read();
    }

    test('初回表示前（初回表示時刻が未セット）は満額の残り時間を返す', () async {
      expect(
        await readRemainingDuration(
          firstDisplayedDateTime: null,
          tick: DateTime(2026, 7, 3, 9, 0, 0),
        ),
        const Duration(hours: 24),
      );
    });

    test('初回表示済みの場合は期限までの残り時間を返す', () async {
      expect(
        await readRemainingDuration(
          firstDisplayedDateTime:
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
          tick: DateTime(2026, 7, 3, 8, 0, 0),
        ),
        const Duration(hours: 1),
      );
    });

    test('期限を過ぎた場合は負のDurationを返す', () async {
      expect(
        await readRemainingDuration(
          firstDisplayedDateTime:
              DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
          tick: DateTime(2026, 7, 3, 9, 0, 1),
        ),
        const Duration(seconds: -1),
      );
    });
  });

  group('#lifetimeOfferCountdownString', () {
    test('残り時間をHH:MM:SS形式の文字列にする', () {
      expect(
        lifetimeOfferCountdownString(
            const Duration(hours: 23, minutes: 59, seconds: 59)),
        '23:59:59',
      );
    });

    test('24時間ちょうどの場合は24:00:00になる', () {
      expect(
        lifetimeOfferCountdownString(const Duration(hours: 24)),
        '24:00:00',
      );
    });
  });

  group('#lifetimeOfferUsageDaysProvider', () {
    Future<int?> readUsageDays(
        {required DateTime today, required DateTime userCreationTime}) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(today);
      todayRepository = mockTodayRepository;

      final container = ProviderContainer(
        overrides: [
          firebaseUserStateProvider.overrideWith(
            (ref) => Stream.value(
                FakeFirebaseAuthUser(fakeCreationTime: userCreationTime)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(firebaseUserStateProvider.future);
      return container.read(lifetimeOfferUsageDaysProvider);
    }

    test('creationTimeから今日までの経過日数を返す', () async {
      expect(
        await readUsageDays(
            today: DateTime(2026, 7, 3),
            userCreationTime: DateTime(2026, 6, 23)),
        10,
      );
    });

    test('年をまたぐ場合も経過日数を返す', () async {
      expect(
        await readUsageDays(
            today: DateTime(2026, 1, 4),
            userCreationTime: DateTime(2025, 12, 30)),
        5,
      );
    });

    test('うるう年の2月29日をまたぐ場合も経過日数を返す', () async {
      expect(
        await readUsageDays(
            today: DateTime(2024, 3, 1),
            userCreationTime: DateTime(2024, 2, 28)),
        2,
      );
    });

    test('creationTimeに時刻が含まれていても日付単位で計算される', () async {
      expect(
        await readUsageDays(
            today: DateTime(2026, 7, 3),
            userCreationTime: DateTime(2026, 6, 23, 23, 59, 59)),
        10,
      );
    });

    test('FirebaseAuthのユーザーが取得できるまではnullを返す', () async {
      final container = ProviderContainer(
        overrides: [
          firebaseUserStateProvider.overrideWith(
              (ref) => StreamController<FakeFirebaseAuthUser>().stream),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(lifetimeOfferUsageDaysProvider), isNull);
    });
  });
  group('#isLifetimeOfferGrantedProvider', () {
    // 付与の期限（RevenueCatのentitlementのexpirationDate）と現在時刻(tick)を操作して判定結果を返す
    Future<bool> readIsLifetimeOfferGranted(
        {required FutureOr<DateTime?> expirationDate,
        required DateTime tick}) async {
      final container = ProviderContainer(
        overrides: [
          tickProvider.overrideWith(() => FakeTick(fakeDateTime: tick)),
          lifetimeOfferEntitlementExpirationDateProvider
              .overrideWith((ref) => expirationDate),
        ],
      );
      addTearDown(container.dispose);

      final subscription =
          container.listen(isLifetimeOfferGrantedProvider, (_, __) {});
      await Future<void>.delayed(Duration.zero);
      return subscription.read();
    }

    test('付与の期限の1秒前は期限内', () async {
      expect(
          await readIsLifetimeOfferGranted(
              expirationDate: DateTime(2026, 7, 10, 9, 0, 0),
              tick: DateTime(2026, 7, 10, 8, 59, 59)),
          isTrue);
    });

    test('付与の期限と同時刻は期限外', () async {
      expect(
          await readIsLifetimeOfferGranted(
              expirationDate: DateTime(2026, 7, 10, 9, 0, 0),
              tick: DateTime(2026, 7, 10, 9, 0, 0)),
          isFalse);
    });

    test('付与されていない場合は期限外', () async {
      expect(
          await readIsLifetimeOfferGranted(
              expirationDate: null, tick: DateTime(2026, 7, 10, 9, 0, 0)),
          isFalse);
    });

    test('付与の期限の取得中は期限外', () async {
      expect(
          await readIsLifetimeOfferGranted(
              expirationDate: Completer<DateTime?>().future,
              tick: DateTime(2026, 7, 10, 9, 0, 0)),
          isFalse);
    });

    test('付与の期限の取得がエラーの場合は期限外', () async {
      expect(
        await readIsLifetimeOfferGranted(
          expirationDate: Future<DateTime?>.error(
              Exception('failed to fetch customer info')),
          tick: DateTime(2026, 7, 10, 9, 0, 0),
        ),
        isFalse,
      );
    });
  });

  group('運営が付与した買い切りオファー', () {
    // 付与の期限の前後を tick で表す。付与の期限は 2026-07-10 09:00:00
    final grantExpirationDate = DateTime(2026, 7, 10, 9, 0, 0);
    final tickBeforeGrantExpiration = DateTime(2026, 7, 3, 9, 0, 0);
    final tickAfterGrantExpiration = DateTime(2026, 7, 10, 9, 0, 1);
    // 付与が無ければオファーが出ない利用日数。通常のオファーの表示期間（既定 335 < n < 355）の外から選ぶ
    const usageDaysOutsideOfferPeriod = 100;

    // 付与の期限・利用日数・初回表示時刻（周期0のキー）・現在時刻(tick)とその他の表示条件を操作したProviderContainerを返す
    Future<ProviderContainer> makeContainer({
      required DateTime? expirationDate,
      required DateTime tick,
      int usageDays = usageDaysOutsideOfferPeriod,
      String? firstDisplayedDateTime,
      bool lifetimeOfferEnabled = true,
      bool isLifetimePurchased = false,
      bool hasLifetimeDiscountPackage = true,
      bool isPremium = false,
      bool hasPurchasedAnyProduct = false,
      // true なら付与の期限を取得し終わらない状態にする
      bool isExpirationDateLoading = false,
      // true なら付与の期限の取得に失敗した状態にする
      bool isExpirationDateError = false,
    }) async {
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2026, 7, 3));
      todayRepository = mockTodayRepository;

      SharedPreferences.setMockInitialValues({
        if (firstDisplayedDateTime != null)
          lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0):
              firstDisplayedDateTime,
      });
      final sharedPreferences = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
          tickProvider.overrideWith(() => FakeTick(fakeDateTime: tick)),
          remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter(
              lifetimeOfferEnabled: lifetimeOfferEnabled)),
          lifetimeOfferEntitlementExpirationDateProvider
              .overrideWith((ref) => isExpirationDateLoading
                  ? Completer<DateTime?>().future
                  : isExpirationDateError
                      ? Future<DateTime?>.error(Exception('付与の期限の取得に失敗'))
                      : Future.value(expirationDate)),
          isLifetimePurchasedProvider
              .overrideWith((ref) => Future.value(isLifetimePurchased)),
          lifetimeDiscountPackageProvider.overrideWith((ref) =>
              hasLifetimeDiscountPackage ? FakeRevenueCatPackage() : null),
          monthlyDiscountPackageProvider
              .overrideWith((ref) => FakeRevenueCatPackage()),
          userProvider
              .overrideWith((ref) => Stream.value(User(isPremium: isPremium))),
          hasPurchasedAnyProductProvider
              .overrideWith((ref) => Future.value(hasPurchasedAnyProduct)),
          firebaseUserStateProvider.overrideWith(
            (ref) => Stream.value(FakeFirebaseAuthUser(
                fakeCreationTime:
                    DateTime(2026, 7, 3).subtract(Duration(days: usageDays)))),
          ),
        ],
      );
      addTearDown(container.dispose);
      if (isExpirationDateError) {
        await expectLater(
            container
                .read(lifetimeOfferEntitlementExpirationDateProvider.future),
            throwsException);
      } else if (!isExpirationDateLoading) {
        await container
            .read(lifetimeOfferEntitlementExpirationDateProvider.future);
      }
      await container.read(isLifetimePurchasedProvider.future);
      await container.read(userProvider.future);
      await container.read(hasPurchasedAnyProductProvider.future);
      await container.read(firebaseUserStateProvider.future);
      return container;
    }

    // 付与の期限・現在時刻とその他の表示条件を操作して shouldShowLifetimeOfferProvider の値を返す
    Future<bool> readShouldShowLifetimeOffer({
      required DateTime? expirationDate,
      required DateTime tick,
      int usageDays = usageDaysOutsideOfferPeriod,
      String? firstDisplayedDateTime,
      bool lifetimeOfferEnabled = true,
      bool isLifetimePurchased = false,
      bool hasLifetimeDiscountPackage = true,
    }) async {
      return (await makeContainer(
        expirationDate: expirationDate,
        tick: tick,
        usageDays: usageDays,
        firstDisplayedDateTime: firstDisplayedDateTime,
        lifetimeOfferEnabled: lifetimeOfferEnabled,
        isLifetimePurchased: isLifetimePurchased,
        hasLifetimeDiscountPackage: hasLifetimeDiscountPackage,
      ))
          .listen(shouldShowLifetimeOfferProvider, (_, __) {})
          .read();
    }

    group('#shouldShowLifetimeOfferProvider', () {
      test('付与の期限の取得中は、利用日数が周期の範囲内（340日）でも表示しない', () async {
        expect(
            (await makeContainer(
                    expirationDate: null,
                    tick: tickBeforeGrantExpiration,
                    usageDays: 340,
                    isExpirationDateLoading: true))
                .listen(shouldShowLifetimeOfferProvider, (_, __) {})
                .read(),
            isFalse);
      });

      test('付与の期限の取得に失敗した場合は、付与なしとして利用日数が周期の範囲内（340日）なら表示される', () async {
        expect(
            (await makeContainer(
                    expirationDate: null,
                    tick: tickBeforeGrantExpiration,
                    usageDays: 340,
                    isExpirationDateError: true))
                .listen(shouldShowLifetimeOfferProvider, (_, __) {})
                .read(),
            isTrue);
      });

      test('付与の期限内なら、利用日数が周期の範囲外（100日）でも表示される', () async {
        expect(
            await readShouldShowLifetimeOffer(
                expirationDate: grantExpirationDate,
                tick: tickBeforeGrantExpiration),
            isTrue);
      });

      test('付与の期限内なら、その周期の24時間の表示期限を過ぎていても表示される', () async {
        expect(
          await readShouldShowLifetimeOffer(
            expirationDate: grantExpirationDate,
            tick: tickBeforeGrantExpiration,
            usageDays: 340,
            firstDisplayedDateTime:
                DateTime(2026, 7, 1, 9, 0, 0).toIso8601String(),
          ),
          isTrue,
        );
      });

      test('付与の期限を過ぎると、利用日数が周期の範囲外（100日）なら表示されない', () async {
        expect(
            await readShouldShowLifetimeOffer(
                expirationDate: grantExpirationDate,
                tick: tickAfterGrantExpiration),
            isFalse);
      });

      test('付与の期限を過ぎても、利用日数が周期の範囲内（340日）で初回表示前なら通常どおり表示される', () async {
        expect(
            await readShouldShowLifetimeOffer(
                expirationDate: grantExpirationDate,
                tick: tickAfterGrantExpiration,
                usageDays: 340),
            isTrue);
      });

      test('付与の期限を過ぎ、その周期の24時間の表示期限も過ぎていれば表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
            expirationDate: grantExpirationDate,
            tick: tickAfterGrantExpiration,
            usageDays: 340,
            firstDisplayedDateTime:
                DateTime(2026, 7, 9, 9, 0, 0).toIso8601String(),
          ),
          isFalse,
        );
      });

      test('付与されていない場合、利用日数が周期の範囲外（100日）なら表示されない', () async {
        expect(
            await readShouldShowLifetimeOffer(
                expirationDate: null, tick: tickBeforeGrantExpiration),
            isFalse);
      });

      test('付与されていない場合、利用日数が周期の範囲内（340日）なら表示される', () async {
        expect(
            await readShouldShowLifetimeOffer(
                expirationDate: null,
                tick: tickBeforeGrantExpiration,
                usageDays: 340),
            isTrue);
      });

      test('付与の期限内でも、Remote ConfigのlifetimeOfferEnabledがfalseなら表示されない',
          () async {
        expect(
          await readShouldShowLifetimeOffer(
              expirationDate: grantExpirationDate,
              tick: tickBeforeGrantExpiration,
              lifetimeOfferEnabled: false),
          isFalse,
        );
      });

      test('付与の期限内でも、買い切り購入済みなら表示されない', () async {
        expect(
          await readShouldShowLifetimeOffer(
              expirationDate: grantExpirationDate,
              tick: tickBeforeGrantExpiration,
              isLifetimePurchased: true),
          isFalse,
        );
      });

      test(
          '付与の期限内でも、Discount offeringのlifetime packageが取得できない場合（Android相当）は表示されない',
          () async {
        expect(
          await readShouldShowLifetimeOffer(
              expirationDate: grantExpirationDate,
              tick: tickBeforeGrantExpiration,
              hasLifetimeDiscountPackage: false),
          isFalse,
        );
      });
    });

    group('#lifetimeOfferDeadlineProvider', () {
      test('付与の期限内は、付与の期限を表示期限にする', () async {
        expect(
            (await makeContainer(
              expirationDate: grantExpirationDate,
              tick: tickBeforeGrantExpiration,
              usageDays: 340,
              firstDisplayedDateTime:
                  DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
            ))
                .listen(lifetimeOfferDeadlineProvider, (_, __) {})
                .read(),
            grantExpirationDate);
      });

      test('付与の期限を過ぎると、その周期の初回表示時刻から24時間後を表示期限にする', () async {
        expect(
            (await makeContainer(
              expirationDate: grantExpirationDate,
              tick: tickAfterGrantExpiration,
              usageDays: 340,
              firstDisplayedDateTime:
                  DateTime(2026, 7, 2, 9, 0, 0).toIso8601String(),
            ))
                .listen(lifetimeOfferDeadlineProvider, (_, __) {})
                .read(),
            DateTime(2026, 7, 3, 9, 0, 0));
      });
    });

    group('#lifetimeOfferRemainingDurationProvider', () {
      test('付与の期限内は、付与の期限までの残り時間を返す', () async {
        expect(
            (await makeContainer(
                    expirationDate: grantExpirationDate,
                    tick: tickBeforeGrantExpiration))
                .listen(lifetimeOfferRemainingDurationProvider, (_, __) {})
                .read(),
            const Duration(days: 7));
      });
    });

    group('#isMonthly300OfferProvider', () {
      test('付与の期限の取得中は、3年以上・無料・購入履歴なしの利用者にも提示するプランを確定しない', () async {
        expect(
            (await makeContainer(
                    expirationDate: null,
                    tick: tickBeforeGrantExpiration,
                    usageDays: 1095,
                    isExpirationDateLoading: true))
                .listen(isMonthly300OfferProvider, (_, __) {})
                .read(),
            isNull);
      });

      test('付与の期限の取得に失敗した場合は、付与なしとして3年以上・無料・購入履歴なしの利用者に月額300円プランを提示する',
          () async {
        expect(
            (await makeContainer(
                    expirationDate: null,
                    tick: tickBeforeGrantExpiration,
                    usageDays: 1095,
                    isExpirationDateError: true))
                .listen(isMonthly300OfferProvider, (_, __) {})
                .read(),
            isTrue);
      });

      test('付与の期限内は、3年以上・無料・購入履歴なしの利用者にも買い切りプランを提示する', () async {
        expect(
            (await makeContainer(
                    expirationDate: grantExpirationDate,
                    tick: tickBeforeGrantExpiration,
                    usageDays: 1095))
                .listen(isMonthly300OfferProvider, (_, __) {})
                .read(),
            isFalse);
      });

      test('付与の期限を過ぎると、3年以上・無料・購入履歴なしの利用者には月額300円プランを提示する', () async {
        expect(
            (await makeContainer(
                    expirationDate: grantExpirationDate,
                    tick: tickAfterGrantExpiration,
                    usageDays: 1095))
                .listen(isMonthly300OfferProvider, (_, __) {})
                .read(),
            isTrue);
      });
    });

    group('#setLifetimeOfferFirstDisplayedDateTimeIfAbsent', () {
      // 付与の期限と現在時刻を操作し、初回表示時刻の記録を呼んだ後の周期0のキーの値を返す
      Future<String?> readFirstDisplayedDateTimeAfterSet(WidgetTester tester,
          {required DateTime tick}) async {
        final mockTodayRepository = MockTodayService();
        when(mockTodayRepository.now())
            .thenReturn(DateTime(2026, 7, 3, 9, 0, 0));
        todayRepository = mockTodayRepository;

        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();

        late WidgetRef widgetRef;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider
                  .overrideWith((ref) => sharedPreferences),
              tickProvider.overrideWith(() => FakeTick(fakeDateTime: tick)),
              lifetimeOfferEntitlementExpirationDateProvider
                  .overrideWith((ref) => Future.value(grantExpirationDate)),
              firebaseUserStateProvider.overrideWith(
                (ref) => Stream.value(FakeFirebaseAuthUser(
                    fakeCreationTime: DateTime(2026, 7, 3)
                        .subtract(const Duration(days: 340)))),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                widgetRef = ref;
                ref.watch(isLifetimeOfferGrantedProvider);
                ref.watch(lifetimeOfferCycleProvider);
                ref.watch(stringSharedPreferencesProvider(
                    lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0)));
                return const SizedBox();
              },
            ),
          ),
        );
        await tester.pump();

        await setLifetimeOfferFirstDisplayedDateTimeIfAbsent(widgetRef);
        return sharedPreferences
            .getString(lifetimeOfferFirstDisplayedDateTimeKey(cycle: 0));
      }

      testWidgets('付与の期限内は、その周期の初回表示時刻を記録しない', (tester) async {
        expect(
            await readFirstDisplayedDateTimeAfterSet(tester,
                tick: tickBeforeGrantExpiration),
            isNull);
      });

      testWidgets('付与の期限を過ぎると、その周期の初回表示時刻を記録する', (tester) async {
        expect(
            await readFirstDisplayedDateTimeAfterSet(tester,
                tick: tickAfterGrantExpiration),
            DateTime(2026, 7, 3, 9, 0, 0).toIso8601String());
      });
    });
  });
}
