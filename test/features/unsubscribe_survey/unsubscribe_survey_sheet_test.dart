import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/utils/analytics.dart';

import '../../helper/fake.dart';

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#UnsubscribeSurveySheet', () {
    testWidgets('最初は理由の選択肢をすべて出し、自由入力と案内は出さない', (tester) async {
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(
              body: UnsubscribeSurveySheet(productIdentifier: 'annual_id'))));

      expect(find.text(L.unsubscribeSurveyTitle), findsOneWidget);
      expect(find.byType(AppOutlinedButton),
          findsNWidgets(UnsubscribeReason.values.length));
      expect(find.byType(UnsubscribeSurveyGuidance), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('理由を選んだ後は、その理由に合わせた案内と再開の方法を出す', (tester) async {
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(
              body: UnsubscribeSurveySheet(productIdentifier: 'annual_id'))));
      tester
          .widget<UnsubscribeReasonList>(find.byType(UnsubscribeReasonList))
          .selectedReason
          .value = UnsubscribeReason.notUsing;
      await tester.pump();

      expect(find.byType(UnsubscribeReasonList), findsNothing);
      expect(find.text(L.unsubscribeSurveyGuidanceNotUsing), findsOneWidget);
      expect(find.text(L.unsubscribeSurveyResumeGuide), findsOneWidget);
      expect(find.text(L.unsubscribeSurveyOpenManagement), findsOneWidget);
    });
  });
}
