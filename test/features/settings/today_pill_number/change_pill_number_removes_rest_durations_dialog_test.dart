import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/settings/today_pill_number/change_pill_number_removes_rest_durations_dialog.dart';
import 'package:pilll/utils/analytics.dart';

import '../../../helper/fake.dart';

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group("#ChangePillNumberRemovesRestDurationsDialog", () {
    /// 確認ダイアログを開き、開く動きが終わるまで進める。返り値の result は、ダイアログが閉じた時に pop された値で完了する
    /// Future をそのまま返すと、async 関数の await がダイアログが閉じるまで終わらないため、レコードに包む
    Future<({Future<bool?> result})> openDialog(WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final result = showDialog<bool>(
        context: tester.element(find.byType(Scaffold)),
        builder: (_) => const ChangePillNumberRemovesRestDurationsDialog(),
      );
      await tester.pumpAndSettle();
      return (result: result);
    }

    testWidgets("見出し・本文・「キャンセル」・「消して変更する」が、この順に表示される", (WidgetTester tester) async {
      await openDialog(tester);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        tester.widgetList<Text>(find.byType(Text)).map((text) => text.data).toList(),
        [
          "服用お休みの記録が消えます",
          "ピル番号を変更すると、登録済みの服用お休みはすべて消え、選んだ番号より前のピルが服用済みになります。",
          "キャンセル",
          "消して変更する",
        ],
      );
      expect(find.byType(AlertButton), findsNWidgets(2));
    });

    testWidgets("「キャンセル」を押すと false を返して閉じる", (WidgetTester tester) async {
      final dialog = await openDialog(tester);

      await tester.tap(find.widgetWithText(AlertButton, "キャンセル"));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(await dialog.result, isFalse);
    });

    testWidgets("「消して変更する」を押すと true を返して閉じる", (WidgetTester tester) async {
      final dialog = await openDialog(tester);

      await tester.tap(find.widgetWithText(AlertButton, "消して変更する"));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(await dialog.result, isTrue);
    });
  });
}
