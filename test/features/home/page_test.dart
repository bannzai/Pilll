import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/page/web_view.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/home/page.dart';
import 'package:pilll/features/root/resolver/show_paywall_on_app_launch.dart';
import 'package:pilll/features/store_review/pre_store_review_modal.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/locale.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';

/// 通知のトークンを保存しない Fake。テストの OS では呼ばれないため、呼ばれたら例外になる
class _FakeRegisterRemotePushNotificationToken extends Fake implements RegisterRemotePushNotificationToken {}

/// 解約後のアンケートを回答済みにした回数だけを数え、保存はしない Fake
class _FakeDisableShouldAskCancelReason extends Fake implements DisableShouldAskCancelReason {
  /// 解約アンケートを回答済みにした回数
  int callCount = 0;

  @override
  Future<void> call() async => callCount += 1;
}

void main() {
  group('#HomePageTabLabel', () {
    testWidgets('訳の長いラベル (de・es・pt) が 4 等分のタブの幅を超えず 1 行で表示される', (
      WidgetTester tester,
    ) async {
      // 幅の狭い端末 (iPhone SE 第 1 世代相当の 320pt) で確かめる
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const labels = [
        'Einstellungen',
        'Configuración',
        'Menstruação',
        'Configurações',
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: labels.length,
            child: Scaffold(
              bottomNavigationBar: TabBar(
                labelStyle: const TextStyle(fontSize: 12),
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                tabs: [
                  for (final label in labels)
                    Tab(
                      icon: const Icon(Icons.circle),
                      child: HomePageTabLabel(text: label),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final label in labels) {
        // 1 行の上限を超えて切れていない (FittedBox が無いと、タブの幅で切れて true になる)
        expect(tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines, isFalse);
        // FittedBox の縮小後の描画幅が、タブ 1 つ分 (320 / 4) から左右の余白 4 を除いた幅に収まる
        expect(
          tester.getRect(find.text(label)).width,
          lessThanOrEqualTo(320 / labels.length - 8),
        );
      }
    });

    testWidgets('幅に収まるラベルは縮小されない', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: 72, child: HomePageTabLabel(text: 'Pill')),
            ),
          ),
        ),
      );

      expect(tester.getRect(find.text('Pill')).width, tester.renderObject<RenderParagraph>(find.text('Pill')).size.width);
    });
  });

  group('#HomePageBody', () {
    /// ホーム画面を開いた状態にし、表示済みの記録を確かめるための SharedPreferences を返す。
    /// 服用の記録が 10 回を超えていて、ストアのレビュー前の質問が出る条件を満たしている
    Future<SharedPreferences> pumpHomePageBody(
      WidgetTester tester, {
      required User user,
      required bool shownPaywallOnThisAppLaunch,
      required DisableShouldAskCancelReason disableShouldAskCancelReason,
    }) async {
      analytics = FakeAnalytics();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({IntKey.totalCountOfActionForTakenPill: 11});
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWith((_) => sharedPreferences),
            shownPaywallOnThisAppLaunchProvider.overrideWith((_) => shownPaywallOnThisAppLaunch),
            registerRemotePushNotificationTokenProvider.overrideWithValue(_FakeRegisterRemotePushNotificationToken()),
            disableShouldAskCancelReasonProvider.overrideWithValue(disableShouldAskCancelReason),
            isJaLocaleProvider.overrideWithValue(true),
            remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
            isLinkedProvider.overrideWithValue(true),
            userProvider.overrideWith((_) => Stream.value(user)),
            settingProvider.overrideWith(
              (_) => Stream.value(
                const Setting(
                  pillNumberForFromMenstruation: 22,
                  durationMenstruation: 5,
                  isOnReminder: false,
                  timezoneDatabaseName: null,
                ),
              ),
            ),
            // タブの中身は検証しないため、読み込み中のままにする
            latestPillSheetGroupProvider.overrideWith((_) => Completer<PillSheetGroup?>().future.asStream()),
          ],
          child: MaterialApp(
            home: HomePageBody(user: user, pillSheetGroup: null, sharedPreferences: sharedPreferences),
          ),
        ),
      );
      // 読み込み中の表示が動き続けて pumpAndSettle が終わらないため、画面が開き終わる長さだけ進める
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return sharedPreferences;
    }

    /// ホーム画面を閉じる。HomePageBody は閉じる時に、破棄された後の ref を読んで例外を報告するため、
    /// 検証する挙動の例外と分けてここで受け取る
    Future<void> closeHomePageBody(WidgetTester tester) async {
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      tester.takeException();
    }

    testWidgets('ほかの画面が先に開いていない起動では、ストアのレビュー前の質問が出て、表示済みになる', (tester) async {
      expect(
        (await pumpHomePageBody(
          tester,
          user: const User(),
          shownPaywallOnThisAppLaunch: false,
          disableShouldAskCancelReason: _FakeDisableShouldAskCancelReason(),
        ))
            .getBool(BoolKey.isAlreadyAnsweredPreStoreReviewModal),
        isTrue,
      );
      expect(find.byType(PreStoreReviewModal), findsOneWidget);
      await closeHomePageBody(tester);
    });

    testWidgets('自動更新を止めた理由を聞くシートなどが先に開いた起動では、ストアのレビュー前の質問は出ず、表示済みにもならない', (tester) async {
      expect(
        (await pumpHomePageBody(
          tester,
          user: const User(),
          shownPaywallOnThisAppLaunch: true,
          disableShouldAskCancelReason: _FakeDisableShouldAskCancelReason(),
        ))
            .getBool(BoolKey.isAlreadyAnsweredPreStoreReviewModal),
        isNull,
      );
      expect(find.byType(PreStoreReviewModal), findsNothing);
      await closeHomePageBody(tester);
    });

    testWidgets('自動更新を止めた理由を聞くシートなどが先に開いた起動では、解約後のアンケートは出ず、回答済みにもならない', (tester) async {
      final disableShouldAskCancelReason = _FakeDisableShouldAskCancelReason();
      await pumpHomePageBody(
        tester,
        user: const User(shouldAskCancelReason: true),
        shownPaywallOnThisAppLaunch: true,
        disableShouldAskCancelReason: disableShouldAskCancelReason,
      );

      expect(find.byType(WebViewPage), findsNothing);
      expect(disableShouldAskCancelReason.callCount, 0);
      await closeHomePageBody(tester);
    });
  });
}
