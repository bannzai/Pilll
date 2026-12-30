import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/home/page.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/root/page.dart';
import 'package:pilll/features/unsubscribe_survey/provider.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/force_update.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/set_user_id.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show EntitlementInfo;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/rendering.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/root/resolver/initial_setting_or_app_page.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/utils/error_log.dart';

import '../../helper/fake.dart';

/// ログイン済みの利用者のうち、ID だけを差し替えた Fake
class _FakeFirebaseAuthUser extends Fake implements firebase_auth.User {
  @override
  String get uid => 'uid';
}

/// 強制アップデートが要らない版を使っている状態の Fake
class _FakeCheckForceUpdate extends Fake implements CheckForceUpdate {
  @override
  Future<bool> call() async => false;
}

/// DB を読まずに、渡した利用者を返す Fake
class _FakeFetchOrCreateUser extends Fake implements FetchOrCreateUser {
  _FakeFetchOrCreateUser({required this.user});

  /// 起動した利用者
  final User user;

  @override
  Future<User> call(String uid) async => user;
}

/// 計測と課金の SDK に利用者の ID を登録しない Fake
class _FakeSetUserID extends Fake implements SetUserID {
  @override
  Future<void> call({required String userID}) async {}
}

/// 起動の記録を DB に保存しない Fake
class _FakeSaveUserLaunchInfo extends Fake implements SaveUserLaunchInfo {
  @override
  void call(User user) {}
}

class _FakeUser extends Fake implements User {
  final Setting? fakeSetting;

  // ignore: avoid_init_to_null
  _FakeUser([this.fakeSetting = null]);

  @override
  Setting? get setting => fakeSetting;
}

class _FakeSetting extends Fake implements Setting {}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    errorLogger = FakeErrorLogger();
    analytics = FakeAnalytics();
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(375.0, 667.0),
      );
    }
  });

  group('#retrieveScreenType', () {
    testWidgets('didEndInitialSetting is not exist', (
      WidgetTester tester,
    ) async {
      final fakeUser = _FakeUser(_FakeSetting());
      final screenType = retrieveScreenType(
        user: fakeUser,
        didEndInitialSetting: null,
      );
      expect(screenType, InitialSettingOrAppPageScreenType.initialSetting);
    });
    testWidgets('tidEndInitialSetting is false', (WidgetTester tester) async {
      final fakeUser = _FakeUser(_FakeSetting());
      final screenType = retrieveScreenType(
        user: fakeUser,
        didEndInitialSetting: false,
      );
      expect(screenType, InitialSettingOrAppPageScreenType.initialSetting);
    });
    testWidgets('didEndInitialSetting is true', (WidgetTester tester) async {
      final fakeUser = _FakeUser(_FakeSetting());
      final screenType = retrieveScreenType(
        user: fakeUser,
        didEndInitialSetting: true,
      );
      expect(screenType, InitialSettingOrAppPageScreenType.app);
    });
    testWidgets(
      'didEndInitialSetting is true and user.migratedFlutter is true but setting is null',
      (WidgetTester tester) async {
        final fakeUser = _FakeUser(null);
        final screenType = retrieveScreenType(
          user: fakeUser,
          didEndInitialSetting: true,
        );
        expect(screenType, InitialSettingOrAppPageScreenType.initialSetting);
      },
    );
  });

  group('#RootPage', () {
    testWidgets('初期設定を終えた人が自動更新を止めた後にアプリを開くと、ホーム画面の上に理由を聞くシートが出る', (tester) async {
      SharedPreferences.setMockInitialValues({BoolKey.didEndInitialSetting: true});
      final sharedPreferences = await SharedPreferences.getInstance();
      const user = User(
        setting: Setting(
          pillNumberForFromMenstruation: 22,
          durationMenstruation: 5,
          isOnReminder: false,
          timezoneDatabaseName: null,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            checkForceUpdateProvider.overrideWithValue(_FakeCheckForceUpdate()),
            firebaseUserStateProvider.overrideWith((_) => Stream.value(_FakeFirebaseAuthUser())),
            setUserIDProvider.overrideWithValue(_FakeSetUserID()),
            fetchOrCreateUserProvider.overrideWithValue(_FakeFetchOrCreateUser(user: user)),
            saveUserLaunchInfoProvider.overrideWithValue(_FakeSaveUserLaunchInfo()),
            userProvider.overrideWith((_) => Stream.value(user)),
            // ホーム画面の中身は検証しないため、読み込み中のままにする
            latestPillSheetGroupProvider.overrideWith((_) => Completer<PillSheetGroup?>().future.asStream()),
            shouldShowLifetimeOfferProvider.overrideWithValue(false),
            isLifetimeOfferGrantedProvider.overrideWithValue(false),
            isMonthly300OfferProvider.overrideWithValue(null),
            lifetimeOfferCycleProvider.overrideWithValue(null),
            unsubscribeSurveyEntitlementInfoProvider.overrideWithValue(
              const EntitlementInfo(
                'Premium',
                true,
                false,
                '2026-12-01T00:00:00Z',
                '2026-12-01T00:00:00Z',
                'monthly_id',
                false,
                expirationDate: '2026-12-31T00:00:00Z',
                unsubscribeDetectedAt: '2026-12-20T00:00:00Z',
              ),
            ),
          ],
          child: const MaterialApp(home: RootPage()),
        ),
      );
      // 読み込み中の表示が動き続けて pumpAndSettle が終わらないため、起動の非同期処理とシートの表示が終わる回数だけ描画する
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(UnsubscribeSurveySheet), findsOneWidget);
    });
  });
}
