import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';

/// パートナーの LINE へ送る文面の最大の文字数。
/// LINE の通知とトーク一覧に全文が収まる長さとして 100 文字にする (LINE のテキストメッセージ自体の上限は 5000 文字)。
const partnerNotificationMessageMaxLength = 100;

/// パートナーの LINE へ送る文面を編集する入力欄。
/// 入力中の文面は message に入り、キーボードの完了で submit を呼ぶ。空の時は 1 文字以上の入力を求める文を表示する。
class PartnerNotificationMessageTextField extends StatelessWidget {
  /// 入力中の文面。親の画面と共有する
  final ValueNotifier<String> message;

  /// 入力欄の文字列を持つコントローラー
  final TextEditingController textFieldController;

  /// 入力欄のフォーカス。親の画面がキーボードの完了バーの表示に使う
  final FocusNode focusNode;

  /// キーボードの完了で呼ぶ、文面を保存する処理。
  /// 保存の処理を持つ親の画面へ操作を伝えるためにコールバックにする
  final VoidCallback submit;

  const PartnerNotificationMessageTextField({
    super.key,
    required this.message,
    required this.textFieldController,
    required this.focusNode,
    required this.submit,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: focusNode,
      decoration: InputDecoration(
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.secondary),
        ),
        counter: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                message.value.trim().isEmpty ? L.enterAtLeastOneCharacter : L.partnerLineNotificationMessageDescription,
                style: TextStyle(
                  fontFamily: FontFamily.japanese,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: message.value.trim().isEmpty ? TextColor.danger : TextColor.darkGray,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${message.value.characters.length}/$partnerNotificationMessageMaxLength',
              style: const TextStyle(
                fontFamily: FontFamily.japanese,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: TextColor.darkGray,
              ),
            ),
          ],
        ),
      ),
      onChanged: (value) {
        message.value = value;
      },
      onSubmitted: (_) => submit(),
      controller: textFieldController,
      minLines: 2,
      maxLines: 4,
      maxLength: partnerNotificationMessageMaxLength,
    );
  }
}
