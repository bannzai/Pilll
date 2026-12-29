import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/feature_appeal/creating_new_pillsheet/creating_new_pillsheet_announcement_bar.dart';

void main() {
  group('#CreatingNewPillSheetAnnouncementBar', () {
    testWidgets('isClosed=false の状態でタイトル・説明文の Text Widget が表示される',
        (tester) async {
      final isClosed = ValueNotifier<bool>(false);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: CreatingNewPillSheetAnnouncementBar(isClosed: isClosed),
          ),
        ),
      );

      expect(find.byType(Text), findsAtLeast(2));
    });

    testWidgets('isClosed=false の状態で × ボタン (Icons.close) が表示される',
        (tester) async {
      final isClosed = ValueNotifier<bool>(false);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: CreatingNewPillSheetAnnouncementBar(isClosed: isClosed),
          ),
        ),
      );

      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('isClosed=false の状態で右矢印 SVG が表示される', (tester) async {
      final isClosed = ValueNotifier<bool>(false);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: CreatingNewPillSheetAnnouncementBar(isClosed: isClosed),
          ),
        ),
      );

      expect(find.byType(SvgPicture), findsOneWidget);
    });

    testWidgets('余白を含むバー全体が、文字の無い所も含めて押したことを受ける', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreatingNewPillSheetAnnouncementBar(isClosed: ValueNotifier<bool>(false)),
          ),
        ),
      );

      // 2 つ目以降の GestureDetector は × ボタンの内部のもの
      final barGestureDetector = find
          .descendant(
            of: find.byType(CreatingNewPillSheetAnnouncementBar),
            matching: find.byType(GestureDetector),
          )
          .first;
      expect(
        tester.getRect(barGestureDetector),
        tester.getRect(find.byType(CreatingNewPillSheetAnnouncementBar)),
      );
      expect(
        tester.widget<GestureDetector>(barGestureDetector).behavior,
        HitTestBehavior.opaque,
      );
      expect(
        tester.widget<GestureDetector>(barGestureDetector).onTap,
        isNotNull,
      );
    });
  });
}
