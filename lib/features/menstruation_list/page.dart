import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/menstruation_list/menstruation_list_row.dart';
import 'package:pilll/provider/menstruation.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

class MenstruationListPage extends HookConsumerWidget {
  const MenstruationListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menstruationsAsyncValue = ref.watch(allMenstruationProvider);
    if (menstruationsAsyncValue.isLoading) {
      return const ScaffoldIndicator();
    }
    final menstruations = menstruationsAsyncValue.valueOrNull ?? [];

    return horizontalSafeAreaPage(
      backgroundColor: AppColors.background,
      scaffold: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: false,
          title: Text(
            L.menstruationHistory,
            style: const TextStyle(
              fontFamily: FontFamily.japanese,
              fontWeight: FontWeight.w500,
              fontSize: 20,
              color: TextColor.main,
            ),
          ),
          backgroundColor: AppColors.white,
          elevation: 0,
        ),
        body: SafeArea(
          child: Container(
            color: AppColors.white,
            child: ListView(
              padding: const EdgeInsets.all(32),
              children: [
                for (var i = 0; i < menstruations.length; i++) ...[
                  MenstruationListRow(
                    menstruation: menstruations[i],
                    previousMenstruation: menstruations.length - 1 <= i ? null : menstruations[i + 1],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension MenstruationListPageRoute on MenstruationListPage {
  static Route<dynamic> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: 'MenstruationListPage'),
      builder: (_) => const MenstruationListPage(),
    );
  }
}
