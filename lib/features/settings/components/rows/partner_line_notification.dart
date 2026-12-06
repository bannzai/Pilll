import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/partner_line_notification/page.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_introduction_sheet.dart';
import 'package:pilll/utils/analytics.dart';

/// 設定画面の、パートナーの LINE へ飲み忘れを知らせる機能の行。
/// プレミアムかトライアル中ならその設定画面を開き、どちらでもなければプレミアムの紹介を表示する。
class PartnerLineNotificationRow extends StatelessWidget {
  /// ユーザーがトライアル中か
  final bool isTrial;

  /// ユーザーがプレミアムか
  final bool isPremium;

  const PartnerLineNotificationRow({
    super.key,
    required this.isTrial,
    required this.isPremium,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 9,
      title: Row(
        children: [
          Flexible(
            child: Text(
              L.partnerLineNotificationTitle,
              style: const TextStyle(
                fontFamily: FontFamily.roboto,
                fontWeight: FontWeight.w300,
                fontSize: 16,
              ),
            ),
          ),
          if (!isPremium) ...[const SizedBox(width: 8), const PremiumBadge()],
        ],
      ),
      subtitle: Text(
        L.partnerLineNotificationRowDescription,
        style: const TextStyle(
          fontFamily: FontFamily.japanese,
          fontWeight: FontWeight.w300,
          fontSize: 14,
        ),
      ),
      onTap: () {
        analytics.logEvent(name: 'did_select_partner_line_notification');
        if (isTrial || isPremium) {
          Navigator.of(context).push(PartnerLineNotificationPageRoute.route());
        } else {
          showPremiumIntroductionSheet(context, source: PaywallSource.settingsPartnerLineNotificationRow);
        }
      },
    );
  }
}
