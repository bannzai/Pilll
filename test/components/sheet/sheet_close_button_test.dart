import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/sheet/sheet_close_button.dart';

void main() {
  group('#SheetCloseButton', () {
    testWidgets('押した時の処理は、値を返さずにシートを閉じる', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('home'))));
      final result = showModalBottomSheet<String>(
        context: tester.element(find.text('home')),
        builder: (_) => const SheetCloseButton(),
      );
      await tester.pumpAndSettle();
      tester.widget<IconButton>(find.byType(IconButton)).onPressed!();
      await tester.pumpAndSettle();

      expect(find.byType(SheetCloseButton), findsNothing);
      expect(await result, isNull);
    });
  });
}
