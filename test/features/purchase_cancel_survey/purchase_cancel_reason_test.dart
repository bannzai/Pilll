import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

void main() {
  group('#PurchaseCancelReason', () {
    test('集計に使う値が変わらない', () {
      expect(PurchaseCancelReason.values.map((reason) => reason.value), ['unclear', 'browsing', 'renewal', 'price', 'none']);
    });

    test('集計に使う値と同じ意味の文を、選択肢に出す', () {
      expect(PurchaseCancelReason.unclear.label, L.purchaseCancelReasonUnclear);
      expect(PurchaseCancelReason.browsing.label, L.purchaseCancelReasonBrowsing);
      expect(PurchaseCancelReason.renewal.label, L.purchaseCancelReasonRenewal);
      expect(PurchaseCancelReason.price.label, L.surveyReasonPrice);
      expect(PurchaseCancelReason.none.label, L.surveyReasonNone);
    });
  });

  group('#choices', () {
    for (final packageType in [PackageType.monthly, PackageType.annual]) {
      test('自動更新のあるプラン (${packageType.name}) を取り消した時は、5 つの選択肢を決めた順で出す', () {
        expect(PurchaseCancelReason.choices(cancelledPackageType: packageType), [
          PurchaseCancelReason.unclear,
          PurchaseCancelReason.browsing,
          PurchaseCancelReason.renewal,
          PurchaseCancelReason.price,
          PurchaseCancelReason.none,
        ]);
      });
    }

    test('買い切りを取り消した時は、自動更新や解約の不安を選択肢に出さない', () {
      expect(PurchaseCancelReason.choices(cancelledPackageType: PackageType.lifetime), [
        PurchaseCancelReason.unclear,
        PurchaseCancelReason.browsing,
        PurchaseCancelReason.price,
        PurchaseCancelReason.none,
      ]);
    });
  });
}
