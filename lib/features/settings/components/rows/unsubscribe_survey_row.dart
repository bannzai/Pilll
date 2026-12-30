import 'package:flutter/material.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';

/// 開発者オプション内の行。タップすると、自動更新を止めた理由を聞くシートを、止めていないアカウントでも確認できる。
class UnsubscribeSurveyRow extends StatelessWidget {
  const UnsubscribeSurveyRow({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('自動更新を止めた理由を聞く画面'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showUnsubscribeSurveySheet(context, productIdentifier: 'debug'),
    );
  }
}
