import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/sheet/sheet_close_button.dart';

/// 理由を聞くシート [sheet] を下から出し、閉じられた時に終わる
Future<void> showSurveySheet(BuildContext context, {required Widget sheet}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      builder: (_) => sheet,
    );

/// 理由を聞くシートの外枠。閉じるボタンの下に [content] を置き、画面に収まらない時はスクロールできる
class SurveySheetFrame extends StatelessWidget {
  /// 理由の選択肢か、選んだ後の案内
  final Widget content;

  const SurveySheetFrame({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetCloseButton(),
            content,
          ],
        ),
      ),
    );
  }
}

/// 理由を聞くシートの見出し。理由を選ぶ前の質問と、選んだ後のお礼に使う
class SurveySheetTitle extends StatelessWidget {
  /// 見出しに出す文
  final String text;

  const SurveySheetTitle({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w600, fontSize: 17, color: TextColor.main),
    );
  }
}
