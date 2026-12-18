import 'dart:io';

import 'package:async_value_group/async_value_group.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/settings/components/rows/alarm_kit.dart';
import 'package:pilll/features/settings/components/rows/critical_alert.dart';
import 'package:pilll/features/settings/components/rows/debug_row.dart';
import 'package:pilll/features/settings/components/rows/create_ended_before_pill_sheet_group_for_debug.dart';
import 'package:pilll/features/settings/components/rows/admob_list_row.dart';
import 'package:pilll/features/settings/components/rows/debug_app_language_row.dart';
import 'package:pilll/features/settings/components/rows/feature_appeal_announcement_bar_list_row.dart';
import 'package:pilll/features/settings/components/rows/feature_appeal_help_page_list_row.dart';
import 'package:pilll/features/settings/components/rows/first_weekday.dart';
import 'package:pilll/features/settings/components/rows/end_trial_for_debug.dart';
import 'package:pilll/features/settings/components/rows/lifetime_offer_paywall_row.dart';
import 'package:pilll/provider/customer_info.dart';
import 'package:pilll/provider/user.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/features/settings/components/rows/creating_new_pillsheet.dart';
import 'package:pilll/features/settings/components/rows/health_care.dart';
import 'package:pilll/features/settings/components/rows/menstruation.dart';
import 'package:pilll/features/settings/components/rows/account_link.dart';
import 'package:pilll/features/settings/components/rows/list_explain.dart';
import 'package:pilll/features/settings/components/rows/reminder_notification_customize_word.dart';
import 'package:pilll/features/settings/components/rows/notification_in_rest_duration.dart';
import 'package:pilll/features/settings/components/rows/notification_time.dart';
import 'package:pilll/features/settings/components/rows/oss_license.dart';
import 'package:pilll/features/settings/components/rows/pill_sheet_remove.dart';
import 'package:pilll/features/settings/components/rows/premium_introduction.dart';
import 'package:pilll/features/settings/components/rows/quick_record.dart';
import 'package:pilll/features/settings/components/rows/toggle_reminder_notification.dart';
import 'package:pilll/features/settings/components/rows/today_pill_number.dart';
import 'package:pilll/features/settings/components/setting_section_title.dart';
import 'package:pilll/features/settings/provider.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/error/page.dart';
import 'package:pilll/features/inquiry/page.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/root.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'components/rows/about_churn.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

enum SettingSection {
  account,
  premium,
  pill,
  notification,
  menstruation,
  other,
  developer,
}

class SettingPage extends HookConsumerWidget {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useAutomaticKeepAlive(wantKeepAlive: true);

    return AsyncValueGroup.group5(
      ref.watch(userProvider),
      ref.watch(settingProvider),
      ref.watch(latestPillSheetGroupProvider),
      ref.watch(isHealthDataAvailableProvider),
      ref.watch(customerInfoProvider),
    ).when(
      data: (data) {
        return SettingPageBody(
          user: data.$1,
          setting: data.$2,
          latestPillSheetGroup: data.$3,
          isHealthDataAvailable: data.$4,
          customerInfo: data.$5,
        );
      },
      error: (error, _) => UniversalErrorPage(
        error: error,
        child: null,
        reload: () => ref.refresh(refreshAppProvider),
      ),
      loading: () => const ScaffoldIndicator(),
    );
  }
}

class SettingPageBody extends StatelessWidget {
  final User user;
  final Setting setting;
  final PillSheetGroup? latestPillSheetGroup;
  final bool isHealthDataAvailable;

  /// ログイン中のユーザーの RevenueCat の CustomerInfo。プレミアム・トライアルの表示の判定に使う
  final CustomerInfo customerInfo;

  const SettingPageBody({
    super.key,
    required this.user,
    required this.setting,
    required this.latestPillSheetGroup,
    required this.isHealthDataAvailable,
    required this.customerInfo,
  });

