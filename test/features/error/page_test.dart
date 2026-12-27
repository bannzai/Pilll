import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/error/page.dart';

import '../../helper/iphone_duo.dart';

void main() {
  group('#UniversalErrorPage', () {
    testWidgets('iPhone Duo の外側の画面で、エラーの画面は時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(const MaterialApp(
          home: UniversalErrorPage(
              error: FormatException('error'), reload: null, child: null)));

      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
    });
  });
}
