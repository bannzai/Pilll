import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';

void main() {
  group('#UnsubscribeReason', () {
    test('集計に使う値が変わらない', () {
      expect(UnsubscribeReason.values.map((reason) => reason.value), ['price', 'not_using', 'missing_feature', 'hard_to_use', 'use_less', 'other']);
    });

    test('集計に使う値と同じ意味の文を、選択肢に出す', () {
      expect(UnsubscribeReason.price.label, L.surveyReasonPrice);
      expect(UnsubscribeReason.notUsing.label, L.unsubscribeReasonNotUsing);
      expect(UnsubscribeReason.missingFeature.label, L.unsubscribeReasonMissingFeature);
      expect(UnsubscribeReason.hardToUse.label, L.unsubscribeReasonHardToUse);
      expect(UnsubscribeReason.useLess.label, L.unsubscribeReasonUseLess);
      expect(UnsubscribeReason.other.label, L.others);
    });

    test('理由に合わせた機能の説明を返す', () {
      expect(UnsubscribeReason.notUsing.guidance, L.unsubscribeSurveyGuidanceNotUsing);
      expect(UnsubscribeReason.missingFeature.guidance, L.unsubscribeSurveyGuidanceMissingFeature);
      expect(UnsubscribeReason.hardToUse.guidance, L.unsubscribeSurveyGuidanceHardToUse);
      expect(UnsubscribeReason.price.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.useLess.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.other.guidance, L.unsubscribeSurveyGuidanceGeneral);
    });
  });
}
