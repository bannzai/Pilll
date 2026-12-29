import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// ロック中の Android の戻るボタンで、ロックの画面の下に隠れている画面が閉じないようにする。
/// 戻るボタンは WidgetsBindingObserver に登録した順に届き、先に true を返したところで止まる
/// (WidgetsBinding.handlePopRoute)。MaterialApp の Navigator より先に受け取るために、MaterialApp の親に置く。
class AppLockPopRouteBlocker extends StatefulWidget {
  /// 今ロックしているかどうか
  final ValueListenable<bool> isLocked;

  /// アプリ本体 (MaterialApp)
  final Widget child;

  const AppLockPopRouteBlocker({super.key, required this.isLocked, required this.child});

  @override
  State<AppLockPopRouteBlocker> createState() => _AppLockPopRouteBlockerState();
}

/// [AppLockPopRouteBlocker] が戻るボタンを受け取るための State
class _AppLockPopRouteBlockerState extends State<AppLockPopRouteBlocker> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (!widget.isLocked.value) return false;
    // 一番上の画面で戻るボタンを押した時と同じく、アプリの外へ出る
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
