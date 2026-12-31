import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/page/hud.dart';
import 'package:pilll/entity/link_account_type.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/features/initial_setting/yaz_flex/page.dart';
import 'package:pilll/features/sign_in/sign_in_sheet.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/mock.mocks.dart';
import '../../../helper/supported_device.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    Environment.isTest = true;
    analytics = MockAnalytics();

    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse("2022-03-02"));
  });

  group("#InitialSettingYazFlexPage", () {
    testWidgets("「はい」と「いいえ」の選択肢と、既存アカウントでログインするボタンが表示される",
        (WidgetTester tester) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSettingStateNotifierProvider.overrideWith(
              (ref) => InitialSettingStateNotifier(
                MockEndInitialSetting(),
                MockBatchFactory(),
                MockBatchSetSetting(),
                MockBatchSetPillSheetModifiedHistory(),
                MockBatchSetPillSheetGroup(),
                RemoteConfigParameter(),
                MockRegisterReminderLocalNotificationRunner(),
                () async => null,
                ({required bool isYazFlex}) async {},
                DateTime.parse("2022-03-02"),
              ),
            ),
          ],
          child: const MaterialApp(home: InitialSettingYazFlexPage()),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // 「はい」
      expect(find.byType(PrimaryButton), findsOneWidget);
      // 「いいえ」
      expect(find.byType(AppOutlinedButton), findsOneWidget);
      expect(find.byType(AlertButton), findsOneWidget);
    });

    for (final isWaiting in [true, false]) {
      testWidgets(
          "このページからログインした後は、ログインした利用者の通知を待っている時だけ HUD を出す (待っている: $isWaiting)",
          (WidgetTester tester) async {
        // ログインのシートのボタンの文字がテスト用フォントだと iPhone SE の幅で 12px はみ出す (既存のシートの問題) ため、iPhone 14 の幅で描画する
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialSettingStateNotifierProvider.overrideWith(
                (ref) => InitialSettingStateNotifier(
                  MockEndInitialSetting(),
                  MockBatchFactory(),
                  MockBatchSetSetting(),
                  MockBatchSetPillSheetModifiedHistory(),
                  MockBatchSetPillSheetGroup(),
                  RemoteConfigParameter(),
                  MockRegisterReminderLocalNotificationRunner(),
                  () async => null,
                  ({required bool isYazFlex}) async {},
                  DateTime.parse("2022-03-02"),
                ),
              ),
              isWaitingForSignedInUserProvider
                  .overrideWithValue(() => isWaiting),
              linkAppleProvider
                  .overrideWithValue(LinkApple(MockDatabaseConnection())),
              linkGoogleProvider
                  .overrideWithValue(LinkGoogle(MockDatabaseConnection())),
            ],
            child: const MaterialApp(home: InitialSettingYazFlexPage()),
          ),
        );
        await tester.pumpAndSettle();

        tester.widget<AlertButton>(find.byType(AlertButton)).onPressed!();
        await tester.pumpAndSettle();
        // ログインのシートのボタンの文字はテスト用フォントだと横にはみ出す (既存のシートの問題)。このテストの対象ではないので RenderFlex overflow の例外を捨てる
        tester.takeException();

        // Apple / Google のログインは Firebase が要るため、ログインが決まった後にシートが呼ぶ onSignIn を直接呼ぶ
        await tester
            .widget<SignInSheet>(find.byType(SignInSheet))
            .onSignIn!(LinkAccountType.apple);
        await tester.pump();

        // ログインのシートも自分の HUD を持つため、ページの HUD に絞る
        expect(
          tester
              .widget<HUD>(
                find.descendant(
                  of: find.byType(InitialSettingYazFlexPage),
                  matching: find.byType(HUD),
                ),
              )
              .shown,
          isWaiting,
        );
      });
    }
  });
}
