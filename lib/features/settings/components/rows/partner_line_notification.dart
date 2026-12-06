import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/partner_line_notification/page.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_introduction_sheet.dart';
import 'package:pilll/provider/partner_line_link.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/environment.dart';

/// 設定の行を押した時に、パートナーへの LINE 通知の設定画面を開いてよいかを返す。
/// プレミアムかトライアル中なら開く。どちらでもなくても、パートナーとの連携が残っている
/// (partnerLineLinkedDateTime が null でない) なら、連携をやめられるように開く。
bool canOpenPartnerLineNotificationPage({
  required bool isTrial,
  required bool isPremium,
  required DateTime? partnerLineLinkedDateTime,
}) {
  return isTrial || isPremium || partnerLineLinkedDateTime != null;
}

/// 設定画面の、パートナーの LINE へ飲み忘れを知らせる機能の行。
/// 押した時に canOpenPartnerLineNotificationPage が true なら設定画面を開き、false ならプレミアムの紹介を表示する。
/// Remote Config の partnerLineNotificationEnabled が false の間は、開発用ビルドを除いて何も表示しない。
/// 表示しない時に区切り線だけが残らないよう、行の下の区切り線もこの Widget が持つ。
class PartnerLineNotificationRow extends HookConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(remoteConfigParameterProvider).partnerLineNotificationEnabled && !Environment.isDevelopment) {
      return const SizedBox.shrink();
    }
    // 連携の有無をサーバーに聞いている間か。待っている間に押し直されて、画面や紹介が重なって開くのを防ぐ
    final isCheckingPartnerLineLink = useRef(false);
    return Column(
      children: [
        ListTile(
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
          onTap: () async {
            analytics.logEvent(name: 'did_select_partner_line_notification');
            if (isCheckingPartnerLineLink.value) {
              return;
            }
            isCheckingPartnerLineLink.value = true;
            try {
              if (canOpenPartnerLineNotificationPage(
                isTrial: isTrial,
                isPremium: isPremium,
                // プレミアムでもトライアル中でもない時だけ、連携が残っているかをサーバーに聞く。聞けなかった時は連携なしとして扱う
                partnerLineLinkedDateTime:
                    isTrial || isPremium ? null : await ref.read(partnerLineLinkedDateTimeProvider.future).catchError((_) => null),
              )) {
                if (context.mounted) Navigator.of(context).push(PartnerLineNotificationPageRoute.route());
              } else {
                if (context.mounted) showPremiumIntroductionSheet(context, source: PaywallSource.settingsPartnerLineNotificationRow);
              }
            } finally {
              isCheckingPartnerLineLink.value = false;
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.only(left: 15, right: 15),
          child: Container(height: 1, color: AppColors.border),
        ),
      ],
    );
  }
}
