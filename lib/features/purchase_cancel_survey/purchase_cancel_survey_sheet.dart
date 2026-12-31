import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/sheet/survey_sheet.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/util/purchase_event_parameters.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_reason.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 購入の確認画面で取り消した人に、この端末で 1 回だけ理由を聞く。
///
/// 呼び出しと同じ処理の中でシートを開き、開くまでの間に別の購入やほかの画面が割り込まない。
Future<void> showPurchaseCancelSurveySheet(
  BuildContext context,
  WidgetRef ref, {
  required Package cancelledPackage,
  required PaywallSource source,
}) async {
  if (!ref.read(remoteConfigParameterProvider).purchaseCancelSurveyEnabled) {
    return;
  }
  if (ref.read(boolSharedPreferencesProvider(BoolKey.purchaseCancelSurveyShown)).value == true) {
    return;
  }
  unawaited(ref.read(boolSharedPreferencesProvider(BoolKey.purchaseCancelSurveyShown).notifier).set(true));

  analytics.logEvent(
    name: 'purchase_cancel_survey_viewed',
    parameters: purchaseEventParameters(package: cancelledPackage, source: source),
  );
  await showSurveySheet(
    context,
    sheet: PurchaseCancelSurveySheet(
      cancelledPackage: cancelledPackage,
      source: source,
    ),
  );
}

/// 取り消した理由の選択肢を出し、選んだ後はお礼に切り替わるシート
class PurchaseCancelSurveySheet extends HookWidget {
  /// 購入の確認画面で取り消したプラン。出す選択肢を決めるのと、記録に使う
  final Package cancelledPackage;

  /// 取り消した課金画面の入口。記録にだけ使う
  final PaywallSource source;

  const PurchaseCancelSurveySheet({
    super.key,
    required this.cancelledPackage,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final selectedReason = useState<PurchaseCancelReason?>(null);

    return SurveySheetFrame(
      content: selectedReason.value == null
          ? PurchaseCancelReasonList(cancelledPackage: cancelledPackage, source: source, selectedReason: selectedReason)
          : const PurchaseCancelSurveyThanks(),
    );
  }
}

/// 取り消した理由の選択肢の一覧。選んだ理由を記録し、[selectedReason] に入れる
class PurchaseCancelReasonList extends StatelessWidget {
  /// 購入の確認画面で取り消したプラン。出す選択肢を決めるのと、記録に使う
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
        for (final reason in PurchaseCancelReason.choices(cancelledPackageType: cancelledPackage.packageType)) ...[
          AppOutlinedButton(
            text: reason.label,
            onPressed: () async {
              analytics.logEvent(
                name: 'purchase_cancel_survey_reason_selected',
                parameters: {
                  'reason': reason.value,
                  ...purchaseEventParameters(package: cancelledPackage, source: source),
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

/// 理由を選んだ後に出すお礼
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
