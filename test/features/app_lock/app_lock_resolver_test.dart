import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/features/app_lock/app_lock_resolver.dart';
import 'package:pilll/features/app_lock/app_lock_screen.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fake.dart';
import '../../helper/mock.mocks.dart';
import 'fake_local_authentication.dart';

/// AppLockResolver を MaterialApp の builder に置いたアプリを組む。本来の画面には「服用の記録」の文を出す。
/// [isAppLockEnabled] は保存されている設定で、null は一度も切り替えていない端末。
/// [initialLifecycleState] は組む時点のアプリの状態。テストの初期値は未定 (null) で本人確認が始まらないため、必ず指定する
Future<void> pumpApp(
  WidgetTester tester, {
  required bool? isAppLockEnabled,
  required FakeLocalAuthentication localAuthentication,
  required GlobalKey<NavigatorState> navigatorKey,
  AppLifecycleState initialLifecycleState = AppLifecycleState.resumed,
}) async {
  analytics = FakeAnalytics();
  SharedPreferences.setMockInitialValues({
    if (isAppLockEnabled != null) BoolKey.isAppLockEnabled: isAppLockEnabled
  });
  tester.binding.handleAppLifecycleStateChanged(initialLifecycleState);
  final isLocked = ValueNotifier(isAppLockEnabled == true);
  addTearDown(isLocked.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider
            .overrideWithValue(await SharedPreferences.getInstance()),
        localAuthenticationProvider.overrideWithValue(localAuthentication),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) =>
            AppLockResolver(isLocked: isLocked, child: child!),
        home: const Scaffold(body: Text('服用の記録')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// ほかのアプリの後ろに回る時に届くライフサイクルの変化を、届く順に送る
void sendToBackground(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// 前面に戻る時に届くライフサイクルの変化を、届く順に送る
void returnToForeground(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  group('#AppLockResolver', () {
    for (final isAppLockEnabled in [null, false]) {
      testWidgets('ロックの設定が $isAppLockEnabled の時は、開いた時も、ほかのアプリから戻った時も本人確認を求めない',
          (tester) async {
        final localAuthentication = FakeLocalAuthentication(() async => false);
        await pumpApp(tester,
            isAppLockEnabled: isAppLockEnabled,
            localAuthentication: localAuthentication,
            navigatorKey: GlobalKey<NavigatorState>());

        expect(find.text('服用の記録'), findsOneWidget);
        expect(find.byType(AppLockScreen), findsNothing);

        sendToBackground(tester);
        returnToForeground(tester);
        await tester.pumpAndSettle();

        expect(find.text('服用の記録'), findsOneWidget);
        expect(find.byType(AppLockScreen), findsNothing);
        expect(localAuthentication.authenticateCallCount, 0);
      });
    }

    testWidgets('ロックが有効の時、開いた直後は本人確認を求め、通るまで本来の画面を作らず、通ったら出す', (tester) async {
      final authentication = Completer<bool>();
      final localAuthentication =
          FakeLocalAuthentication(() => authentication.future);
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: GlobalKey<NavigatorState>());

      expect(localAuthentication.authenticateCallCount, 1);
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('服用の記録', skipOffstage: false), findsNothing);

      authentication.complete(true);
      await tester.pumpAndSettle();

      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('服用の記録'), findsOneWidget);
    });

    testWidgets('操作を受け付ける前に作られた時は、受け付けるようになってから 1 回だけ本人確認を求める', (tester) async {
      final localAuthentication = FakeLocalAuthentication(() async => false);
      await pumpApp(
        tester,
        isAppLockEnabled: true,
        localAuthentication: localAuthentication,
        navigatorKey: GlobalKey<NavigatorState>(),
        initialLifecycleState: AppLifecycleState.inactive,
      );
      expect(localAuthentication.authenticateCallCount, 0);
      expect(find.byType(AppLockScreen), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(localAuthentication.authenticateCallCount, 1);
    });

    testWidgets('本人確認をキャンセルするとロックの画面のまま繰り返し求めず、ボタンでもう一度始められる', (tester) async {
      final localAuthentication = FakeLocalAuthentication(
        () async => throw const LocalAuthException(
            code: LocalAuthExceptionCode.userCanceled),
      );
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: GlobalKey<NavigatorState>());
      // Face ID の画面が閉じた時は、後ろに回らずに操作を受け付ける状態へ戻る
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(localAuthentication.authenticateCallCount, 1);
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('服用の記録', skipOffstage: false), findsNothing);

      localAuthentication.onAuthenticate = () async => true;
      await tester
          .widget<PrimaryButton>(find.byType(PrimaryButton))
          .onPressed!();
      await tester.pumpAndSettle();

      expect(localAuthentication.authenticateCallCount, 2);
      expect(find.text('服用の記録'), findsOneWidget);
    });

    testWidgets('本人確認に失敗したら、ロックの画面のままにする', (tester) async {
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: FakeLocalAuthentication(() async => false),
          navigatorKey: GlobalKey<NavigatorState>());

      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('ロックを解除'), findsOneWidget);
      expect(find.text('服用の記録', skipOffstage: false), findsNothing);
    });

    testWidgets('端末の本人確認の方法が消されていたら、設定の仕方をロックの画面に出し、不具合として記録しない',
        (tester) async {
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      await pumpApp(
        tester,
        isAppLockEnabled: true,
        localAuthentication: FakeLocalAuthentication(
          () async => throw const LocalAuthException(
              code: LocalAuthExceptionCode.noCredentialsSet),
        ),
        navigatorKey: GlobalKey<NavigatorState>(),
      );

      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(
          find.text(
              '端末に画面ロックが設定されていません。端末の設定で顔認証・指紋認証またはパスコードを設定してから、もう一度お試しください'),
          findsOneWidget);
      expect(fakeErrorLogger.recordedErrors, isEmpty);
    });

    testWidgets('想定外の理由で本人確認ができなかった時は、理由をロックの画面に出し、不具合として記録する', (tester) async {
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      await pumpApp(
        tester,
        isAppLockEnabled: true,
        localAuthentication: FakeLocalAuthentication(
            () async => throw Exception('device error')),
        navigatorKey: GlobalKey<NavigatorState>(),
      );

      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('Exception: device error'), findsOneWidget);
      expect(fakeErrorLogger.recordedErrors.map((error) => error.toString()),
          ['Exception: device error']);
    });

    testWidgets('本人確認を求めている間にボタンを押しても、重ねて求めない', (tester) async {
      final authentication = Completer<bool>();
      final localAuthentication =
          FakeLocalAuthentication(() => authentication.future);
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: GlobalKey<NavigatorState>());

      // 重ねて求める不具合があると authentication の完了を待ち続けるため、終わりを待たずに回数を確かめる
      unawaited(tester
          .widget<PrimaryButton>(find.byType(PrimaryButton))
          .onPressed!());
      await tester.pump();
      expect(localAuthentication.authenticateCallCount, 1);

      authentication.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);
    });

    testWidgets('本人確認を求めている間に画面が破棄されたら、通っても何もしない', (tester) async {
      final fakeErrorLogger = FakeErrorLogger();
      errorLogger = fakeErrorLogger;
      final authentication = Completer<bool>();
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication:
              FakeLocalAuthentication(() => authentication.future),
          navigatorKey: GlobalKey<NavigatorState>());
      final isLocked =
          tester.widget<AppLockResolver>(find.byType(AppLockResolver)).isLocked;
      await tester.pumpWidget(const SizedBox());

      authentication.complete(true);
      await tester.pumpAndSettle();

      expect(isLocked.value, isTrue);
      expect(fakeErrorLogger.recordedErrors, isEmpty);
    });

    testWidgets('ほかのアプリから戻ると本人確認を求め、通ったら入力の途中の内容を残して元の画面に戻る', (tester) async {
      final localAuthentication = FakeLocalAuthentication(() async => true);
      final navigatorKey = GlobalKey<NavigatorState>();
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: navigatorKey);
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: TextField())));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '入力の途中');

      final authentication = Completer<bool>();
      localAuthentication.onAuthenticate = () => authentication.future;
      sendToBackground(tester);
      // 後ろにいる間は本人確認を始めない
      expect(localAuthentication.authenticateCallCount, 1);
      returnToForeground(tester);
      await tester.pumpAndSettle();

      expect(localAuthentication.authenticateCallCount, 2);
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      // ロックの画面の下に隠れた入力欄に、キーボードで入力できない
      expect(tester.testTextInput.hasAnyClients, isFalse);

      authentication.complete(true);
      await tester.pumpAndSettle();

      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('入力の途中'), findsOneWidget);
    });

    testWidgets('ロック中に後から開いたダイアログも、本人確認が通るまで見えない', (tester) async {
      final localAuthentication = FakeLocalAuthentication(() async => true);
      final navigatorKey = GlobalKey<NavigatorState>();
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: navigatorKey);
      localAuthentication.onAuthenticate = () async => false;
      sendToBackground(tester);
      returnToForeground(tester);
      await tester.pumpAndSettle();

      showDialog<void>(
          context: navigatorKey.currentContext!,
          builder: (_) => const AlertDialog(title: Text('生理の記録')));
      await tester.pumpAndSettle();

      expect(find.text('生理の記録'), findsNothing);
      expect(find.byType(AppLockScreen), findsOneWidget);
    });

    testWidgets('端末のパスコードの画面が別の画面として開く端末で、本人確認が通った後に戻る途中の状態が届いてもロックし直さない',
        (tester) async {
      final authentication = Completer<bool>();
      final localAuthentication =
          FakeLocalAuthentication(() => authentication.future);
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: GlobalKey<NavigatorState>());

      sendToBackground(tester);
      authentication.complete(true);
      await tester.idle();
      returnToForeground(tester);
      await tester.pumpAndSettle();

      expect(localAuthentication.authenticateCallCount, 1);
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('服用の記録'), findsOneWidget);
    });

    testWidgets('端末のパスコードの画面が別の画面として開く端末で、キャンセルして戻っても繰り返し求めない', (tester) async {
      final authentication = Completer<bool>();
      final localAuthentication =
          FakeLocalAuthentication(() => authentication.future);
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: GlobalKey<NavigatorState>());

      sendToBackground(tester);
      authentication.complete(false);
      await tester.idle();
      returnToForeground(tester);
      await tester.pumpAndSettle();

      expect(localAuthentication.authenticateCallCount, 1);
      expect(find.byType(AppLockScreen), findsOneWidget);
    });

    // 上限の 3 秒ちょうどまでは結果を使い、超えた時と、端末の時計が戻された時 (負) は使わない
    for (final (isAuthenticated, elapsed, isLockedAfterReturn, callCount) in [
      (true, const Duration(milliseconds: -1), true, 2),
      (true, Duration.zero, false, 1),
      (true, const Duration(seconds: 3), false, 1),
      (true, const Duration(seconds: 3, milliseconds: 1), true, 2),
      (false, const Duration(seconds: 3), true, 1),
      (false, const Duration(seconds: 3, milliseconds: 1), true, 2),
    ]) {
      testWidgets(
          '後ろにいる間に本人確認が${isAuthenticated ? '通り' : 'キャンセルされ'}、${elapsed.inMilliseconds} ミリ秒後に戻ると、${isLockedAfterReturn ? 'ロックの画面を出し' : 'ロックを解除し'}、本人確認は合わせて $callCount 回求める',
          (tester) async {
        final originalTodayRepository = todayRepository;
        addTearDown(() => todayRepository = originalTodayRepository);
        final mockTodayService = MockTodayService();
        todayRepository = mockTodayService;
        final finishedAt = DateTime(2026, 12, 28, 12);
        when(mockTodayService.now()).thenReturn(finishedAt);
        final authentication = Completer<bool>();
        final localAuthentication =
            FakeLocalAuthentication(() => authentication.future);
        await pumpApp(tester,
            isAppLockEnabled: true,
            localAuthentication: localAuthentication,
            navigatorKey: GlobalKey<NavigatorState>());

        sendToBackground(tester);
        authentication.complete(isAuthenticated);
        await tester.idle();
        // 戻った後の本人確認は、結果を返さずに待たせる
        localAuthentication.onAuthenticate = () => Completer<bool>().future;
        when(mockTodayService.now()).thenReturn(finishedAt.add(elapsed));
        returnToForeground(tester);
        await tester.pumpAndSettle();

        expect(localAuthentication.authenticateCallCount, callCount);
        expect(find.byType(AppLockScreen),
            isLockedAfterReturn ? findsOneWidget : findsNothing);
        expect(find.text('服用の記録'),
            isLockedAfterReturn ? findsNothing : findsOneWidget);
      });
    }

    for (final (isAppLockEnabled, scenario) in [
      (true, 'ロックが有効の時、アプリの切り替えの一覧を開いている間は中身を覆い、戻ったら本人確認なしで元に戻す'),
      (false, 'ロックが無効の時、アプリの切り替えの一覧を開いている間も中身を覆わない'),
    ]) {
      testWidgets(scenario, (tester) async {
        final localAuthentication = FakeLocalAuthentication(() async => true);
        await pumpApp(tester,
            isAppLockEnabled: isAppLockEnabled,
            localAuthentication: localAuthentication,
            navigatorKey: GlobalKey<NavigatorState>());
        final authenticateCallCount = localAuthentication.authenticateCallCount;

        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();
        // hitTestable は、一番手前にあって押せるものだけを返す
        expect(find.text('服用の記録').hitTestable(),
            isAppLockEnabled ? findsNothing : findsOneWidget);
        // 透明な覆いでも押せなくなるため、画面の全体を不透明な色で覆っていることも確かめる
        final cover = find.byWidgetPredicate((widget) =>
            widget is ColoredBox && widget.color == AppColors.background);
        expect(cover, isAppLockEnabled ? findsOneWidget : findsNothing);
        if (isAppLockEnabled) {
          expect(AppColors.background.a, 1);
          expect(tester.getSize(cover),
              tester.getSize(find.byType(AppLockResolver)));
        }
        expect(find.byType(AppLockScreen), findsNothing);

        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(find.text('服用の記録').hitTestable(), findsOneWidget);
        expect(
            localAuthentication.authenticateCallCount, authenticateCallCount);
      });
    }

    testWidgets('ロック中は Android の戻るジェスチャーを OS に任せ、本人確認が通ったら Navigator に戻す',
        (tester) async {
      final frameworkHandlesBack = <bool>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          frameworkHandlesBack.add(call.arguments as bool);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final localAuthentication = FakeLocalAuthentication(() async => true);
      final navigatorKey = GlobalKey<NavigatorState>();
      await pumpApp(tester,
          isAppLockEnabled: true,
          localAuthentication: localAuthentication,
          navigatorKey: navigatorKey);
      navigatorKey.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => const Text('開いた画面')));
      await tester.pumpAndSettle();
      expect(frameworkHandlesBack.last, isTrue);

      final authentication = Completer<bool>();
      localAuthentication.onAuthenticate = () => authentication.future;
      sendToBackground(tester);
      returnToForeground(tester);
      await tester.pumpAndSettle();
      expect(frameworkHandlesBack.last, isFalse);

      // ロック中に画面が開いても、OS に任せたままにする
      navigatorKey.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => const Text('後から開いた画面')));
      await tester.pumpAndSettle();
      expect(frameworkHandlesBack.last, isFalse);

      authentication.complete(true);
      await tester.pumpAndSettle();
      expect(frameworkHandlesBack.last, isTrue);
    });
  });
}
