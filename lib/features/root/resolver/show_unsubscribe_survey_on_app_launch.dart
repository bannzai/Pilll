import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/root/resolver/show_paywall_on_app_launch.dart';
import 'package:pilll/features/unsubscribe_survey/provider.dart';
import 'package:pilll/features/unsubscribe_survey/unsubscribe_survey_sheet.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/shared_preference/keys.dart';

/// 自動更新を止めて期限が残っている人がアプリを開いた時に、停止 1 回につき 1 回だけ理由を聞くシートを出す Resolver
///
/// 対象かどうかは unsubscribeSurveyEntitlementInfoProvider に従う。ほかの画面が開いている起動では、
/// 表示済みにせず次の起動に回す。
class ShowUnsubscribeSurveyOnAppLaunch extends HookConsumerWidget {
  /// シートの下に出し続ける画面
  final Widget Function(BuildContext) builder;
  const ShowUnsubscribeSurveyOnAppLaunch({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entitlementInfo = ref.watch(unsubscribeSurveyEntitlementInfoProvider);

    useEffect(() {
      if (entitlementInfo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!context.mounted || ref.read(shownPaywallOnThisAppLaunchProvider)) {
            return;
          }
          // 共有フラグを立てない画面 (ストアのレビュー前の質問・解約後のアンケート等) が先に開いている時も重ねない
          if (ModalRoute.of(context)?.isCurrent == false) {
            return;
          }
          ref.read(shownPaywallOnThisAppLaunchProvider.notifier).state = true;
          await ref
              .read(intSharedPreferencesProvider(IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt).notifier)
              .set(DateTime.parse(entitlementInfo.unsubscribeDetectedAt!).millisecondsSinceEpoch);
          if (context.mounted) {
            await showUnsubscribeSurveySheet(context, productIdentifier: entitlementInfo.productIdentifier);
          }
        });
      }
      return null;
    }, [entitlementInfo]);

    return builder(context);
  }
}
