import 'package:pilll/features/localizations/l.dart';

/// 購入の確認画面で取り消した理由の選択肢
///
/// 健康に関わる内容が分析のデータに入らないよう、固定の選択肢だけにして自由入力は持たない。
enum PurchaseCancelReason {
  price,
  plan,
  undecided,
  payment,
  mistake,
  other;

  /// Firebase Analytics の reason パラメータに送る値。
  /// enum 名の rename・Dart の難読化で集計が途切れないよう、明示的に列挙する。
  String get value => switch (this) {
        PurchaseCancelReason.price => 'price',
        PurchaseCancelReason.plan => 'plan',
        PurchaseCancelReason.undecided => 'undecided',
        PurchaseCancelReason.payment => 'payment',
        PurchaseCancelReason.mistake => 'mistake',
        PurchaseCancelReason.other => 'other',
      };

  /// 画面に出す選択肢の文
  String get label => switch (this) {
        PurchaseCancelReason.price => L.surveyReasonPrice,
        PurchaseCancelReason.plan => L.purchaseCancelReasonPlan,
        PurchaseCancelReason.undecided => L.purchaseCancelReasonUndecided,
        PurchaseCancelReason.payment => L.purchaseCancelReasonPayment,
        PurchaseCancelReason.mistake => L.purchaseCancelReasonMistake,
        PurchaseCancelReason.other => L.others,
      };
}
