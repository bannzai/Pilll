import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';

void main() {
  group('#UnsubscribeReason', () {
    test('集計に使う値が変わらない', () {
      expect(UnsubscribeReason.values.map((reason) => reason.value), ['stopped_ahead', 'free_is_enough', 'trouble', 'use_less', 'price', 'none']);
    });

    test('集計に使う値と同じ意味の文を、選択肢に出す', () {
      expect(UnsubscribeReason.stoppedAhead.label, L.unsubscribeReasonStoppedAhead);
      expect(UnsubscribeReason.freeIsEnough.label, L.unsubscribeReasonFreeIsEnough);
      expect(UnsubscribeReason.trouble.label, L.unsubscribeReasonTrouble);
      expect(UnsubscribeReason.useLess.label, L.unsubscribeReasonUseLess);
      expect(UnsubscribeReason.price.label, L.surveyReasonPrice);
      expect(UnsubscribeReason.none.label, L.surveyReasonNone);
    });

    test('理由に合わせた案内を返す', () {
      expect(UnsubscribeReason.freeIsEnough.guidance, L.unsubscribeSurveyGuidanceFreeIsEnough);
      expect(UnsubscribeReason.trouble.guidance, L.unsubscribeSurveyGuidanceTrouble);
      expect(UnsubscribeReason.stoppedAhead.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.useLess.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.price.guidance, L.unsubscribeSurveyGuidanceGeneral);
      expect(UnsubscribeReason.none.guidance, L.unsubscribeSurveyGuidanceGeneral);
    });
  });
}
