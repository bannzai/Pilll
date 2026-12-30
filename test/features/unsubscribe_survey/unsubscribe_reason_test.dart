import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';

void main() {
  group('#UnsubscribeReason', () {
    test('集計に使う値が変わらない', () {
      expect(UnsubscribeReason.values.map((reason) => reason.value), [
        'price',
        'not_using',
        'missing_feature',
        'hard_to_use',
        'use_less',
        'other'
      ]);
    });

    test('選択肢の文が重複しない', () {
      expect(
          UnsubscribeReason.values.map((reason) => reason.label).toSet().length,
          UnsubscribeReason.values.length);
    });

    test('理由に合わせた機能の説明を返す', () {
      expect(UnsubscribeReason.notUsing.guidance,
          L.unsubscribeSurveyGuidanceNotUsing);
      expect(UnsubscribeReason.missingFeature.guidance,
          L.unsubscribeSurveyGuidanceMissingFeature);
      expect(UnsubscribeReason.hardToUse.guidance,
          L.unsubscribeSurveyGuidanceHardToUse);
      expect(
          UnsubscribeReason.price.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.useLess.guidance,
          L.unsubscribeSurveyGuidanceGeneral);
      expect(
          UnsubscribeReason.other.guidance, L.unsubscribeSurveyGuidanceGeneral);
    });
  });
}
