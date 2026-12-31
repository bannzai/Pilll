import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/lifetime_offer/lifetime_offer_copy_variant.dart';
import 'package:pilll/features/lifetime_offer/page.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/root/resolver/show_paywall_on_app_launch.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';

/// アプリ起動時に買い切りオファーのモーダルを周期（利用開始からの経過年数）ごとに1回だけ自動表示するResolver
///
/// 表示条件は shouldShowLifetimeOfferProvider に従う。表示済みかどうかは
/// 周期番号付きのキー（lifetimeOfferAutoModalShownKey）で永続化し、翌年の周期では再度1回表示する。
/// 運営が付与した買い切りオファー（isLifetimeOfferGrantedProvider）の期限内は、その周期の表示済みフラグを消費しないよう自動表示しない。
/// 起動中に付与の期限を過ぎた時も、その起動では自動表示せず、次回以降の起動での表示に回す。
class ShowLifetimeOfferOnAppLaunch extends HookConsumerWidget {
  final Widget Function(BuildContext) builder;
  const ShowLifetimeOfferOnAppLaunch({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shouldShowLifetimeOffer = ref.watch(shouldShowLifetimeOfferProvider);
    // 付与の期限内にお知らせバーから開いたオファー画面（購入の処理中を含む）に、期限切れを契機とした自動モーダルが重なるのを避ける
    final wasLifetimeOfferGranted = useRef(false);
    if (ref.watch(isLifetimeOfferGrantedProvider)) {
      wasLifetimeOfferGranted.value = true;
    }
    final isMonthly300Offer = ref.watch(isMonthly300OfferProvider);
    // 周期番号が確定するまで（null）はshouldShowLifetimeOfferがfalseのため、仮のキー(cycle: 0)が使われることはない
    final lifetimeOfferCycle = ref.watch(lifetimeOfferCycleProvider);
    final lifetimeOfferAutoModalShown = ref.watch(
      boolSharedPreferencesProvider(lifetimeOfferAutoModalShownKey(cycle: lifetimeOfferCycle ?? 0)),
    );
    final lifetimeOfferAutoModalShownNotifier = ref.watch(
      boolSharedPreferencesProvider(
        lifetimeOfferAutoModalShownKey(cycle: lifetimeOfferCycle ?? 0),
      ).notifier,
    );
    // 起動時ペイウォールが表示された起動ではモーダルの二重表示を避け、次回以降の起動での表示に回す
    final shownPaywallOnThisAppLaunch = ref.watch(shownPaywallOnThisAppLaunchProvider);

    useEffect(() {
      // shouldShowLifetimeOfferProvider はRevenueCat等の非同期取得の完了後にtrueへ変わるため、
      // マウント時1回ではなく値の変化を契機に判定する
      if (shouldShowLifetimeOffer && !wasLifetimeOfferGranted.value && !shownPaywallOnThisAppLaunch && lifetimeOfferAutoModalShown.value != true) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          // フレーム描画前にunmountされた場合、モーダルを一度も表示しないまま表示済みフラグだけが永続化され
          // 二度と表示されなくなるため、フラグを立てる前にmountedを確認する
          if (!context.mounted) {
            return;
          }
          // callback 予約後に別の起動時自動モーダル（ピルシート終了ダイアログ等）が表示された場合に
          // 重ならないよう、表示直前に共有フラグを再確認する
          if (ref.read(shownPaywallOnThisAppLaunchProvider)) {
            return;
          }
          // 同一起動で後続の起動時自動モーダル（ピルシート終了ダイアログ等）が重ねて表示されないよう共有フラグを立てる
          ref.read(shownPaywallOnThisAppLaunchProvider.notifier).state = true;
          // 表示期限の起点となる初回表示時刻を記録する
          await setLifetimeOfferFirstDisplayedDateTimeIfAbsent(ref);
          // 表示条件の再評価等でcallbackが複数回走っても二重表示しないよう、表示前にフラグを立てる
          await lifetimeOfferAutoModalShownNotifier.set(true);
          if (context.mounted) {
            await showLifetimeOfferPage(
              context,
              source: PaywallSource.lifetimeOfferAppLaunch,
              copyVariant: LifetimeOfferCopyVariant.fromString(ref.read(remoteConfigParameterProvider).lifetimeOfferCopyVariant),
              isMonthly300Offer: isMonthly300Offer!,
            );
          }
        });
      }
      return null;
    }, [shouldShowLifetimeOffer]);

    return builder(context);
  }
}
