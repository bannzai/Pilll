import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';

void main() {
  group('#PurchaseCancelReason', () {
    test('集計に使う値が変わらない', () {
      expect(PurchaseCancelReason.values.map((reason) => reason.value),
          ['price', 'plan', 'undecided', 'payment', 'mistake', 'other']);
    });

    test('選択肢の文が重複しない', () {
      expect(
          PurchaseCancelReason.values
              .map((reason) => reason.label)
              .toSet()
              .length,
          PurchaseCancelReason.values.length);
    });
  });
}
