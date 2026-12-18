import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/provider/customer_info.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/pill_sheet_modified_history_list.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/pill_sheet_modified_history_list_header.dart';
import 'package:pilll/features/error/page.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

class PillSheetModifiedHistoriesPage extends HookConsumerWidget {
  const PillSheetModifiedHistoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limit = useState(20);
    final historiesAsync = ref.watch(
      pillSheetModifiedHistoriesWithLimitProvider(limit: limit.value),
    );
    final histories = useState(historiesAsync.asData?.value ?? []);

    useEffect(() {
      // 取得できた値はそのまま反映する。件数が変わらない内容だけの編集も反映するので件数の変化は条件にせず、
      // 全件削除された時に一覧を空にするため空リストも反映する。
      // 値が取れない間 (limit を増やした直後の読み込み中・エラー) だけ、一覧が空になるのを避けて直前の内容を残す
      final fetchedHistories = historiesAsync.asData?.value;
      if (fetchedHistories != null) {
        histories.value = fetchedHistories;
      }
      return null;
    }, [historiesAsync.asData?.value]);

    return ref.watch(userProvider).when(
          error: (error, _) => UniversalErrorPage(
            error: error,
            child: null,
            reload: () => ref.refresh(databaseProvider),
          ),
          loading: () => const ScaffoldIndicator(),
          data: (user) {
            return horizontalSafeAreaPage(
              scaffold: Scaffold(
                backgroundColor: AppColors.white,
                appBar: AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  title: Text(
                    L.medicationHistory,
                    style: const TextStyle(color: TextColor.main),
                  ),
                  centerTitle: false,
                  backgroundColor: AppColors.white,
                ),
                body: SafeArea(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (histories.value.isNotEmpty &&
                          histories.value.length == limit.value &&
                          notification.metrics.pixels >= notification.metrics.maxScrollExtent) {
                        print('[DEBUG] LoadNext: limit.value: ${limit.value}');
                        limit.value += 20;
                      }
                      return true;
                    },
                    child: Container(
                      padding: const EdgeInsets.only(
                        left: 24,
                        right: 24,
                        top: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PillSheetModifiedHisotiryListHeader(),
                          const SizedBox(height: 4),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 20),
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: PillSheetModifiedHistoryList(
                                pillSheetModifiedHistories: histories.value,
                                premiumOrTrial: ref.watch(customerInfoProvider).requireValue.premiumOrTrial(user: user),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
  }
}

extension PillSheetModifiedHistoriesPageRoute on PillSheetModifiedHistoriesPage {
  static Route<dynamic> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: 'PillSheetModifiedHistoriesPage'),
      builder: (_) => const PillSheetModifiedHistoriesPage(),
    );
  }
}
