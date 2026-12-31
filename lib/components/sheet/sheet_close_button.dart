import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';

/// 下から出るシートの右上に置く閉じるボタン。値を返さずにシートを閉じる
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: IconButton(
        tooltip: L.close,
        icon: const Icon(Icons.close, color: TextColor.gray),
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
