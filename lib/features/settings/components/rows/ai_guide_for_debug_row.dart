import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/ai_guide/page.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/utils/datetime/day.dart';

/// 開発者オプション内の行。端末内の言語モデルを使えない端末 (Simulator 等) で [AIGuidePage] を確認するために、
/// モデルの答えだけを選んだ固定の値に差し替えて開く。答えの検証 (aiGuideProposal) と、開いた先の入力画面・保存は本番と同じ処理を通る。
/// 差し替えるため通らないのは、MethodChannel の呼び出しと ios/Runner/AIGuide.swift (文章から答えを作る部分)
class AIGuideForDebugRow extends StatelessWidget {
  /// [AIGuidePage] に渡すピルシートグループ
  final PillSheetGroup pillSheetGroup;

  /// [AIGuidePage] に渡す、今のピルシート
  final PillSheet activePillSheet;

  const AIGuideForDebugRow({
    super.key,
    required this.pillSheetGroup,
    required this.activePillSheet,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('文章で入力する (AIガイド)'),
      subtitle: const Text('モデルの答えを固定の値に差し替えて確認'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final selectedAnswer = await showDialog<Map<String, dynamic>>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('モデルの答えを選択'),
            children: [
              for (final (title, choiceAnswer) in <(String, Map<String, dynamic>)>[
                (
                  '今日飲むピル番号の変更 (15番)',
                  {
                    'operation': 'changeTodayPillNumber',
                    'pillNumberInPillSheet': 15,
                  },
                ),
                (
                  '今日飲むピル番号の変更 (存在しない99番)',
                  {
                    'operation': 'changeTodayPillNumber',
                    'pillNumberInPillSheet': 99,
                  },
                ),
                (
                  '服用お休みの開始 (終わりなし)',
                  {'operation': 'beginRestDuration', 'endKind': 'notSpecified'},
                ),
                (
                  '服用お休みの開始 (5日間)',
                  {
                    'operation': 'beginRestDuration',
                    'endKind': 'dayCount',
                    'dayCount': 5,
                  },
                ),
                (
                  '服用お休みの開始 (3日後から再開)',
                  {
                    'operation': 'beginRestDuration',
                    'endKind': 'resumeDate',
                    'date': today().add(const Duration(days: 3)).toIso8601String().substring(0, 10),
                  },
                ),
                ('服用の再開', {'operation': 'endRestDuration'}),
                ('対応していない操作', {'operation': 'unsupported'}),
              ])
                SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(choiceAnswer),
                  child: Text(title),
                ),
            ],
          ),
        );
        if (selectedAnswer == null || !context.mounted) {
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProviderScope(
              overrides: [
                requestAIGuideAnswerProvider.overrideWithValue(
                  ({required String text}) async => selectedAnswer,
                ),
              ],
              child: AIGuidePage(
                pillSheetGroup: pillSheetGroup,
                activePillSheet: activePillSheet,
              ),
            ),
          ),
        );
      },
    );
  }
}
