import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/feature_appeal/feature_appeal_bars_container.dart';
import 'package:pilll/features/lifetime_offer/lifetime_offer_copy_variant.dart';
import 'package:pilll/features/lifetime_offer/provider.dart';
import 'package:pilll/features/record/components/announcement_bar/components/admob.dart';
import 'package:pilll/features/record/components/announcement_bar/components/lifetime_offer.dart';
import 'package:pilll/features/record/components/announcement_bar/components/special_offering.dart';
import 'package:pilll/features/record/components/announcement_bar/components/special_offering2.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/pilll_ads.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/premium_introduction_sheet.dart';
import 'package:pilll/features/premium_introduction/util/discount_deadline.dart';
import 'package:pilll/features/record/components/announcement_bar/components/discount_price_deadline.dart';
import 'package:pilll/features/record/components/announcement_bar/components/ended_pill_sheet.dart';
import 'package:pilll/features/record/components/announcement_bar/components/lifetime_subscription_warning.dart';
import 'package:pilll/features/record/components/announcement_bar/components/pilll_ads.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/features/record/components/announcement_bar/components/premium_trial_limit.dart';
import 'package:pilll/features/record/components/announcement_bar/components/recommend_signup_general.dart';
import 'package:pilll/features/record/components/announcement_bar/components/recommend_signup_premium.dart';
import 'package:pilll/features/record/components/announcement_bar/components/rest_duration.dart';
import 'package:pilll/provider/locale.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/provider/app_is_released.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AnnouncementBar extends HookConsumerWidget {
  const AnnouncementBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharedPreferences = ref.watch(sharedPreferencesProvider);
    final featureAppealDismissedToday = useState(
      FeatureAppealBarsContainer.wasDismissedToday(sharedPreferences: sharedPreferences),
    );
    final body = _body(context, ref, featureAppealDismissedToday: featureAppealDismissedToday, sharedPreferences: sharedPreferences);
    if (body != null) {
      return body;
    }

    return Container();
  }

  Widget? _body(
    BuildContext context,
    WidgetRef ref, {
    required ValueNotifier<bool> featureAppealDismissedToday,
    required SharedPreferences sharedPreferences,
  }) {
    final remoteConfigParameter = ref.watch(remoteConfigParameterProvider);
    final latestPillSheetGroup = ref.watch(latestPillSheetGroupProvider).valueOrNull;
    final firebaseAuthUser = ref.watch(firebaseUserStateProvider).valueOrNull;
    final user = ref.watch(userProvider).valueOrNull;
    final isLinkedLoginProvider = ref.watch(isLinkedProvider);
    final discountEntitlementDeadlineDate = user?.discountEntitlementDeadlineDate;
    final hiddenCountdownDiscountDeadline = ref.watch(
      hiddenCountdownDiscountDeadlineProvider(
        discountEntitlementDeadlineDate: discountEntitlementDeadlineDate,
      ),
    );
    final isJaLocale = ref.watch(isJaLocaleProvider);
    final pilllAdsAsync = ref.watch(pilllAdsProvider);
    final pilllAds = pilllAdsAsync.asData?.value;
    final appIsReleasedAsync = ref.watch(appIsReleasedProvider);
    final appIsReleased = appIsReleasedAsync.asData?.value == true;
    final specialOfferingIsClosed = useState(
      sharedPreferences.getBool(BoolKey.specialOfferingIsClosed) ?? false,
    );
    final specialOfferingIsClosed2 = useState(
      sharedPreferences.getBool(BoolKey.specialOfferingIsClosed2) ?? false,
    );
    final lifetimeSubscriptionWarningIsClosed = useState(
      sharedPreferences.getBool(BoolKey.lifetimeSubscriptionWarningIsClosed) ?? false,
    );
    final lifetimePurchaseStatus = ref.watch(isLifetimePurchasedProvider);
    final shouldShowLifetimeOffer = ref.watch(shouldShowLifetimeOfferProvider);
    final isMonthly300Offer = ref.watch(isMonthly300OfferProvider);

    final historiesAsync = ref.watch(
      pillSheetModifiedHistoriesWithRangeProvider(
        begin: today().subtract(const Duration(days: 30)),
        end: today(),
      ),
    );
    final histories = historiesAsync.asData?.value ?? [];
    final missedDays = missedPillDays(histories: histories, maxDate: today());

    useEffect(() {
      specialOfferingIsClosed.addListener(() {
        sharedPreferences.setBool(
          BoolKey.specialOfferingIsClosed,
          specialOfferingIsClosed.value,
        );
      });
      specialOfferingIsClosed2.addListener(() {
        sharedPreferences.setBool(
          BoolKey.specialOfferingIsClosed2,
          specialOfferingIsClosed2.value,
        );
      });
      lifetimeSubscriptionWarningIsClosed.addListener(() {
        sharedPreferences.setBool(
          BoolKey.lifetimeSubscriptionWarningIsClosed,
          lifetimeSubscriptionWarningIsClosed.value,
        );
      });
      return null;
    }, []);

    // Test code 安定したら消す
    // DateTime? userBeginDate;
    // if (kDebugMode) {
    //   userBeginDate = DateTime(2023, 1, 1);
    // } else {
    //   userBeginDate = firebaseAuthUser?.metadata.creationTime;
    // }
    final userBeginDate = firebaseAuthUser?.metadata.creationTime;

    final pilllAdsIsAvailableInLocale = kDebugMode || isJaLocale;
    final isAdsDisabled = () {
      if (!pilllAdsIsAvailableInLocale) {
        return true;
      }
      if (pilllAds == null) {
        return true;
      }
      return now().isBefore(pilllAds.startDateTime) || now().isAfter(pilllAds.endDateTime);
    }();

    if (user == null) {
      return Container();
    }

    // NOTE: アプリがリリースされていない場合 & ユーザーがプレミアムでない場合は広告を表示する
    if (!user.isPremium && Environment.flavor == Flavor.PRODUCTION) {
      // ストアの公開状況の取得中 (最大 8 秒) に AdMob を出すと、公開済みの版では取得後にほかの告知へ差し替わり、
      // リクエストした広告が表示されないまま破棄される。トライアル中のユーザーにも広告が出てしまうため、取得が終わるまで何も出さない
      if (_isWaitingFirstValue(appIsReleasedAsync)) {
        return null;
      }
      if (!appIsReleased) {
        return const AdMob();
      }
    }

    if (!user.isPremium) {
      // 運営が付与した買い切りオファーの期限内は、トライアル中でも、トライアルの案内・トライアル終了後の割引の期限表示 (DiscountPriceDeadline)・ピルシート終了・純広告より先に出す。
      // 付与はオファーを出し直すために運営がその利用者を選んだもので、期限が短く、起動時の自動モーダルも出さないため、ほかのバーに隠れると利用者が買い切りの画面に進めない (owner の決定: https://github.com/bannzai/Pilll/issues/2259#issuecomment-7894973784)
      if (ref.watch(isLifetimeOfferGrantedProvider) && shouldShowLifetimeOffer) {
        return LifetimeOfferAnnouncementBar(
          copyVariant: LifetimeOfferCopyVariant.fromString(remoteConfigParameter.lifetimeOfferCopyVariant),
          isMonthly300Offer: isMonthly300Offer!,
        );
      }

      if (user.hasDiscountEntitlement) {
        if (!user.isTrial) {
          if (discountEntitlementDeadlineDate != null) {
            if (!hiddenCountdownDiscountDeadline) {
              return DiscountPriceDeadline(
                user: user,
                discountEntitlementDeadlineDate: discountEntitlementDeadlineDate,
                onTap: () {
                  analytics.logEvent(name: 'pressed_discount_announcement_bar');
                  showPremiumIntroductionSheet(context, source: PaywallSource.discountAnnouncementBar);
                },
              );
            }
          }
        }
      }

      if (latestPillSheetGroup != null && latestPillSheetGroup.activePillSheet == null) {
        // ピルシートグループが存在していてactivedPillSheetが無い場合はピルシート終了が何かしらの理由がなくなったと見なし終了表示にする
        return EndedPillSheet(isPremium: user.isPremium, isTrial: user.isTrial);
      }

      if (user.isTrial) {
        final remainingTrialDays = PremiumTrialLimitAnnouncementBar.remainingTrialDays(user);
        if (remainingTrialDays != null && remainingTrialDays <= 10) {
          return PremiumTrialLimitAnnouncementBar(
            premiumTrialLimit: PremiumTrialLimitAnnouncementBar.premiumTrialLimitMessage(user)!,
          );
        }

        if (FeatureAppealBarsContainer.hasAnyCandidate(
              sharedPreferences: sharedPreferences,
              appIsReleased: appIsReleased,
            ) &&
            !featureAppealDismissedToday.value) {
          return FeatureAppealBarsContainer(appIsReleased: appIsReleased, dismissedToday: featureAppealDismissedToday);
        }

        if (!isLinkedLoginProvider) {
          return const RecommendSignupGeneralAnnouncementBar();
        }

        final premiumTrialLimit = PremiumTrialLimitAnnouncementBar.premiumTrialLimitMessage(user);
        if (premiumTrialLimit != null) {
          return PremiumTrialLimitAnnouncementBar(
            premiumTrialLimit: premiumTrialLimit,
          );
        }
      }

      if (!user.isTrial) {
        // !isPremium && !isTrial

        if (!isAdsDisabled && pilllAds != null) {
          return PilllAdsAnnouncementBar(
            pilllAds: pilllAds,
            onClose: () => showPremiumIntroductionSheet(context, source: PaywallSource.pilllAdsAnnouncementBarClose),
          );
        }

        if (shouldShowLifetimeOffer) {
          return LifetimeOfferAnnouncementBar(
            copyVariant: LifetimeOfferCopyVariant.fromString(remoteConfigParameter.lifetimeOfferCopyVariant),
            isMonthly300Offer: isMonthly300Offer!,
          );
        }

        final isInSpecialOfferingPeriod = userBeginDate != null &&
            daysBetween(userBeginDate, today()) >= remoteConfigParameter.specialOfferingUserCreationDateTimeOffset &&
            !specialOfferingIsClosed.value;
        if (isInSpecialOfferingPeriod && ref.watch(isAnnualSpecialOfferingCheaperProvider)) {
          return SpecialOfferingAnnouncementBar(
            specialOfferingIsClosed: specialOfferingIsClosed,
          );
        }

        final isInSpecialOffering2Period = userBeginDate != null &&
            daysBetween(userBeginDate, today()) >= remoteConfigParameter.specialOfferingUserCreationDateTimeOffsetSince &&
            daysBetween(userBeginDate, today()) <= remoteConfigParameter.specialOfferingUserCreationDateTimeOffsetUntil &&
            !specialOfferingIsClosed2.value;
        if (isInSpecialOffering2Period && missedDays >= 1 && ref.watch(isMonthlySpecialOfferingCheaperProvider)) {
          return SpecialOfferingAnnouncementBar2(
            specialOfferingIsClosed2: specialOfferingIsClosed2,
            missedDays: missedDays,
            useAlternativeText: remoteConfigParameter.specialOffering2UseAlternativeText,
          );
        }

        // AdMob より先に判定する告知の材料を読み込んでいる間に AdMob を出すと、読み込み後にその告知へ差し替わり、
        // リクエストした広告が表示されないまま破棄されるため、読み込みが終わるまで何も出さない
        if (pilllAdsIsAvailableInLocale && _isWaitingFirstValue(pilllAdsAsync)) {
          return null;
        }
        if (isInSpecialOffering2Period && _isWaitingFirstValue(historiesAsync)) {
          return null;
        }
        if ((isInSpecialOfferingPeriod || (isInSpecialOffering2Period && missedDays >= 1)) &&
            _isWaitingFirstValue(ref.watch(purchaseOfferingsProvider))) {
          return null;
        }
        // 買い切りを買っている時と購入状況を取得できなかった時は、買い切りオファーを出さない (shouldShowLifetimeOfferProvider) ため待たない
        if (remoteConfigParameter.lifetimeOfferEnabled &&
            !lifetimePurchaseStatus.hasError &&
            lifetimePurchaseStatus.valueOrNull != true &&
            (_isWaitingFirstValue(lifetimePurchaseStatus) ||
                _isWaitingFirstValue(ref.watch(purchaseOfferingsProvider)) ||
                // 運営が付与した買い切りオファー (isLifetimeOfferGrantedProvider) の期限内は、利用日数によらずオファーを出す
                _isWaitingFirstValue(ref.watch(lifetimeOfferEntitlementExpirationDateProvider)) ||
                // 月額 300 円オファーの判定 (isMonthly300OfferProvider) は、利用日数が分かっていて null の時だけ購入履歴の読み込みを待っている。
                // それ以外で購入履歴を読むと、オファーの対象外のユーザーにも RevenueCat への問い合わせが増える。
                // 割引の Offering にオファーのパッケージが無ければ、購入履歴によらずオファーを出さないため待たない
                (isMonthly300Offer == null &&
                    ref.watch(lifetimeOfferUsageDaysProvider) != null &&
                    (ref.watch(lifetimeDiscountPackageProvider) != null || ref.watch(monthlyDiscountPackageProvider) != null) &&
                    _isWaitingFirstValue(ref.watch(hasPurchasedAnyProductProvider))))) {
          return null;
        }
        return const AdMob();
      }
    } else {
      // user.isPremium

      // 1. lifetime購入者向けサブスク解約警告 (最優先)
      final isLifetimePurchased = lifetimePurchaseStatus.asData?.value ?? false;
      if (isLifetimePurchased && !lifetimeSubscriptionWarningIsClosed.value) {
        return LifetimeSubscriptionWarningAnnouncementBar(
          isClosed: lifetimeSubscriptionWarningIsClosed,
        );
      }

      // 買い切りオファーは課金/非課金問わず全ユーザー対象のためプレミアム側にも表示する
      if (shouldShowLifetimeOffer) {
        return LifetimeOfferAnnouncementBar(
          copyVariant: LifetimeOfferCopyVariant.fromString(remoteConfigParameter.lifetimeOfferCopyVariant),
          isMonthly300Offer: isMonthly300Offer!,
        );
      }

      // 2. アカウント登録推奨
      if (!isLinkedLoginProvider) {
        return const RecommendSignupForPremiumAnnouncementBar();
      }

      final restDurationNotification = RestDurationAnnouncementBar.retrieveRestDurationNotification(
        latestPillSheetGroup: latestPillSheetGroup,
      );
      if (restDurationNotification != null) {
        return RestDurationAnnouncementBar(
          restDurationNotification: restDurationNotification,
        );
      }

      if (latestPillSheetGroup != null && latestPillSheetGroup.activePillSheet == null) {
        // ピルシートグループが存在していてactivedPillSheetが無い場合はピルシート終了が何かしらの理由がなくなったと見なし終了表示にする
        return EndedPillSheet(isPremium: user.isPremium, isTrial: user.isTrial);
      }

      if (FeatureAppealBarsContainer.hasAnyCandidate(
            sharedPreferences: sharedPreferences,
            appIsReleased: appIsReleased,
          ) &&
          !featureAppealDismissedToday.value) {
        return FeatureAppealBarsContainer(appIsReleased: appIsReleased, dismissedToday: featureAppealDismissedToday);
      }
    }

    return null;
  }
}

/// 最初の値もエラーもまだ届いていない (読み込み中で、前の値も無い) かどうか
bool _isWaitingFirstValue(AsyncValue<Object?> value) => !value.hasValue && !value.hasError;
