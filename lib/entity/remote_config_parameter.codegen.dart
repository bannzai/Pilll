import 'package:freezed_annotation/freezed_annotation.dart';

part 'remote_config_parameter.codegen.freezed.dart';
part 'remote_config_parameter.codegen.g.dart';

/// Firebase Remote Configで使用するパラメータキーの定義
///
/// Remote Configで管理する各種フィーチャーフラグや設定値のキー名を
/// 定数として定義し、文字列のタイプミスを防ぐ。
abstract class RemoteConfigKeys {
  /// ペイウォールを最初に表示するかどうかのフラグキー
  static const isPaywallFirst = 'isPaywallFirst';

  /// 初期設定画面をスキップするかどうかのフラグキー
  static const skipInitialSetting = 'skipInitialSetting';

  /// トライアル期限日の基準日からのオフセット日数キー
  static const trialDeadlineDateOffsetDay = 'trialDeadlineDateOffsetDay';

  /// 割引プラン権利付与の基準日からのオフセット日数キー
  static const discountEntitlementOffsetDay = 'discountEntitlementOffsetDay';

  /// 割引カウントダウン表示の境界時間（時間単位）キー
  static const discountCountdownBoundaryHour = 'discountCountdownBoundaryHour';

  /// プレミアム機能紹介パターンの識別子キー
  static const premiumIntroductionPattern = 'premiumIntroductionPattern';

  /// プレミアム紹介でApp Storeレビューカードを表示するかのフラグキー
  static const premiumIntroductionShowsAppStoreReviewCard = 'premiumIntroductionShowsAppStoreReviewCard';

  /// 特別オファー対象ユーザー作成日時の基準オフセット値キー
  static const specialOfferingUserCreationDateTimeOffset = 'specialOfferingUserCreationDateTimeOffset';

  /// 特別オファー開始の基準オフセット値キー
  static const specialOfferingUserCreationDateTimeOffsetSince = 'specialOfferingUserCreationDateTimeOffsetSince';

  /// 特別オファー終了の基準オフセット値キー
  static const specialOfferingUserCreationDateTimeOffsetUntil = 'specialOfferingUserCreationDateTimeOffsetUntil';

  /// 特別オファー2で代替テキストを使用するかのフラグキー
  static const specialOffering2UseAlternativeText = 'specialOffering2UseAlternativeText';

  /// 買い切りオファーを有効にするかのフラグキー
  static const lifetimeOfferEnabled = 'lifetimeOfferEnabled';

  /// 買い切りオファー表示開始の利用日数（排他境界）キー
  static const lifetimeOfferUserCreationDaysSince = 'lifetimeOfferUserCreationDaysSince';

  /// 買い切りオファー表示終了の利用日数（排他境界）キー
  static const lifetimeOfferUserCreationDaysUntil = 'lifetimeOfferUserCreationDaysUntil';

  /// 買い切りオファーの表示期間（時間単位）キー
  static const lifetimeOfferDurationHours = 'lifetimeOfferDurationHours';

  /// 買い切りオファーの訴求コピーのA/Bテストバリアント識別子キー
  static const lifetimeOfferCopyVariant = 'lifetimeOfferCopyVariant';

  /// ピルシート終了ダイアログの A/B バリアント識別子キー
  static const endedPillSheetDialogVariant = 'endedPillSheetDialogVariant';

  /// オンボーディング内 Paywall 表示の A/B バリアント識別子キー
  static const onboardingPaywallVariant = 'onboardingPaywallVariant';

  /// 購入を取り消した人に理由を聞く画面を出すかどうかのキー
  static const purchaseCancelSurveyEnabled = 'purchaseCancelSurveyEnabled';

  /// 自動更新を止めた人に理由を聞く画面を出すかどうかのキー
  static const unsubscribeSurveyEnabled = 'unsubscribeSurveyEnabled';
}

/// Remote Configパラメータのデフォルト値定義
///
/// Firebase Remote Configから値が取得できない場合や
/// 初期化時に使用するデフォルト値を定数として管理。
/// setupRemoteConfig()とremoteConfigParameterProvider()で参照される。
abstract class RemoteConfigParameterDefaultValues {
  /// ペイウォールを最初に表示しない（デフォルト）
  static const isPaywallFirst = false;

  /// 初期設定をスキップしない（デフォルト）
  static const skipInitialSetting = false;

  /// トライアル期限を45日後に設定（デフォルト）
  static const trialDeadlineDateOffsetDay = 45;

  /// 割引権利を2日後に付与（デフォルト）
  static const discountEntitlementOffsetDay = 2;

  /// 割引カウントダウンを48時間で表示（デフォルト）
  static const discountCountdownBoundaryHour = 48;

