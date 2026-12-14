import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/ai_guide/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/utils/analytics.dart';

/// 記録画面の設定の一覧に出す、文章で入力するページ ([AIGuidePage]) への入口の行。
/// 端末内の言語モデルを使えない端末と、表示言語が日本語でない時は何も出さない
class AIGuideRow extends ConsumerWidget {
  /// [AIGuidePage] に渡すピルシートグループ
  final PillSheetGroup pillSheetGroup;

  /// [AIGuidePage] に渡す、今のピルシート
  final PillSheet activePillSheet;

  const AIGuideRow({
    super.key,
    required this.pillSheetGroup,
    required this.activePillSheet,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 端末内の言語モデルへの指示文と例文 (ios/Runner/AIGuide.swift) が日本語で、読み取りを試したのも日本語の文だけのため、日本語の表示の時だけ出す。
    // 使えるかの確認中と確認の失敗も、使えない時と同じく行を出さない
    if (L.localeName != 'ja' || ref.watch(isAIGuideAvailableProvider).valueOrNull != true) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(Icons.auto_awesome_outlined),
      title: Text(L.aiGuideTitle),
      onTap: () async {
        analytics.logEvent(name: 'ai_guide_row_pressed');
        await Navigator.of(context).push(
          AIGuidePageRoute.route(
            pillSheetGroup: pillSheetGroup,
            activePillSheet: activePillSheet,
          ),
        );
        // 文章で入力するページから戻ったら、この行がある設定のシートも閉じる。シートは開いた時点のピルシートの値を持ち続けるため、
        // 番号を変えた後にシートの服用お休みの行から保存すると、変更前の値で上書きしてしまう (同じ一覧の TodayPillNumber の行と同じ閉じ方)。
        // 服用お休みの開始・再開を確定した時は、その処理が popUntil で先頭の画面までシートごと閉じている。その時に pop すると先頭の画面まで閉じるため、
        // シートがまだ一番上に残っている時だけ閉じる
        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
      },
    );
  }
}
