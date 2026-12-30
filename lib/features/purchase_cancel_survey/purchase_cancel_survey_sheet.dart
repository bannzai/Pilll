import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 購入の確認画面で取り消した人に、この端末で 1 回だけ理由を聞く。
///
/// [suggestedPackage] は理由を選んだ後に案内するプラン。null の時は理由だけを聞く。
/// 案内したプランを購入するボタンが押された時だけ、そのプランを返す。購入は呼び出し側が行う。
Future<Package?> showPurchaseCancelSurveySheet(
  BuildContext context,
  WidgetRef ref, {
  required Package cancelledPackage,
  required Package? suggestedPackage,
  required PaywallSource source,
}) async {
  if (!ref.read(remoteConfigParameterProvider).purchaseCancelSurveyEnabled) {
    return null;
  }
  if (ref.read(boolSharedPreferencesProvider(BoolKey.purchaseCancelSurveyShown)).value == true) {
    return null;
  }
  await ref.read(boolSharedPreferencesProvider(BoolKey.purchaseCancelSurveyShown).notifier).set(true);
  if (!context.mounted) {
    return null;
  }

  analytics.logEvent(
    name: 'purchase_cancel_survey_viewed',
    parameters: {
      'paywall_source': source.value,
      'package_type': cancelledPackage.packageType.name,
      'product_identifier': cancelledPackage.storeProduct.identifier,
    },
  );
  return showModalBottomSheet<Package>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.white,
    builder: (_) => PurchaseCancelSurveySheet(
      cancelledPackage: cancelledPackage,
      suggestedPackage: suggestedPackage,
      source: source,
    ),
  );
}

/// 取り消した理由の選択肢を出し、選んだ後は [suggestedPackage] の案内か、お礼に切り替わるシート
class PurchaseCancelSurveySheet extends HookWidget {
  /// 購入の確認画面で取り消したプラン。記録にだけ使う
  final Package cancelledPackage;

  /// 理由を選んだ後に案内するプラン。null の時は案内せずお礼を出す
  final Package? suggestedPackage;

  /// 取り消した課金画面の入口。記録にだけ使う
  final PaywallSource source;

  const PurchaseCancelSurveySheet({
    super.key,
    required this.cancelledPackage,
    required this.suggestedPackage,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final selectedReason = useState<PurchaseCancelReason?>(null);
    final suggestedPackage = this.suggestedPackage;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: L.close,
                icon: const Icon(Icons.close, color: TextColor.gray),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (selectedReason.value == null)
              PurchaseCancelReasonList(cancelledPackage: cancelledPackage, source: source, selectedReason: selectedReason)
            else if (suggestedPackage != null)
              PurchaseCancelSuggestedPlan(suggestedPackage: suggestedPackage, source: source)
            else
              const PurchaseCancelSurveyThanks(),
          ],
        ),
      ),
    );
  }
}

/// 取り消した理由の選択肢の一覧。選んだ理由を記録し、[selectedReason] に入れる
class PurchaseCancelReasonList extends StatelessWidget {
  /// 購入の確認画面で取り消したプラン。記録にだけ使う
  final Package cancelledPackage;

  /// 取り消した課金画面の入口。記録にだけ使う
  final PaywallSource source;

  /// 選んだ理由。まだ選んでいない時は null
  final ValueNotifier<PurchaseCancelReason?> selectedReason;

  const PurchaseCancelReasonList({
    super.key,
    required this.cancelledPackage,
    required this.source,
    required this.selectedReason,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L.purchaseCancelSurveyTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w600, fontSize: 17, color: TextColor.main),
        ),
        const SizedBox(height: 16),
        for (final reason in PurchaseCancelReason.values) ...[
          AppOutlinedButton(
            text: reason.label,
            onPressed: () async {
              analytics.logEvent(
                name: 'purchase_cancel_survey_reason_selected',
                parameters: {
                  'reason': reason.value,
                  'paywall_source': source.value,
                  'package_type': cancelledPackage.packageType.name,
                  'product_identifier': cancelledPackage.storeProduct.identifier,
                },
              );
              selectedReason.value = reason;
            },
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// 課金画面に出ている価格のまま、[suggestedPackage] を案内する。購入するボタンはシートを閉じて [suggestedPackage] を返す
class PurchaseCancelSuggestedPlan extends StatelessWidget {
  /// 案内するプラン
  final Package suggestedPackage;

  /// 取り消した課金画面の入口。記録にだけ使う
  final PaywallSource source;

  const PurchaseCancelSuggestedPlan({super.key, required this.suggestedPackage, required this.source});

  @override
  Widget build(BuildContext context) {
    final isAnnual = suggestedPackage.packageType == PackageType.annual;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isAnnual ? L.purchaseCancelSurveyAnnualPlanSuggestion : L.purchaseCancelSurveyMonthlyPlanSuggestion,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w600, fontSize: 17, color: TextColor.main),
        ),
        const SizedBox(height: 16),
        Text(
          isAnnual ? L.annualPlan : L.monthlyPlan,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w700, fontSize: 16, color: TextColor.main),
        ),
        const SizedBox(height: 4),
        Text(
          isAnnual ? L.annualPrice(suggestedPackage.storeProduct.priceString) : L.monthlyPrice(suggestedPackage.storeProduct.priceString),
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w400, fontSize: 16, color: TextColor.main),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          text: L.purchaseCancelSurveyPurchaseSuggestedPlan,
          onPressed: () async {
            analytics.logEvent(
              name: 'purchase_cancel_survey_plan_pressed',
              parameters: {
                'paywall_source': source.value,
                'package_type': suggestedPackage.packageType.name,
                'product_identifier': suggestedPackage.storeProduct.identifier,
              },
            );
            Navigator.of(context).pop(suggestedPackage);
          },
        ),
      ],
    );
  }
}

/// 案内するプランが無い時に、理由を選んだ後に出すお礼
class PurchaseCancelSurveyThanks extends StatelessWidget {
  const PurchaseCancelSurveyThanks({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          L.thankYouForCooperation,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w600, fontSize: 17, color: TextColor.main),
        ),
        const SizedBox(height: 16),
        Text(
          L.feedbackUsage,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w300, fontSize: 14, color: TextColor.main),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