  @override
  Widget build(BuildContext context) {
    final pillSheetGroup = latestPillSheetGroup;
    final activePillSheet = pillSheetGroup?.activePillSheet;
    // identifier: 翻訳の画面比較の撮影フロー (.maestro/flows/translation_screenshot/capture.yaml) が
    // タブの切り替えの途中ではなく設定画面の表示を待ってから撮るため
    return Semantics(
      identifier: 'settings_page_body',
      child: horizontalSafeAreaPage(
        scaffold: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(L.settings, style: const TextStyle(color: TextColor.main)),
            backgroundColor: AppColors.white,
          ),
          body: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: ListView.builder(
              itemBuilder: (BuildContext context, int index) {
                return HookBuilder(
                  builder: (BuildContext context) {
                    final section = SettingSection.values[index];
                    switch (section) {
                      case SettingSection.account:
                        return SettingSectionTitle(
                          text: L.account,
                          children: [
                            ListExplainRow(text: L.dataTransferRequiresAccount),
                            const AccountLinkRow(),
                            _separator(),
                          ],
                        );
                      case SettingSection.premium:
                        return SettingSectionTitle(
                          text: L.pillPremium,
                          children: [
                            if (customerInfo.isTrial(user: user)) ...[
                              ListTile(
                                title: Text(
                                  L.unlimitedFeatureDuration,
                                  style: const TextStyle(
                                    fontFamily: FontFamily.roboto,
                                    fontWeight: FontWeight.w300,
                                    fontSize: 16,
                                  ),
                                ),
                                onTap: () {
                                  analytics.logEvent(
                                    name: 'did_select_about_trial',
                                    parameters: {},
                                  );
                                  launchUrl(
                                    Uri.parse(
                                      'https://pilll.notion.site/3abd690f501549c48f813fd310b5f242',
                                    ),
                                    mode: LaunchMode.inAppBrowserView,
                                  );
                                },
                              ),
                              _separator(),
                            ],
                            PremiumIntroductionRow(
                              isPremium: customerInfo.isPremium,
                              trialDeadlineDate: customerInfo.trialDeadlineDate(user: user),
                            ),
                            _separator(),
                            if (customerInfo.isPremium) ...[
                              const AboutChurn(),
                              _separator(),
                            ],
                          ],
                        );
                      case SettingSection.pill:
                        return SettingSectionTitle(
                          text: L.pillSheet,
                          children: [
                            if (activePillSheet != null && pillSheetGroup != null && !pillSheetGroup.isDeactived) ...[
                              TodayPllNumberRow(
                                setting: setting,
                                pillSheetGroup: pillSheetGroup,
                                activePillSheet: activePillSheet,
                              ),
                              _separator(),
                              PillSheetRemoveRow(
                                latestPillSheetGroup: pillSheetGroup,
                                activePillSheet: activePillSheet,
                              ),
                              _separator(),
                            ],
                            CreatingNewPillSheetRow(
                              setting: setting,
                              isPremium: customerInfo.isPremium,
                              isTrial: customerInfo.isTrial(user: user),
                              trialDeadlineDate: customerInfo.trialDeadlineDate(user: user),
                            ),
                            _separator(),
                          ],
                        );
                      case SettingSection.notification:
                        return SettingSectionTitle(
                          text: L.notification,
                          children: [
                            ToggleReminderNotification(setting: setting),
                            _separator(),
                            NotificationTimeRow(setting: setting),
                            _separator(),
                            if (activePillSheet != null && activePillSheet.pillSheetHasRestOrFakeDuration) ...[
                              NotificationInRestDuration(
                                setting: setting,
                                pillSheet: activePillSheet,
                              ),
                              _separator(),
                            ],
                            if (!customerInfo.isPremium) ...[
                              QuickRecordRow(
                                isTrial: customerInfo.isTrial(user: user),
                                trialDeadlineDate: customerInfo.trialDeadlineDate(user: user),
                              ),
                              _separator(),
                            ],
                            if (Platform.isIOS) ...[
                              CriticalAlert(
                                setting: setting,
                                isPremium: customerInfo.isPremium,
                                isTrial: customerInfo.isTrial(user: user),
                              ),
                              _separator(),
                              AlarmKitSetting(
                                setting: setting,
                                isPremium: customerInfo.isPremium,
                                isTrial: customerInfo.isTrial(user: user),
                              ),
                              _separator(),
                            ],
                            ReminderNotificationCustomizeWord(
                              setting: setting,
                              isTrial: customerInfo.isTrial(user: user),
                              isPremium: customerInfo.isPremium,
                              trialDeadlineDate: customerInfo.trialDeadlineDate(user: user),
                            ),
                            _separator(),
                          ],
                        );
                      case SettingSection.menstruation:
                        return SettingSectionTitle(
                          text: L.menstruation,
                          children: [
                            MenstruationRow(setting),
                            _separator(),
                            if (Platform.isIOS && isHealthDataAvailable) ...[
                              HealthCareRow(
                                trialDeadlineDate: customerInfo.trialDeadlineDate(user: user),
                              ),
                              _separator(),
                            ],
                          ],
                        );

                      case SettingSection.other:
                        return SettingSectionTitle(
                          text: L.others,
                          children: [
                            const FirstWeekdayRow(),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.shareWithFriends,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () async {
                                analytics.logEvent(
                                  name: 'tap_share_to_friend',
                                  parameters: {},
                                );
                                final text = '''
${L.pilllDescription}

iOS: https://onl.sc/piiY1A6
Android: https://onl.sc/c9xnQUk''';
                                Clipboard.setData(ClipboardData(text: text));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 2),
                                    content: Text(L.linkCopiedToClipboard),
                                  ),
                                );
                              },
                            ),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.termsOfService,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () {
                                analytics.logEvent(
                                  name: 'did_select_terms',
                                  parameters: {},
                                );
                                launchUrl(
                                  Uri.parse(
                                    'https://bannzai.github.io/Pilll/Terms',
                                  ),
                                  mode: LaunchMode.inAppBrowserView,
                                );
                              },
                            ),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.privacyPolicy,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () {
                                analytics.logEvent(
                                  name: 'did_select_privacy_policy',
                                  parameters: {},
                                );
                                launchUrl(
                                  Uri.parse(
                                    'https://bannzai.github.io/Pilll/PrivacyPolicy',
                                  ),
                                  mode: LaunchMode.inAppBrowserView,
                                );
                              },
                            ),
                            _separator(),
                            const OSSLicenseRow(),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.faq,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () {
                                analytics.logEvent(
                                  name: 'did_select_faq',
                                  parameters: {},
                                );
                                launchUrl(
                                  Uri.parse(
                                    'https://pilll.notion.site/bb1f49eeded64b57929b7a13e9224d69',
                                  ),
                                  mode: LaunchMode.inAppBrowserView,
                                );
                              },
                            ),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.newFeaturesIntroduction,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () {
                                analytics.logEvent(
                                  name: 'setting_did_select_release_note',
                                  parameters: {},
                                );
                                launchUrl(
                                  Uri.parse(
                                    'https://pilll.notion.site/172cae6bced04bbabeab1d8acad91a61',
                                  ),
                                );
                              },
                            ),
                            _separator(),
                            ListTile(
                              title: Text(
                                L.contactUs,
                                style: const TextStyle(
                                  fontFamily: FontFamily.roboto,
                                  fontWeight: FontWeight.w300,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () async {
                                analytics.logEvent(
                                  name: 'did_select_inquiry',
                                  parameters: {},
                                );
                                await showDialog(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Icon(
                                      Icons.help,
                                      color: AppColors.primary,
                                    ),
                                    content: const Text(
                                      'お問い合わせの前に、よくある質問（FAQ）をご確認ください。\n多くの疑問はFAQで解決できる可能性があります。',
                                      style: TextStyle(
                                        fontFamily: FontFamily.japanese,
                                        fontWeight: FontWeight.w300,
                                        fontSize: 14,
                                        color: TextColor.main,
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(dialogContext).pop();
                                          analytics.logEvent(
                                            name: 'did_select_faq_from_inquiry_dialog',
                                            parameters: {},
                                          );
                                          launchUrl(
                                            Uri.parse(
                                              'https://pilll.notion.site/bb1f49eeded64b57929b7a13e9224d69',
                                            ),
                                            mode: LaunchMode.inAppBrowserView,
                                          );
                                        },
                                        child: const Text(
                                          'FAQを確認する',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(dialogContext).pop();
                                          Navigator.of(
                                            context,
                                          ).push(InquiryPageRoute.route());
                                        },
                                        child: const Text(
                                          'お問い合わせを続ける',
                                          style: TextStyle(
                                            color: TextColor.darkGray,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            if (Environment.isDevelopment) ...[
                              _separator(),
                              const DebugRow(),
                            ],
                          ],
                        );
                      case SettingSection.developer:
                        if (!Environment.isDevelopment) return const SizedBox.shrink();
                        return SettingSectionTitle(
                          text: '開発者オプション',
                          children: [
                            const DebugAppLanguageRow(),
                            _separator(),
                            const FeatureAppealHelpPageListRow(),
                            _separator(),
                            const FeatureAppealAnnouncementBarListRow(),
                            _separator(),
                            const AdMobListRow(),
                            _separator(),
                            const LifetimeOfferPaywallRow(),
                            _separator(),
                            const EndTrialForDebugRow(),
                            _separator(),
                            const CreateEndedBeforePillSheetGroupForDebugRow(),
                            _separator(),
                          ],
                        );
                    }
                  },
                );
              },
              itemCount: SettingSection.values.length,
              addRepaintBoundaries: false,
            ),
          ),
        ),
      ),
    );
  }

  Widget _separator() {
    return Padding(
      padding: const EdgeInsets.only(left: 15, right: 15),
      child: Container(height: 1, color: AppColors.border),
    );
  }
}
