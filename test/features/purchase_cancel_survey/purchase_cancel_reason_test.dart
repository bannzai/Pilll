import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';

void main() {
  group('#PurchaseCancelReason', () {
    test('集計に使う値が変わらない', () {
      expect(PurchaseCancelReason.values.map((reason) => reason.value), ['price', 'plan', 'undecided', 'payment', 'mistake', 'other']);
    });

    test('集計に使う値と同じ意味の文を、選択肢に出す', () {
      expect(PurchaseCancelReason.price.label, L.surveyReasonPrice);
      expect(PurchaseCancelReason.plan.label, L.purchaseCancelReasonPlan);
      expect(PurchaseCancelReason.undecided.label, L.purchaseCancelReasonUndecided);
      expect(PurchaseCancelReason.payment.label, L.purchaseCancelReasonPayment);
      expect(PurchaseCancelReason.mistake.label, L.purchaseCancelReasonMistake);
      expect(PurchaseCancelReason.other.label, L.others);
    });
  });
}
