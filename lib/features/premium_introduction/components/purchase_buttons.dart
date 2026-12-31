import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/premium_introduction/components/lifetime_purchase_button.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/premium_complete_dialog.dart';
import 'package:pilll/features/error/error_alert.dart';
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
        // NOTE: 訳文の長い言語では2つのボタンの自然な幅の合計が画面の幅を超える。
        // 月額と年額を同じ文字の大きさで読み比べられるように、ボタンごとではなく行をまとめて縮める
        Padding(
          // 22は、幅360の画面で日本語の行(幅316)が縮まない最大の値。
          // 割引の札が長い言語では、札が行の始まりより外へ出るため、その分の余白も兼ねる
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  MonthlyPurchaseButton(
                    monthlyPackage: monthlyPackage,
                    onTap: (monthlyPackage) async {
                      analytics.logEvent(
                        name: 'pressed_monthly_purchase_button',
                        parameters: {'paywall_source': source.value},
                      );
                      await _purchase(context, monthlyPackage, purchase);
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
                      await _purchase(context, annualPackage, purchase);
                    },
                  ),
                ],
              ),
            ),
          ),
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
              await _purchase(context, lifetimePackage, purchase);
            },
          ),
        ],
      ],
    );
  }

  Future<void> _purchase(
    BuildContext context,
    Package package,
    Purchase purchase,
  ) async {
    if (isLoading.value) {
      return;
    }

    isLoading.value = true;
    try {
      final shouldShowCompleteDialog = await purchase(package, source: source);
      if (shouldShowCompleteDialog) {
        // ignore: use_build_context_synchronously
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
      }
    } catch (error) {
      debugPrint('caused purchase error for $error');
      if (context.mounted) showErrorAlert(context, error);
    } finally {
      isLoading.value = false;
    }
  }
}
