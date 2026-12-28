import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/components/molecules/keyboard_toolbar.dart';
import 'package:pilll/components/page/discard_dialog.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/partner_line_notification/components/partner_notification_message_text_field.dart';
import 'package:pilll/features/partner_line_notification/components/partner_notification_time_row.dart';
import 'package:pilll/provider/partner_line_link.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:share_plus/share_plus.dart';

/// パートナーの LINE へ飲み忘れを知らせる機能の設定画面。
/// 知らせる時刻と文面を編集でき、連携していない時はパートナーを招待するボタンを、連携中は連携をやめるボタンを表示する。
class PartnerLineNotificationPage extends HookConsumerWidget {
  const PartnerLineNotificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = ref.watch(settingProvider).requireValue;
    final setSetting = ref.watch(setSettingProvider);
    final partnerLineLinkedDateTime = ref.watch(partnerLineLinkedDateTimeProvider);
    final issuePartnerLineLinkCode = ref.watch(issuePartnerLineLinkCodeProvider);
    final unlinkPartnerLine = ref.watch(unlinkPartnerLineProvider);

    final message = useState(setting.partnerNotificationMessage ?? L.partnerLineNotificationDefaultMessage);
    final messageTextFieldController = useTextEditingController(text: message.value);
    final messageFocusNode = useFocusNode();
    // キーボードの完了バーの表示をフォーカスの変化に合わせるため、フォーカスの変化で再描画する
    useListenable(messageFocusNode);

    /// 入力中の文面を Setting に保存し、入力欄のフォーカスを外す。文面が空白だけの時は何もしない。
    /// 保存に失敗した時はエラーのアラートを表示する
    Future<void> messageSubmit() async {
      if (message.value.trim().isEmpty) {
        return;
      }
      try {
        analytics.logEvent(name: 'submit_partner_notification_message');
        await setSetting(setting.copyWith(partnerNotificationMessage: message.value));
        messageFocusNode.unfocus();
      } catch (error) {
        if (context.mounted) showErrorAlert(context, error);
      }
    }

