import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('#UIViewControllerBasedStatusBarAppearance', () {
    test('ios/Runner/Info.plist の値が true である', () {
      // false の時、Flutter は非推奨の UIApplication.statusBarHidden でステータスバーを隠す (FlutterPlatformPlugin.mm)。
      // Xcode 27.1 でビルドしたアプリを iOS 27.0 の Simulator で動かすとこの方法では隠れず、
      // ストア画像に撮影時の時計・Wi-Fi・電池が写る (bannzai/Pilll#2320 の実測)。
      expect(
        RegExp(r'<key>UIViewControllerBasedStatusBarAppearance</key>\s*<(\w+)/>')
            .firstMatch(File('ios/Runner/Info.plist').readAsStringSync())
            ?.group(1),
        'true',
      );
    });
  });
}
