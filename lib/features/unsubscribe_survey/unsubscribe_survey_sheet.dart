import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/sheet/sheet_close_button.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/inquiry/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/unsubscribe_survey/provider.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_reason.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:url_launcher/url_launcher.dart';

/// 自動更新を止めた理由を聞くシートを開く。[productIdentifier] は止めたプランの商品 ID で、記録にだけ使う
Future<void> showUnsubscribeSurveySheet(BuildContext context, {required String productIdentifier}) {
  analytics.logEvent(
    name: 'unsubscribe_survey_viewed',
    parameters: {'product_identifier': productIdentifier},
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.white,
    builder: (_) => UnsubscribeSurveySheet(productIdentifier: productIdentifier),
  );
}

/// 自動更新を止めた理由の選択肢を出し、選んだ後は理由に合わせた案内に切り替わるシート
class UnsubscribeSurveySheet extends HookWidget {
  /// 自動更新を止めたプランの商品 ID。記録にだけ使う
  final String productIdentifier;

  const UnsubscribeSurveySheet({super.key, required this.productIdentifier});

  @override
  Widget build(BuildContext context) {
    final selectedReason = useState<UnsubscribeReason?>(null);
    final selectedReasonValue = selectedReason.value;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetCloseButton(),
            if (selectedReasonValue == null)
              UnsubscribeReasonList(productIdentifier: productIdentifier, selectedReason: selectedReason)
            else
              UnsubscribeSurveyGuidance(productIdentifier: productIdentifier, reason: selectedReasonValue),
          ],
        ),
      ),
    );
  }
}

/// 自動更新を止めた理由の選択肢の一覧。選んだ理由を記録し、[selectedReason] に入れる
class UnsubscribeReasonList extends StatelessWidget {
  /// 自動更新を止めたプランの商品 ID。記録にだけ使う
  final String productIdentifier;

  /// 選んだ理由。まだ選んでいない時は null
  final ValueNotifier<UnsubscribeReason?> selectedReason;

  const UnsubscribeReasonList({super.key, required this.productIdentifier, required this.selectedReason});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L.unsubscribeSurveyTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w600, fontSize: 17, color: TextColor.main),
        ),
        const SizedBox(height: 16),
        for (final reason in UnsubscribeReason.values) ...[
          AppOutlinedButton(
            text: reason.label,
            onPressed: () async {
              analytics.logEvent(
                name: 'unsubscribe_survey_reason_selected',
                parameters: {'reason': reason.value, 'product_identifier': productIdentifier},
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

/// [reason] に合わせた案内と、ストアの定期購入の管理画面を開くボタン。使いにくい所や不具合があった人には、お問い合わせのボタンも出す
class UnsubscribeSurveyGuidance extends StatelessWidget {
  /// 自動更新を止めたプランの商品 ID。記録にだけ使う
  final String productIdentifier;

  /// 利用者が選んだ理由
  final UnsubscribeReason reason;

  const UnsubscribeSurveyGuidance({super.key, required this.productIdentifier, required this.reason});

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
          reason.guidance,
          style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w400, fontSize: 14, color: TextColor.main),
        ),
        const SizedBox(height: 24),
        if (reason == UnsubscribeReason.trouble) ...[
          PrimaryButton(
            text: L.contactUs,
            onPressed: () async {
              analytics.logEvent(
                name: 'unsubscribe_survey_inquiry_pressed',
                parameters: {'product_identifier': productIdentifier},
              );
              // お問い合わせを閉じた後に、答え終わったシートへ戻らないよう、シートと置き換える
              unawaited(Navigator.of(context).pushReplacement(InquiryPageRoute.route()));
            },
          ),
          const SizedBox(height: 16),
          AppOutlinedButton(text: L.unsubscribeSurveyOpenManagement, onPressed: () => _openManagement(context)),
        ] else
          PrimaryButton(text: L.unsubscribeSurveyOpenManagement, onPressed: () => _openManagement(context)),
      ],
    );
  }

  /// 契約したストアの定期購入の管理画面を開く。開けない時はエラーのダイアログを出す
  Future<void> _openManagement(BuildContext context) async {
    analytics.logEvent(
      name: 'unsubscribe_survey_manage_pressed',
      parameters: {'reason': reason.value, 'product_identifier': productIdentifier},
    );
    try {
      // launchUrl は、開けなかった時に例外ではなく false を返すことがある
      if (!await launchUrl(Uri.parse(await fetchSubscriptionManagementURL()), mode: LaunchMode.externalApplication)) {
        throw Exception('failed to open the subscription management page');
      }
    } catch (error, stack) {
      errorLogger.recordError(error, stack);
      if (context.mounted) showErrorAlert(context, L.unexpectedErrorOccurred);
    }
  }
}
