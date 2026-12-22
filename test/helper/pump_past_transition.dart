import 'package:flutter_test/flutter_test.dart';

/// 画面の遷移とダイアログの開閉のアニメーションが終わるまで進める。
/// pumpAndSettle を使わないのは、今日飲むピル番号の変更ページのピルの印 (PillMark) が止まらないアニメーションを持ち、落ち着かないため。
/// 1 秒は、MaterialPageRoute の遷移 (300ms) とダイアログの開閉 (150ms) が終わるのに足りる長さ
Future<void> pumpPastTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}
