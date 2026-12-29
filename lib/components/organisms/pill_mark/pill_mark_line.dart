import 'package:flutter/material.dart';

class PillMarkLine extends StatelessWidget {
  final List<Widget> pillMarks;

  const PillMarkLine({super.key, required this.pillMarks});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      // 縮めた日付は縮めていない日付より低いため、下端で揃えてピルの丸の高さを合わせる
      crossAxisAlignment: CrossAxisAlignment.end,
      children: pillMarks,
    );
  }
}
