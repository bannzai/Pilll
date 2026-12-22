import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// ストア用スクリーンショットの [screen] を [size] の画面に描画する。
///
/// テスト用フォント（Ahem）は字幅が広く、Mock 画面が数 px はみ出す
/// （test/appstore_screenshot/generate_screenshots_test.dart の _loadFonts のコメント参照）。
/// はみ出しの報告だけを無視し、それ以外の例外はそのまま失敗させる。
Future<void> pumpIgnoringOverflow(WidgetTester tester, {required Widget screen, required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) {
      originalOnError?.call(details);
    }
  };
  try {
    await tester.pumpWidget(MaterialApp(home: Material(child: screen)));
  } finally {
    FlutterError.onError = originalOnError;
  }
}
