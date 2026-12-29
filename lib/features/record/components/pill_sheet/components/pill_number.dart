import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';

/// ピルの上に出す番号か日付。
/// hu の「12. 29.」のようにピル 1 個分の幅に収まらない日付は、折り返すとシートの高さを超えるため縮めて 1 行に収める
class PlainPillNumber extends StatelessWidget {
  final String text;

  const PlainPillNumber({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: FontFamily.number,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ).merge(const TextStyle(color: AppColors.weekday)),
        textScaleFactor: 1,
      ),
    );
  }
}

/// 生理期間にあたるピルの上に出す番号か日付。収め方は [PlainPillNumber] と同じ
class MenstruationPillNumber extends StatelessWidget {
  final String text;

  const MenstruationPillNumber({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: FontFamily.number,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ).merge(const TextStyle(color: AppColors.secondary)),
        textScaleFactor: 1,
      ),
    );
  }
}
