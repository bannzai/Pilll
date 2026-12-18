import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/provider/customer_info.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:pilll/utils/router.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

class IntiialSettingPremiumTrialStartPage extends HookConsumerWidget {
  const IntiialSettingPremiumTrialStartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(initialSettingStateNotifierProvider.notifier);
    final registerReminderLocalNotification = ref.watch(
      registerReminderLocalNotificationProvider,
    );
    final didEndInitialSettingNotifier = ref.watch(
      boolSharedPreferencesProvider(BoolKey.didEndInitialSetting).notifier,
    );
    final remoteConfigParameter = ref.watch(remoteConfigParameterProvider);
    // InitialSettingOrAppPage が user の取得後にだけ初期設定を表示するため、ここでは値が入っている
    final user = ref.watch(userProvider).requireValue;
    // UserSetup が CustomerInfo の取得後にだけ画面を表示するため、ここでは値が入っている
    final customerInfo = ref.watch(customerInfoProvider).requireValue;

    return horizontalSafeAreaPage(
      scaffold: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: Container(),
          backgroundColor: AppColors.background,
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 44.5,
                    ),
                    color: AppColors.mat,
                    alignment: Alignment.center,
                    // 紹介画像は幅いっぱいに広がるため、iPhone Duo の内側ディスプレイ (約 950pt 幅) では
                    // 画像が縦に伸びて下のボタンが画面外へ押し出される。既存の iPhone で最も広い幅 (iPhone 17 Pro Max の 440pt) を
                    // 上限にして、既存の iPhone の表示を変えずに広い画面では中央に収める
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        children: [
                          const SizedBox(height: 1),
                          Column(
                            children: [
                              Text(
                                L.takingRecordFromNotification,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: TextColor.black,
                                  fontFamily: FontFamily.japanese,
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              left: 24.5,
                              right: 24.5,
                              top: 24,
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: AlignmentDirectional.topEnd,
                              children: [
                                Image.asset(
                                  Platform.isIOS ? 'images/ios-quick-record.gif' : 'images/android-quick-record.gif',
                                ),
                                Positioned(
                                  right: -27,
                                  top: -27,
                                  child: Stack(
                                    alignment: AlignmentDirectional.center,
                                    children: [
                                      SvgPicture.asset('images/yellow_spike.svg'),
                                      Text(
                                        L.popularFeatures,
                                        style: const TextStyle(
                                          color: TextColor.primaryDarkBlue,
                                          fontSize: 10,
                                          fontFamily: FontFamily.japanese,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${L.pressAndHoldNotificationToRecordPillTaking}\n${L.letsTryIt}',
                            style: const TextStyle(
                              color: TextColor.main,
                              fontSize: 14,
                              fontFamily: FontFamily.japanese,
                              fontWeight: FontWeight.normal,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L.trialDeadlineDateOffsetDay(
                      remoteConfigParameter.trialDeadlineDateOffsetDay,
                    ),
                    style: const TextStyle(
                      color: TextColor.main,
                      fontWeight: FontWeight.w700,
                      fontFamily: FontFamily.japanese,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 39),
                child: AppOutlinedButton(
                  text: L.startApp,
                  onPressed: () async {
                    analytics.logEvent(name: 'pressed_start_app_preiun_trial');
                    try {
                      final navigator = Navigator.of(context);
                      await store.register(user: user, customerInfo: customerInfo);
                      // トライアルを新しく開始した時は、register が premiumOrTrial: true で通知を登録済み。
                      // 付与したトライアルは customerInfoProvider に遅れて届くため、
                      // ここで再登録すると古い premiumOrTrial: false で上書きしてしまう。
                      // トライアルを開始済みのユーザーは register の登録が今の状態と合わないため、customerInfoProvider の状態で登録し直す
                      if (customerInfo.trialIsAlreadyBegin(user: user)) {
                        await registerReminderLocalNotification();
                      } else {
                        // StartPromotion がキャッシュを捨てて取得し直した CustomerInfo を customerInfoProvider に反映する。
                        // 取得し直しで CustomerInfo の更新の listener が呼ばれるかを SDK の文書で確かめられないため、listener に頼らず読み直す
                        // 遷移先の画面が付与前の無料の状態で初回の処理 (無料ユーザー向けのダイアログ等) をしないよう、読み直しを終えてから遷移する。
                        // 読み直しに失敗しても初期設定の保存とトライアルの付与は済んでいるため、エラーにしてやり直させず (やり直すと初期設定を二重に保存する) 遷移する
                        ref.invalidate(customerInfoProvider);
                        try {
                          await ref.read(customerInfoProvider.future);
                        } catch (error, stackTrace) {
                          errorLogger.recordError(error, stackTrace);
                        }
                      }
                      await AppRouter.endInitialSetting(
                        navigator,
                        didEndInitialSettingNotifier,
                      );
                    } catch (error) {
                      if (context.mounted) showErrorAlert(context, error.toString());
                    }
                  },
                ),
              ),
              const SizedBox(height: 35),
            ],
          ),
        ),
      ),
    );
  }
}

extension IntiialSettingPremiumTrialStartPageRoute on IntiialSettingPremiumTrialStartPage {
  static Route<dynamic> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(
        name: 'IntiialSettingPremiumTrialStartPage',
      ),
      builder: (_) => const IntiialSettingPremiumTrialStartPage(),
    );
  }
}