  // default(A) or B or C ...
  /// プレミアム紹介パターンのデフォルト値（A/Bテスト用）
  static const premiumIntroductionPattern = 'default';

  /// プレミアム紹介でApp Storeレビューカードを表示しない（デフォルト）
  static const premiumIntroductionShowsAppStoreReviewCard = false;

  /// 特別オファー対象ユーザー作成日時の基準値（分単位）
  static const specialOfferingUserCreationDateTimeOffset = 40000;

  /// 特別オファー開始の基準値（分単位）
  static const specialOfferingUserCreationDateTimeOffsetSince = 390;

  /// 特別オファー終了の基準値（分単位）
  static const specialOfferingUserCreationDateTimeOffsetUntil = 400;

  /// 特別オファー2で代替テキストを使用する（デフォルト）
  static const specialOffering2UseAlternativeText = true;

  /// 買い切りオファーを無効にする（デフォルト）
  static const lifetimeOfferEnabled = false;

  /// 買い切りオファー表示開始の利用日数（排他境界。この日数を超えたら表示対象）
  static const lifetimeOfferUserCreationDaysSince = 335;

  /// 買い切りオファー表示終了の利用日数（排他境界。1年(≈365日)の年会費更新と重なる課金トラブルを避けるため更新直前で打ち切る）
  static const lifetimeOfferUserCreationDaysUntil = 355;

  /// 買い切りオファーを初回表示から24時間表示する
  static const lifetimeOfferDurationHours = 24;

  // default(A) or ownership(B) ...
  /// 買い切りオファーの訴求コピーバリアントのデフォルト値（A/Bテスト用）
  static const lifetimeOfferCopyVariant = 'default';

  /// ピルシート終了ダイアログのバリアント（空文字 = 実験未参加 / 非表示）
  static const endedPillSheetDialogVariant = '';

  /// オンボーディング内 Paywall のバリアント（空文字 = 実験未参加。割当イベントも送らず現行フローのまま）
  static const onboardingPaywallVariant = '';

  /// 購入を取り消した人に理由を聞く画面を出すかどうか。Remote Config に値が無い間も出すため true
  static const purchaseCancelSurveyEnabled = true;

  /// 自動更新を止めた人に理由を聞く画面を出すかどうか。Remote Config に値が無い間も出すため true
  static const unsubscribeSurveyEnabled = true;
}

