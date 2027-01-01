import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/premium_introduction/components/lifetime_purchase_button.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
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
        // NOTE: 訳文の長い言語では2つのボタンの自然な幅の合計が画面の幅を超える。
        // 月額と年額を同じ文字の大きさで読み比べられるように、ボタンごとではなく行をまとめて縮める
        _MarginWhenShrunk(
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
                      await _purchase(context, ref, package: monthlyPackage, purchase: purchase);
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
                      await _purchase(context, ref, package: annualPackage, purchase: purchase);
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
              await _purchase(context, ref, package: lifetimePackage, purchase: purchase);
            },
          ),
        ],
      ],
    );
  }

  Future<void> _purchase(
    BuildContext context,
    WidgetRef ref, {
    required Package package,
    required Purchase purchase,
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
      isLoading.value = false;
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

    await showPurchaseCancelSurveySheet(context, ref, cancelledPackage: package, source: source);
  }
}

/// [child] が自然な幅では入りきらず縮む時だけ、左右に付ける余白。
///
/// 入りきる時は余白を付けない。常に余白を付けると、狭い画面で、余白が無ければ入りきる行まで縮む
class _MarginWhenShrunk extends SingleChildRenderObjectWidget {
  const _MarginWhenShrunk({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMarginWhenShrunk();
}

/// [_MarginWhenShrunk] の配置。子の自然な幅は配置の前にしか比べられないため、Widget の組み合わせではなく RenderObject で決める
class _RenderMarginWhenShrunk extends RenderShiftedBox {
  _RenderMarginWhenShrunk() : super(null);

  /// 縮む時に左右それぞれに付ける余白。
  ///
  /// 割引の札の幅は行の幅に数えないため、札が行より長いと行の始まりより外へ出る。
  /// 1 文字の幅が実機より広い flutter_test の既定のフォントで、札が最も長いキルギス語でも画面に収まる値
  static const double _margin = 22;

  /// [constraints] の幅に子の自然な幅が入りきらない時は [_margin] を、入りきる時は 0 を左右の余白にして返す
  EdgeInsets _padding(BoxConstraints constraints) => EdgeInsets.symmetric(
        horizontal: child!.getMaxIntrinsicWidth(double.infinity) > constraints.maxWidth ? _margin : 0,
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final padding = _padding(constraints);
    return constraints.constrain(padding.inflateSize(child!.getDryLayout(constraints.deflate(padding))));
  }

  @override
  void performLayout() {
    final padding = _padding(constraints);
    child!.layout(constraints.deflate(padding), parentUsesSize: true);
    (child!.parentData! as BoxParentData).offset = padding.topLeft;
    size = constraints.constrain(padding.inflateSize(child!.size));
  }
}
