import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/app_lock/app_lock_pop_route_blocker.dart';

void main() {
  group('#AppLockPopRouteBlocker', () {
    for (final (isLocked, scenario) in [
      (true, 'ロック中に戻るボタンを押すと、隠れている画面を閉じずにアプリの外へ出る'),
      (false, 'ロックしていない時に戻るボタンを押すと、開いている画面を閉じる'),
    ]) {
      testWidgets(scenario, (tester) async {
        final platformMethods = <String>[];
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformMethods.add(call.method);
          return null;
        });
        addTearDown(() => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null));
        final navigatorKey = GlobalKey<NavigatorState>();
        final isLockedNotifier = ValueNotifier(isLocked);
        addTearDown(isLockedNotifier.dispose);
        await tester.pumpWidget(
          AppLockPopRouteBlocker(
            isLocked: isLockedNotifier,
            child: MaterialApp(
                navigatorKey: navigatorKey, home: const Text('最初の画面')),
          ),
        );
        navigatorKey.currentState!
            .push(MaterialPageRoute<void>(builder: (_) => const Text('開いた画面')));
        await tester.pumpAndSettle();

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('開いた画面'), isLocked ? findsOneWidget : findsNothing);
        expect(platformMethods.contains('SystemNavigator.pop'), isLocked);
      });
    }
  });
}
