import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/ai_guide/ai_guide_proposal.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/inquiry/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/begin_manual_rest_duration.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/end_manual_rest_duration.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:url_launcher/url_launcher.dart';

/// やりたい操作を文章で書くと、端末内の言語モデルが内容を読み取り、既存の入力画面・確認ダイアログを読み取った値で開くページ。
/// このページでは保存しない。保存は、開いた先の画面で利用者が確定した時に、その画面の既存の処理が行う
class AIGuidePage extends HookConsumerWidget {
  /// 読み取った操作を当てはめるピルシートグループ
  final PillSheetGroup pillSheetGroup;

  /// 読み取った操作を当てはめる、今のピルシート
  final PillSheet activePillSheet;

  const AIGuidePage({
    super.key,
    required this.pillSheetGroup,
    required this.activePillSheet,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textEditingController = useTextEditingController();
    // 入力欄が空の間は読み取るボタンを押せなくするため、入力のたびに build し直す
    useListenable(textEditingController);
    // 読み取った操作を今のピルシートに当てはめられなかった理由。入力欄の下に出す
    final invalidMessage = useState<String?>(null);

    return horizontalSafeAreaPage(
      scaffold: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            L.aiGuideTitle,
            style: const TextStyle(color: TextColor.black),
          ),
          backgroundColor: AppColors.background,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L.aiGuideDescription,
                  style: const TextStyle(
                    fontFamily: FontFamily.japanese,
                    fontWeight: FontWeight.w400,
                    fontSize: 14,
                    color: TextColor.main,
                  ),
                ),
                const SizedBox(height: 16),
                // 音声での入力は、キーボードの音声入力 (マイクのボタン) で行える
                TextField(
                  controller: textEditingController,
                  autofocus: true,
                  // 対応している操作は 1 文で書けるため。長い文は端末内の言語モデルの読み取りが遅くなる
                  maxLength: 100,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: L.aiGuideTextFieldHint,
                    errorText: invalidMessage.value,
                    // 訳文が日本語より長い表示言語で、理由の文が 1 行で切れないようにするため
                    errorMaxLines: 4,
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  text: L.aiGuideSubmit,
                  onPressed: textEditingController.text.trim().isEmpty
                      ? null
                      : () async {
                          analytics.logEvent(name: 'ai_guide_submit_pressed');
                          invalidMessage.value = null;
                          final Map<String, dynamic> answer;
                          try {
                            answer = await ref.read(requestAIGuideAnswerProvider)(
                              text: textEditingController.text.trim(),
                            );
                          } catch (error) {
                            if (context.mounted) showErrorAlert(context, error);
                            return;
                          }
                          analytics.logEvent(
                            name: 'ai_guide_answered',
                            parameters: {'operation': '${answer['operation']}'},
                          );
                          if (!context.mounted) {
                            return;
                          }
                          switch (aiGuideProposal(
                            answer: answer,
                            pillSheetGroup: pillSheetGroup,
                            activePillSheet: activePillSheet,
                          )) {
                            case AIGuideProposalChangeTodayPillNumber(
                                :final pillSheetPageIndex,
                                :final pillNumberInPillSheet,
                              ):
                              // 番号の変更ページを閉じたら、このページも閉じる。番号を変えた後にこのページへ戻ると、開いた時点のピルシートの値のまま次の読み取りを検証・保存してしまうため
                              await Navigator.of(context).push(
                                SettingTodayPillNumberPageRoute.route(
                                  pillSheetGroup: pillSheetGroup,
                                  activePillSheet: activePillSheet,
                                  initialSelectedPill: (
                                    pillSheetPageIndex: pillSheetPageIndex,
                                    pillNumberInPillSheet: pillNumberInPillSheet,
                                  ),
                                ),
                              );
                              if (context.mounted) Navigator.of(context).pop();
                            case AIGuideProposalBeginRestDuration(:final endDate):
                              showBeginManualRestDurationDialog(
                                context,
                                ref,
                                appearanceMode: pillSheetGroup.pillSheetAppearanceMode,
                                activePillSheet: activePillSheet,
                                pillSheetGroup: pillSheetGroup,
                                initialEndDate: endDate,
                              );
                            case AIGuideProposalEndRestDuration(
                                :final restDuration,
                              ):
                              showDialog(
                                context: context,
                                builder: (_) => AIGuideResumeTakingConfirmDialog(
                                  restDuration: restDuration,
                                  activePillSheet: activePillSheet,
                                  pillSheetGroup: pillSheetGroup,
                                ),
                              );
                            case AIGuideProposalInvalid(:final message):
                              invalidMessage.value = message;
                          }
                        },
                ),
                // 読み取れなかった・当てはめられなかった時に、文章での入力では答えられない疑問を、よくある質問かお問い合わせで解決できるようにする
                if (invalidMessage.value != null) ...[
                  const SizedBox(height: 24),
                  const AIGuideHelpButtons(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 文章から操作を読み取れなかった時に出す、よくある質問とお問い合わせへのボタン
class AIGuideHelpButtons extends StatelessWidget {
  const AIGuideHelpButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppOutlinedButton(
          text: L.faq,
          onPressed: () async {
            analytics.logEvent(name: 'ai_guide_faq_pressed');
            await launchUrl(
              Uri.parse('https://pilll.notion.site/bb1f49eeded64b57929b7a13e9224d69'),
              mode: LaunchMode.inAppBrowserView,
            );
          },
        ),
        const SizedBox(height: 12),
        AppOutlinedButton(
          text: L.contactUs,
          onPressed: () async {
            analytics.logEvent(name: 'ai_guide_contact_us_pressed');
            await Navigator.of(context).push(InquiryPageRoute.route());
          },
        ),
      ],
    );
  }
}

/// 文章から「服用の再開」を読み取った時に出す確認のダイアログ。服用再開のボタンで、続いている服用お休みを今日で終える
class AIGuideResumeTakingConfirmDialog extends ConsumerWidget {
  /// 終える対象の、今続いている服用お休み
  final RestDuration restDuration;

  /// 服用お休みを終えるピルシート
  final PillSheet activePillSheet;

  /// 服用お休みを終えるピルシートグループ
  final PillSheetGroup pillSheetGroup;

  const AIGuideResumeTakingConfirmDialog({
    super.key,
    required this.restDuration,
    required this.activePillSheet,
    required this.pillSheetGroup,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: Text(
        L.aiGuideResumeTakingConfirmTitle,
        style: const TextStyle(
          fontFamily: FontFamily.japanese,
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: TextColor.main,
        ),
      ),
      actions: [
        AlertButton(
          text: L.cancel,
          onPressed: () async => Navigator.of(context).pop(),
        ),
        AlertButton(
          text: L.resumeTaking,
          onPressed: () async {
            analytics.logEvent(name: 'ai_guide_resume_taking_pressed');
            await endManualRestDuration(
              context,
              ref,
              restDuration: restDuration,
              activePillSheet: activePillSheet,
              pillSheetGroup: pillSheetGroup,
            );
          },
        ),
      ],
    );
  }
}

extension AIGuidePageRoute on AIGuidePage {
  /// [AIGuidePage] を開く route を返す
  static Route<dynamic> route({
    required PillSheetGroup pillSheetGroup,
    required PillSheet activePillSheet,
  }) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: 'AIGuidePage'),
      builder: (_) => AIGuidePage(
        pillSheetGroup: pillSheetGroup,
        activePillSheet: activePillSheet,
      ),
    );
  }
}
