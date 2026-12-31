import 'package:pilll/features/localizations/l.dart';

/// 自動更新を止めた理由の選択肢
///
/// どれが 1 番多くても次にする作業が決まる選択肢だけを置く (対応は `documents/DIRECTION.md` の 2026-12-31 の行)。
/// 健康に関わる内容が分析のデータに入らないよう、固定の選択肢だけにして自由入力は持たない。
enum UnsubscribeReason {
  stoppedAhead,
  freeIsEnough,
  trouble,
  useLess,
  price,
  none;

  /// Firebase Analytics の reason パラメータに送る値。
  /// enum 名の rename・Dart の難読化で集計が途切れないよう、明示的に列挙する。
  String get value => switch (this) {
        UnsubscribeReason.stoppedAhead => 'stopped_ahead',
        UnsubscribeReason.freeIsEnough => 'free_is_enough',
        UnsubscribeReason.trouble => 'trouble',
        UnsubscribeReason.useLess => 'use_less',
        UnsubscribeReason.price => 'price',
        UnsubscribeReason.none => 'none',
      };

  /// 画面に出す選択肢の文
  String get label => switch (this) {
        UnsubscribeReason.stoppedAhead => L.unsubscribeReasonStoppedAhead,
        UnsubscribeReason.freeIsEnough => L.unsubscribeReasonFreeIsEnough,
        UnsubscribeReason.trouble => L.unsubscribeReasonTrouble,
        UnsubscribeReason.useLess => L.unsubscribeReasonUseLess,
        UnsubscribeReason.price => L.surveyReasonPrice,
        UnsubscribeReason.none => L.surveyReasonNone,
      };

  /// 理由を選んだ後に出す案内。[trouble] はお問い合わせの案内、ほかはプレミアムを続けると使える機能の説明
  String get guidance => switch (this) {
        UnsubscribeReason.freeIsEnough => L.unsubscribeSurveyGuidanceFreeIsEnough,
        UnsubscribeReason.trouble => L.unsubscribeSurveyGuidanceTrouble,
        UnsubscribeReason.stoppedAhead ||
        UnsubscribeReason.useLess ||
        UnsubscribeReason.price ||
        UnsubscribeReason.none =>
          L.unsubscribeSurveyGuidanceGeneral,
      };
}