    return horizontalSafeAreaPage(
      scaffold: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            L.partnerLineNotificationTitle,
            style: const TextStyle(color: TextColor.black),
          ),
          backgroundColor: AppColors.background,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                      child: Text(
                        L.partnerLineNotificationDescription,
                        style: const TextStyle(
                          fontFamily: FontFamily.japanese,
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: TextColor.main,
                        ),
                      ),
                    ),
                    PartnerNotificationTimeRow(setting: setting),
                    const Divider(indent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            L.partnerLineNotificationMessage,
                            style: const TextStyle(
                              fontFamily: FontFamily.japanese,
                              fontWeight: FontWeight.w400,
                              fontSize: 14,
                              color: TextColor.primary,
                            ),
                          ),
                          PartnerNotificationMessageTextField(
                            message: message,
                            textFieldController: messageTextFieldController,
                            focusNode: messageFocusNode,
                            submit: messageSubmit,
                          ),
                        ],
                      ),
                    ),
                    const Divider(indent: 16),
                    partnerLineLinkedDateTime.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Indicator(),
                      ),
                      error: (error, _) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              // FirebaseFunctionsException の toString はスタックトレースを含むため、サーバーが返した文だけを表示する
                              error is FirebaseFunctionsException ? error.message ?? error.code : error.toString(),
                              style: const TextStyle(
                                fontFamily: FontFamily.japanese,
                                fontSize: 14,
                                color: TextColor.danger,
                              ),
                            ),
                            AlertButton(
                              text: L.partnerLineNotificationRefresh,
                              onPressed: () async => ref.invalidate(partnerLineLinkedDateTimeProvider),
                            ),
                          ],
                        ),
                      ),
                      data: (linkedDateTime) => Column(
                        children: [
                          ListTile(
                            title: Text(
                              L.partnerLineNotificationPartner,
                              style: const TextStyle(
                                fontFamily: FontFamily.roboto,
                                fontWeight: FontWeight.w300,
                                fontSize: 16,
                              ),
                            ),
                            trailing: Text(
                              linkedDateTime == null ? L.partnerLineNotificationNotLinked : L.partnerLineNotificationLinked,
                              style: TextStyle(
                                fontFamily: FontFamily.japanese,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: linkedDateTime == null ? TextColor.darkGray : AppColors.primary,
                              ),
                            ),
                          ),
                          if (linkedDateTime == null) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Text(
                                L.partnerLineNotificationInviteDescription,
                                style: const TextStyle(
                                  fontFamily: FontFamily.japanese,
                                  fontWeight: FontWeight.w400,
                                  fontSize: 12,
                                  color: TextColor.darkGray,
                                ),
                              ),
                            ),
                            // Builder: iPad の共有シートの表示位置に、ボタンの位置を渡すため
                            Builder(
                              builder: (buttonContext) => PrimaryButton(
                                text: L.partnerLineNotificationInvite,
                                onPressed: () async {
                                  analytics.logEvent(name: 'pressed_invite_partner_line');
                                  final buttonBox = buttonContext.findRenderObject() as RenderBox?;
                                  try {
                                    await setSetting(
                                      setting.preparedForPartnerInvite(
                                        message: message.value,
                                        defaultMessage: L.partnerLineNotificationDefaultMessage,
                                      ),
                                    );
                                    await SharePlus.instance.share(
                                      ShareParams(
                                        text: L.partnerLineNotificationInviteShareText(await issuePartnerLineLinkCode()),
                                        sharePositionOrigin: buttonBox == null ? null : buttonBox.localToGlobal(Offset.zero) & buttonBox.size,
                                      ),
                                    );
                                    ref.invalidate(partnerLineLinkedDateTimeProvider);
                                  } catch (error) {
                                    if (context.mounted) showErrorAlert(context, error);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 4),
                            AlertButton(
                              text: L.partnerLineNotificationRefresh,
                              onPressed: () async {
                                analytics.logEvent(name: 'pressed_refresh_partner_line_link');
                                ref.invalidate(partnerLineLinkedDateTimeProvider);
                              },
                            ),
                          ],
                          if (linkedDateTime != null)
                            RedTextButton(
                              text: L.partnerLineNotificationUnlink,
                              onPressed: () async {
                                analytics.logEvent(name: 'pressed_unlink_partner_line');
                                showDiscardDialog(
                                  context,
                                  title: L.partnerLineNotificationUnlinkConfirmTitle,
                                  message: L.partnerLineNotificationUnlinkConfirmMessage,
                                  actions: [
                                    AlertButton(
                                      text: L.cancel,
                                      onPressed: () async => Navigator.of(context).pop(),
                                    ),
                                    AlertButton(
                                      text: L.partnerLineNotificationUnlink,
                                      onPressed: () async {
                                        analytics.logEvent(name: 'confirmed_unlink_partner_line');
                                        final navigator = Navigator.of(context);
                                        try {
                                          await unlinkPartnerLine();
                                          ref.invalidate(partnerLineLinkedDateTimeProvider);
                                          navigator.pop();
                                        } catch (error) {
                                          if (context.mounted) showErrorAlert(context, error);
                                        }
                                      },
                                    ),
                                  ],
                                );
                              },
                            ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (messageFocusNode.hasPrimaryFocus)
                KeyboardToolbar(
                  doneButton: AlertButton(
                    text: L.completed,
                    onPressed: () async {
                      analytics.logEvent(name: 'partner_notification_message_done');
                      await messageSubmit();
                      messageFocusNode.unfocus();
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// PartnerLineNotificationPage への画面遷移を作る
extension PartnerLineNotificationPageRoute on PartnerLineNotificationPage {
  /// PartnerLineNotificationPage を開く Route を返す
  static Route<dynamic> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: 'PartnerLineNotificationPage'),
      builder: (_) => const PartnerLineNotificationPage(),
    );
  }
}
