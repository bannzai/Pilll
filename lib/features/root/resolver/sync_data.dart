import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter/material.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/native/widget.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/user.dart';

// NOTE: [SyncData:Widget]
class SyncDataResolver extends HookConsumerWidget {
  const SyncDataResolver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    final latestPillSheetGroup = ref.watch(latestPillSheetGroupProvider);
    useAutomaticKeepAlive(wantKeepAlive: true);

    useEffect(() {
      final f = (() async {
        if (user.isLoading) {
          return;
        }
        try {
          syncUserStatus(user: user.asData?.value);
        } catch (error) {
          debugPrint(error.toString());
        }
      });

      f();
      return null;
    }, [user.asData?.value]);

    useEffect(() {
      final f = (() async {
        // 取得に失敗した時に null を渡すと、ウィジェットに保存済みの番号が消えて「シートがありません」になるため、エラーの時も渡さない
        if (latestPillSheetGroup.isLoading || latestPillSheetGroup.hasError) {
          return;
        }
        try {
          syncActivePillSheetValue(
            pillSheetGroup: latestPillSheetGroup.asData?.value,
          );
        } catch (error) {
          debugPrint(error.toString());
        }
      });

      f();
      return null;
      // ウィジェットの文言も渡しているため、表示言語が変わった時も渡し直す。
      // L は変わっても build を起こさないので、端末の言語の変更は Localizations への依存で受け取る
    }, [latestPillSheetGroup.asData?.value, L.localeName, Localizations.localeOf(context)]);

    return const SizedBox();
  }
}
