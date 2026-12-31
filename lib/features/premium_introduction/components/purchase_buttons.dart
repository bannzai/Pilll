import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/premium_introduction/components/lifetime_purchase_button.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/util/purchase_event_parameters.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/premium_complete_dialog.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/purchase_cancel_survey/purchase_cancel_survey_sheet.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PurchaseButtons extends HookConsumerWidget {
  final PaywallSource source;
  final OfferingType offeringType;
  final Package monthlyPackage;
  final Package annualPackage;
  // NOTE: ライフタイムプランは、iOSのみ実装
  final Package? lifetimePackage;
  final Package monthlyPremiumPackage;
  final ValueNotifier<bool> isLoading;
  final double? lifetimeDiscountRate;
  final Package? lifetimePremiumPackage;

  const PurchaseButtons({
    super.key,
    required this.source,
    required this.offeringType,
    required this.monthlyPackage,
    required this.annualPackage,
    required this.lifetimePackage,
    required this.monthlyPremiumPackage,
    required this.isLoading,
    required this.lifetimeDiscountRate,
    required this.lifetimePremiumPackage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchase = ref.watch(purchaseProvider);
    final lifetimePackage = this.lifetimePackage;

    return Column(
      children: [
        Row(
          children: [
            const Spacer(),
            MonthlyPurchaseButton(
              monthlyPackage: monthlyPackage,
              onTap: (monthlyPackage) async {
                analytics.logEvent(
                  name: 'pressed_monthly_purchase_button',
                  parameters: {'paywall_source': source.value},
                );
                await _purchase(context, ref, package: monthlyPackage, purchase: purchase, isSuggestedByCancelSurvey: false);
              },
            ),
            const SizedBox(width: 16),
            AnnualPurchaseButton(
              annualPackage: annualPackage,
              monthlyPackage: monthlyPackage,
              monthlyPremiumPackage: monthlyPremiumPackage,
              offeringType: offeringType,
              onTap: (annualPackage) async {
                analytics.logEvent(
                  name: 'pressed_annual_purchase_button',
                  parameters: {'paywall_source': source.value},
                );
                await _purchase(context, ref, package: annualPackage, purchase: purchase, isSuggestedByCancelSurvey: false);
              },
            ),
            const Spacer(),
          ],
        ),
        if (lifetimePackage != null) ...[
          const SizedBox(height: 10),
          LifetimePurchaseButton(
            lifetimePackage: lifetimePackage,
            lifetimePremiumPackage: lifetimePremiumPackage,
            discountRate: lifetimeDiscountRate,
            offeringType: offeringType,
            onTap: (lifetimePackage) async {
              analytics.logEvent(
                name: 'pressed_lifetime_purchase_button',
                parameters: {'paywall_source': source.value},
              );
              await _purchase(context, ref, package: lifetimePackage, purchase: purchase, isSuggestedByCancelSurvey: false);
            },
          ),
        ],
      ],
    );
  }

  /// [isSuggestedByCancelSurvey] は、取り消した理由を聞く画面で案内したプランの購入かどうか
  Future<void> _purchase(
    BuildContext context,
    WidgetRef ref, {
    required Package package,
    required Purchase purchase,
    required bool isSuggestedByCancelSurvey,
  }) async {
    if (isLoading.value) {
      return;
    }

    final bool isPurchased;
    isLoading.value = true;
    try {
      isPurchased = await purchase(package, source: source);
    } catch (error) {
      debugPrint('caused purchase error for $error');
      if (context.mounted) showErrorAlert(context, error);
      return;
    } finally {
      // 購入の反映で利用者がプレミアムになると、課金画面を残したままこのボタンだけが先に消える。
      // context.mounted を見て書き込みを飛ばすと、課金画面が読み込み中のまま操作できなくなるため、無条件で戻す
      isLoading.value = false;
    }

    if (isPurchased && isSuggestedByCancelSurvey) {
      analytics.logEvent(
        name: 'purchase_cancel_survey_plan_purchased',
        parameters: purchaseEventParameters(package: package, source: source),
      );
    }
    if (!context.mounted) {
      return;
    }
    if (isPurchased) {
      showDialog(
        context: context,
        builder: (_) {
          return PremiumCompleteDialog(
            onClose: () {
              Navigator.of(context).pop();
            },
          );
        },
      );
      return;
    }

    final suggestedPackage = await showPurchaseCancelSurveySheet(
      context,
      ref,
      cancelledPackage: package,
      suggestedPackage: switch (package.packageType) {
        PackageType.monthly => annualPackage,
        PackageType.annual => monthlyPackage,
        // 買い切りの売上を月額・年額に置き換えないため、買い切りを取り消した人には別のプランを案内しない
        _ => null,
      },
      source: source,
    );
    if (suggestedPackage != null && context.mounted) {
      await _purchase(context, ref, package: suggestedPackage, purchase: purchase, isSuggestedByCancelSurvey: true);
    }
  }
}
