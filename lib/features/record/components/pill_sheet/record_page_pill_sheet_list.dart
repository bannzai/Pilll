import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/molecules/dots_page_indicator.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RecordPagePillSheetList extends HookConsumerWidget {
  final PillSheetGroup pillSheetGroup;
  final PillSheet activePillSheet;
  final Setting setting;
  final User user;

  const RecordPagePillSheetList({
    super.key,
    required this.pillSheetGroup,
    required this.activePillSheet,
    required this.setting,
    required this.user,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // iPhone Duo では OS が画面の端の列を占有して SafeArea の左右の inset になり、
    // MediaQuery の幅 (画面全体) より使える幅が狭い。画面幅ではなく PageView 自身の幅からページ幅を決める
    return LayoutBuilder(
      builder: (context, constraints) => HookBuilder(
        builder: (context) {
          final pageController = usePageController(
            initialPage: activePillSheet.groupIndex,
            viewportFraction: (PillSheetViewLayout.width + 20) / constraints.maxWidth,
            keys: [constraints.maxWidth],
          );
          return Column(
            children: [
              SizedBox(
                height: PillSheetViewLayout.calcHeight(
                  PillSheetViewLayout.mostLargePillSheetType(
                    pillSheetGroup.pillSheets.map((e) => e.pillSheetType).toList(),
                  ).numberOfLineInPillSheet,
                  false,
                ),
                child: PageView(
                  clipBehavior: Clip.none,
                  controller: pageController,
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final pillSheet in pillSheetGroup.pillSheets)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: RecordPagePillSheet(
                          pillSheetGroup: pillSheetGroup,
                          pillSheet: pillSheet,
                          setting: setting,
                          user: user,
                        ),
                      ),
                  ],
                ),
              ),
              if (pillSheetGroup.pillSheets.length > 1) ...[
                const SizedBox(height: 16),
                DotsIndicator(
                  controller: pageController,
                  itemCount: pillSheetGroup.pillSheets.length,
                  onDotTapped: (page) {
                    pageController.animateToPage(
                      page,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
