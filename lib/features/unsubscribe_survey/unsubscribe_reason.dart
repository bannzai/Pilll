import 'package:pilll/features/localizations/l.dart';

/// 自動更新を止めた理由の選択肢
///
/// 健康に関わる内容が分析のデータに入らないよう、固定の選択肢だけにして自由入力は持たない。
enum UnsubscribeReason {
  price,
  notUsing,
  missingFeature,
  hardToUse,
  useLess,
  other;

  /// Firebase Analytics の reason パラメータに送る値。
  /// enum 名の rename・Dart の難読化で集計が途切れないよう、明示的に列挙する。
  String get value => switch (this) {
        UnsubscribeReason.price => 'price',
        UnsubscribeReason.notUsing => 'not_using',
        UnsubscribeReason.missingFeature => 'missing_feature',
        UnsubscribeReason.hardToUse => 'hard_to_use',
        UnsubscribeReason.useLess => 'use_less',
        UnsubscribeReason.other => 'other',
      };

  /// 画面に出す選択肢の文
  String get label => switch (this) {
        UnsubscribeReason.price => L.surveyReasonPrice,
        UnsubscribeReason.notUsing => L.unsubscribeReasonNotUsing,
        UnsubscribeReason.missingFeature => L.unsubscribeReasonMissingFeature,
        UnsubscribeReason.hardToUse => L.unsubscribeReasonHardToUse,
        UnsubscribeReason.useLess => L.unsubscribeReasonUseLess,
        UnsubscribeReason.other => L.others,
      };

  /// 理由を選んだ後に出す、プレミアムを続けると使える機能の説明
  String get guidance => switch (this) {
        UnsubscribeReason.notUsing => L.unsubscribeSurveyGuidanceNotUsing,
        UnsubscribeReason.missingFeature => L.unsubscribeSurveyGuidanceMissingFeature,
        UnsubscribeReason.hardToUse => L.unsubscribeSurveyGuidanceHardToUse,
        UnsubscribeReason.price || UnsubscribeReason.useLess || UnsubscribeReason.other => L.unsubscribeSurveyGuidanceGeneral,
      };
}
