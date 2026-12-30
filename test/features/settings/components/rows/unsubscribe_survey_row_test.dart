import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/settings/components/rows/unsubscribe_survey_row.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/utils/analytics.dart';

import '../../../../helper/fake.dart';

void main() {
  group('#UnsubscribeSurveyRow', () {
    testWidgets('行の操作で、自動更新を止めた理由を聞くシートを開く', (tester) async {
      analytics = FakeAnalytics();
      await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: UnsubscribeSurveyRow())));
      tester.widget<ListTile>(find.byType(ListTile)).onTap!();
      await tester.pumpAndSettle();

      expect(find.byType(UnsubscribeSurveySheet), findsOneWidget);
    });
  });
}