// [RemoteConfigDefaultValues] でgrepした場所に全て設定する
/// Firebase Remote Configで管理するアプリ設定パラメータ
///
/// フィーチャーフラグや動的な設定値をRemote Configから取得し、
/// アプリの挙動を本番環境でリアルタイムに制御するためのエンティティ。
/// 課金システム、UI表示パターン、特別オファーの表示制御などに使用される。
@freezed
class RemoteConfigParameter with _$RemoteConfigParameter {
  factory RemoteConfigParameter({
    /// ペイウォール画面を最初に表示するかどうか
    /// trueの場合、アプリ起動時にプレミアム機能の課金画面を先に表示する
    @Default(RemoteConfigParameterDefaultValues.isPaywallFirst) bool isPaywallFirst,

    /// 初期設定画面をスキップするかどうか
    /// trueの場合、新規ユーザーでも初期設定をバイパスしてメイン画面へ遷移
    @Default(RemoteConfigParameterDefaultValues.skipInitialSetting) bool skipInitialSetting,

    /// トライアル期限日の基準日からのオフセット日数
    /// ユーザー登録日からこの日数後にトライアル期限が設定される
    @Default(RemoteConfigParameterDefaultValues.trialDeadlineDateOffsetDay) int trialDeadlineDateOffsetDay,

    /// 割引プラン権利付与の基準日からのオフセット日数
    /// ユーザー登録日からこの日数後に割引プランの権利が付与される
    @Default(RemoteConfigParameterDefaultValues.discountEntitlementOffsetDay) int discountEntitlementOffsetDay,

    /// 割引カウントダウン表示の境界時間（時間単位）
    /// この時間以内になったら割引期限のカウントダウンを表示する
    @Default(RemoteConfigParameterDefaultValues.discountCountdownBoundaryHour) int discountCountdownBoundaryHour,

    /// プレミアム機能紹介パターンの識別子
    /// A/Bテスト用のパターン識別子（'default', 'A', 'B'等）
    @Default(RemoteConfigParameterDefaultValues.premiumIntroductionPattern) String premiumIntroductionPattern,

    /// プレミアム紹介画面でApp Storeレビューカードを表示するか
    /// trueの場合、プレミアム機能紹介時にレビュー促進カードも表示
    @Default(
      RemoteConfigParameterDefaultValues.premiumIntroductionShowsAppStoreReviewCard,
    )
    bool premiumIntroductionShowsAppStoreReviewCard,

    /// 特別オファー対象ユーザー作成日時の基準オフセット値（分単位）
    /// ユーザー登録からこの分数経過したユーザーが特別オファーの対象となる
    @Default(
      RemoteConfigParameterDefaultValues.specialOfferingUserCreationDateTimeOffset,
    )
    int specialOfferingUserCreationDateTimeOffset,

    /// 特別オファー開始の基準オフセット値（分単位）
    /// 特別オファーの表示開始タイミングを制御する
    @Default(
      RemoteConfigParameterDefaultValues.specialOfferingUserCreationDateTimeOffsetSince,
    )
    int specialOfferingUserCreationDateTimeOffsetSince,

    /// 特別オファー終了の基準オフセット値（分単位）
    /// 特別オファーの表示終了タイミングを制御する
    @Default(
      RemoteConfigParameterDefaultValues.specialOfferingUserCreationDateTimeOffsetUntil,
    )
    int specialOfferingUserCreationDateTimeOffsetUntil,

    /// 特別オファー2で代替テキストを使用するかどうか
    /// trueの場合、特別オファー2画面で異なるテキスト表現を使用する
    @Default(
      RemoteConfigParameterDefaultValues.specialOffering2UseAlternativeText,
    )
    bool specialOffering2UseAlternativeText,

    /// 買い切りオファーを有効にするかどうか
    /// trueの場合、利用日数が対象範囲のユーザーに買い切りオファーのバー・起動時モーダルを表示する
    @Default(RemoteConfigParameterDefaultValues.lifetimeOfferEnabled) bool lifetimeOfferEnabled,

    /// 買い切りオファー表示開始の利用日数（排他境界）
    /// 利用日数がこの値を超えた（>）ユーザーが表示対象となる
    @Default(
      RemoteConfigParameterDefaultValues.lifetimeOfferUserCreationDaysSince,
    )
    int lifetimeOfferUserCreationDaysSince,

    /// 買い切りオファー表示終了の利用日数（排他境界）
    /// 利用日数がこの値未満（<）のユーザーが表示対象となる。1年の年会費更新直前を避ける意図の上限
    @Default(
      RemoteConfigParameterDefaultValues.lifetimeOfferUserCreationDaysUntil,
    )
    int lifetimeOfferUserCreationDaysUntil,

    /// 買い切りオファーの表示期間（時間単位）
    /// 初回表示時刻からこの時間が経過するとバー・起動時モーダルが自動で非表示になる
    @Default(
      RemoteConfigParameterDefaultValues.lifetimeOfferDurationHours,
    )
    int lifetimeOfferDurationHours,

    /// 買い切りオファーの訴求コピーのA/Bテストバリアント識別子
    /// バー・オファー画面の文言を切り替える（'default', 'ownership'等）
    @Default(RemoteConfigParameterDefaultValues.lifetimeOfferCopyVariant) String lifetimeOfferCopyVariant,

    /// ピルシート終了ダイアログの A/B バリアント識別子
    /// 'history_blur' / 'summary_stats' / '' (非表示)。Firebase A/B Testing で配信する
    @Default(RemoteConfigParameterDefaultValues.endedPillSheetDialogVariant) String endedPillSheetDialogVariant,

    /// オンボーディング内 Paywall 表示の A/B バリアント識別子
    /// 'control' (現行フロー) / 'paywall' (initial_setting 完了後・premium_trial 紹介前に Paywall を表示) / '' (実験未参加)。
    /// Firebase A/B Testing で配信する。解釈は lib/features/initial_setting/onboarding_paywall_variant.dart
    @Default(RemoteConfigParameterDefaultValues.onboardingPaywallVariant) String onboardingPaywallVariant,

    /// 購入の確認画面で取り消した人に、理由を聞く画面 (lib/features/purchase_cancel_survey/) を出すかどうか
    @Default(RemoteConfigParameterDefaultValues.purchaseCancelSurveyEnabled) bool purchaseCancelSurveyEnabled,

    /// 自動更新を止めて期限が残っている人に、理由を聞く画面 (lib/features/unsubscribe_survey/) を出すかどうか
    @Default(RemoteConfigParameterDefaultValues.unsubscribeSurveyEnabled) bool unsubscribeSurveyEnabled,
  }) = _RemoteConfigParameter;
  RemoteConfigParameter._();
  factory RemoteConfigParameter.fromJson(Map<String, dynamic> json) => _$RemoteConfigParameterFromJson(json);
}
