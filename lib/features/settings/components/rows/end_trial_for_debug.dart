import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/customer_info.dart';

/// 開発者オプション内の行。タップすると、トライアルが終わった無料ユーザーの表示に切り替え、無料ユーザー (非トライアル) 状態での動作確認を可能にする。
/// 課金状態の正は RevenueCat のため、RevenueCat と Firestore には書かずに表示だけを切り替える。アプリを起動し直すと元の課金状態に戻る
class EndTrialForDebugRow extends ConsumerWidget {
  const EndTrialForDebugRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      title: const Text('トライアル解除'),
      subtitle: const Text('無料ユーザーの表示に切り替える (起動し直すと戻る)'),
      trailing: const Icon(Icons.timer_off),
      onTap: () {
        ref.read(debugEndTrialUserIDProvider.notifier).state = ref.read(firebaseUserStateProvider).valueOrNull?.uid;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('トライアルを解除しました')));
      },
    );
  }
}
