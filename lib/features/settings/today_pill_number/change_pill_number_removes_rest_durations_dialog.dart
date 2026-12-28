import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';

/// 今日飲むピル番号を変更すると、登録済みの服用お休みがすべて消えることを知らせる確認ダイアログ
///
/// ピル番号の変更 ([ChangePillNumber]) は全シートの服用お休みを消し、選んだ番号より前のピルを服用済みにする。
/// 休薬明けの番号を合わせるつもりで変更し、お休みの記録が警告なく消える問い合わせへの対策として、変更の前に出す。
/// 「消して変更する」で閉じた時に true、「キャンセル」で閉じた時に false を pop する
class ChangePillNumberRemovesRestDurationsDialog extends StatelessWidget {
  const ChangePillNumberRemovesRestDurationsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // 小さい画面や大きな文字サイズで本文が収まらない時に、切れずにスクロールで読めるようにする
      scrollable: true,
      contentPadding: const EdgeInsets.only(left: 24, right: 24, top: 4, bottom: 24),
      actionsPadding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
      titlePadding: const EdgeInsets.only(top: 32),
      title: SvgPicture.asset('images/alert_24.svg', width: 24, height: 24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L.changePillNumberRemovesPauseDialogTitle,
            style: const TextStyle(
              fontFamily: FontFamily.japanese,
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: TextColor.main,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            L.changePillNumberRemovesPauseDialogBody,
            style: const TextStyle(
              fontFamily: FontFamily.japanese,
              fontWeight: FontWeight.w300,
              fontSize: 14,
              height: 1.7,
              color: TextColor.main,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        AlertButton(
          text: L.cancel,
          onPressed: () async {
            analytics.logEvent(name: 'change_pill_number_removes_rest_cancel');
            Navigator.of(context).pop(false);
          },
        ),
        AlertButton(
          text: L.changePillNumberRemovesPauseDialogConfirm,
          onPressed: () async {
            analytics.logEvent(name: 'change_pill_number_removes_rest_ok');
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}
