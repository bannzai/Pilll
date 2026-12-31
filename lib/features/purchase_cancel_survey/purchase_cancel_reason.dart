import 'package:pilll/features/localizations/l.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 購入の確認画面で取り消した理由の選択肢
///
/// どれが 1 番多くても次にする作業が決まる選択肢だけを置く (対応は `documents/DIRECTION.md` の 2026-12-31 の行)。
/// 健康に関わる内容が分析のデータに入らないよう、固定の選択肢だけにして自由入力は持たない。
enum PurchaseCancelReason {
  unclear,
  browsing,
  renewal,
  price,
  none;

  /// [cancelledPackageType] のプランを取り消した人に出す選択肢。買い切りには自動更新が無いため、[renewal] を出さない
  static List<PurchaseCancelReason> choices({required PackageType cancelledPackageType}) => [
        for (final reason in values)
          if (reason != renewal || cancelledPackageType != PackageType.lifetime) reason,
      ];

  /// Firebase Analytics の reason パラメータに送る値。
  /// enum 名の rename・Dart の難読化で集計が途切れないよう、明示的に列挙する。
  String get value => switch (this) {
        PurchaseCancelReason.unclear => 'unclear',
        PurchaseCancelReason.browsing => 'browsing',
        PurchaseCancelReason.renewal => 'renewal',
        PurchaseCancelReason.price => 'price',
        PurchaseCancelReason.none => 'none',
      };

  /// 画面に出す選択肢の文
  String get label => switch (this) {
        PurchaseCancelReason.unclear => L.purchaseCancelReasonUnclear,
        PurchaseCancelReason.browsing => L.purchaseCancelReasonBrowsing,
        PurchaseCancelReason.renewal => L.purchaseCancelReasonRenewal,
        PurchaseCancelReason.price => L.surveyReasonPrice,
        PurchaseCancelReason.none => L.surveyReasonNone,
      };
}
