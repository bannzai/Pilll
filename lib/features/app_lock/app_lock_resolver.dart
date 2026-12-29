import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/features/app_lock/app_lock_screen.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/shared_preference/keys.dart';

/// アプリが後ろにいる間に本人確認が終わった時、その結果を使ってよい、前面に戻るまでの時間の上限。
/// 端末のパスコードの画面が別の画面として開く Android では、結果が届いた直後に前面に戻る。それより長く後ろにいたなら、
/// 別の人が開いた可能性がある。3 秒は、遅い端末で画面が切り替わる時間に余裕を持たせた仮の値で、実測していない
const _backgroundAuthenticationResultLifetime = Duration(seconds: 3);

/// アプリのロックが有効な端末で、本人確認が通るまで [child] を見せずに [AppLockScreen] を出す。
/// ダイアログや、ロック中に後から開いた画面も隠すために、Navigator の外側 (MaterialApp の builder) に置く。
///
/// - 開いた時: 本人確認が通るまで [child] を作らない
/// - ほかのアプリから戻った時: 開いていた画面や入力の途中の内容を失わないように、[child] を残したまま隠す
/// - 前面にあって操作を受け付けていない時 (アプリの切り替えの一覧等): 中身が写らないように無地で覆う。本人確認は求めない
class AppLockResolver extends HookConsumerWidget {
  /// 今ロックしているかどうか。Navigator より先に戻るボタンを受け取る AppLockPopRouteBlocker と共有する
  final ValueNotifier<bool> isLocked;

  /// 本人確認が通った時に見せる本来の画面 (Navigator)
  final Widget child;

  const AppLockResolver({super.key, required this.isLocked, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAppLockEnabled = ref.watch(boolSharedPreferencesProvider(BoolKey.isAppLockEnabled)).value == true;
    final authenticateAppLock = ref.watch(authenticateAppLockProvider);
    final isCurrentlyLocked = useValueListenable(isLocked);
    final lifecycleState = useAppLifecycleState();
    final errorMessage = useState<String?>(null);
    // 一度でも本来の画面を見せたかどうか
    final hasShownChild = useRef(false);
    final isAuthenticating = useRef(false);
    // 次に操作を受け付ける状態になった時に、本人確認を自動で始めるかどうか。
    // 本人確認の画面が出ると、アプリは一度操作を受け付けない状態になってから戻る。戻るたびに始めると、キャンセルしても繰り返し求め続けるため、
    // 開いた時と、ほかのアプリから戻った時の 1 回ずつに限る
    final shouldAuthenticateOnResume = useRef(true);
    // アプリが後ろにいる間に本人確認が終わった時刻。前面に戻った時に、その結果を使ってよいかを決める
    final finishedInBackgroundAt = useRef<DateTime?>(null);
    // Navigator が最後に知らせた、戻る操作で閉じる画面があるかどうか
    final canNavigatorHandlePop = useRef(false);

    /// 端末の本人確認を求め、通ったらロックを解除する。できなかった理由は [errorMessage] に入れる。既に求めている間は何もしない
    Future<void> authenticate() async {
      if (isAuthenticating.value) return;
      isAuthenticating.value = true;
      errorMessage.value = null;
      try {
        if (await authenticateAppLock() && context.mounted) {
          isLocked.value = false;
          // OS の応答を待つと、応答が無い間は次の本人確認を始められないため待たない
          unawaited(SystemNavigator.setFrameworkHandlesBack(canNavigatorHandlePop.value));
        }
      } catch (error, stackTrace) {
        // AlertError は端末の設定が足りないという案内で、不具合ではないため記録しない
        if (error is! AlertError) errorLogger.recordError(error, stackTrace);
        if (context.mounted) errorMessage.value = error.toString();
      } finally {
        isAuthenticating.value = false;
        if (const [AppLifecycleState.hidden, AppLifecycleState.paused].contains(WidgetsBinding.instance.lifecycleState)) {
          finishedInBackgroundAt.value = now();
        }
      }
    }

    /// ロックし、前の本人確認の失敗の理由を消す。既にロック中なら理由を残したまま何もしない
    void lock() {
      if (isLocked.value) return;
      errorMessage.value = null;
      isLocked.value = true;
      // Android の戻るジェスチャーは、画面の遷移の途中の表示のために WidgetsBindingObserver の全員に届き
      // (WidgetsBinding._handleStartBackGesture)、AppLockPopRouteBlocker では止められない。
      // false にすると Android 側の FlutterFragment が戻る操作の受け取りをやめて OS に任せる
      // (FlutterFragment.java の onBackPressedCallback) ため、隠れている画面は閉じない
      SystemNavigator.setFrameworkHandlesBack(false);
    }

    /// ロック中で、まだ自動で求めていない時だけ、本人確認を始める
    void authenticateAutomatically() {
      if (!isLocked.value || !shouldAuthenticateOnResume.value) return;
      shouldAuthenticateOnResume.value = false;
      authenticate();
    }

    // 作られた時点で既に操作を受け付ける状態だと、下の useOnAppLifecycleStateChange には変化が届かないため、最初の 1 回だけここで始める
    useEffect(() {
      if (lifecycleState == AppLifecycleState.resumed) authenticateAutomatically();
      return null;
    }, const []);

    useOnAppLifecycleStateChange((previous, current) {
      // 前面に戻る途中でも hidden を通る (paused → hidden → inactive → resumed) ため、後ろに回る向きの時だけロックする。
      // 端末のパスコードの画面が別の画面として開く Android では、本人確認が通った後に、戻る途中の hidden が届く
      if (previous == AppLifecycleState.inactive && current == AppLifecycleState.hidden && isAppLockEnabled) {
        shouldAuthenticateOnResume.value = !isAuthenticating.value;
        lock();
      }
      if (current == AppLifecycleState.resumed) {
        final finishedAt = finishedInBackgroundAt.value;
        finishedInBackgroundAt.value = null;
        // 端末の時計が戻されると、経った時間が分からない (負になる) ため、上限を超えた時と同じに扱う
        if (finishedAt != null && (now().isBefore(finishedAt) || now().difference(finishedAt) > _backgroundAuthenticationResultLifetime)) {
          lock();
          shouldAuthenticateOnResume.value = true;
        }
        authenticateAutomatically();
      }
    });

    if (!isCurrentlyLocked) hasShownChild.value = true;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasShownChild.value)
          ExcludeFocus(
            excluding: isCurrentlyLocked,
            child: TickerMode(
              enabled: !isCurrentlyLocked,
              child: Offstage(
                offstage: isCurrentlyLocked,
                child: NotificationListener<NavigationNotification>(
                  onNotification: (notification) {
                    canNavigatorHandlePop.value = notification.canHandlePop;
                    // ロック中は MaterialApp に届けず、戻る操作を OS に任せたままにする
                    return isLocked.value;
                  },
                  child: child,
                ),
              ),
            ),
          ),
        if (isCurrentlyLocked)
          AppLockScreen(errorMessage: errorMessage.value, onAuthenticate: authenticate)
        else if (isAppLockEnabled && lifecycleState != null && lifecycleState != AppLifecycleState.resumed)
          const ColoredBox(color: AppColors.background),
      ],
    );
  }
}
