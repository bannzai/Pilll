import 'package:flutter/foundation.dart';

/// [body] を実行する間に出る「RenderFlex がはみ出した」のエラーだけを無視し、ほかのエラーは今までどおり報告する。
/// テストの描画では、ピルシートの枠 (PillSheetViewLayout) の中身が 1px はみ出す
/// (CI の実行記録 https://github.com/bannzai/Pilll/actions/runs/47611471328 。文字の倍率を既存のピルシートのテストに合わせても同じだった)。
/// 枠の寸法ではなく、選択済みのピルや開いた画面を確かめるテストで、はみ出しではテストを落とさないために使う
Future<void> runIgnoringRenderFlexOverflow(Future<void> Function() body) async {
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('A RenderFlex overflowed')) {
      return;
    }
    originalOnError?.call(details);
  };
  try {
    await body();
  } finally {
    // testWidgets は本体の終わりに FlutterError.onError が元のままかを検査するため、tearDown ではなくここで戻す
    FlutterError.onError = originalOnError;
  }
}
