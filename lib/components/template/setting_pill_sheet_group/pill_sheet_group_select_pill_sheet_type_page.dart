import 'package:flutter/material.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/template/pill_sheet_type_setting/pill_sheet_type_select_body_template.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

class PillSheetGroupSelectPillSheetTypePage extends StatelessWidget {
  final PillSheetType? pillSheetType;
  final Function(PillSheetType) onSelect;

  const PillSheetGroupSelectPillSheetTypePage({
    super.key,
    required this.pillSheetType,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      // 初期設定の画面で、シートの上に見える背景の見出しを全行読めるようにするため。
      // 0.8 では全言語で 2 行目以降が隠れ、0.75 でも iPhone SE の fr・pt (3 行) の 3 行目が隠れた
      // (issue #2020。test/features/initial_setting/pill_sheet_group/page_test.dart で確かめている)
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          width: MediaQuery.of(context).size.width,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20.0),
              topRight: Radius.circular(20.0),
            ),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: ListView(
              shrinkWrap: true,
              controller: scrollController,
              children: [
                const SizedBox(height: 25),
                // identifier: 翻訳の画面比較の撮影フロー (.maestro/flows/translation_screenshot/capture.yaml) が
                // 言語に依存せずシートの表示を待つため
                Semantics(
                  identifier: 'pill_sheet_type_select_sheet_title',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(width: 16),
                      Text(
                        L.selectPillType,
                        style: const TextStyle(
                          color: TextColor.main,
                          fontSize: 20,
                          fontFamily: FontFamily.japanese,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                PillSheetTypeSelectBodyTemplate(
                  onSelect: (e) {
                    analytics.logEvent(
                      name: 'initial_setting_selected_pill_sheet_type',
                      parameters: {'pill_sheet_type': e.fullName},
                    );
                    Navigator.of(context).pop();
                    onSelect(e);
                  },
                  selectedFirstPillSheetType: pillSheetType,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

void showSettingPillSheetGroupSelectPillSheetTypePage({
  required BuildContext context,
  required final PillSheetType? pillSheetType,
  required final Function(PillSheetType) onSelect,
}) {
  analytics.logScreenView(screenName: 'PillSheetGroupSelectPillSheetTypePage');
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PillSheetGroupSelectPillSheetTypePage(
      pillSheetType: pillSheetType,
      onSelect: onSelect,
    ),
  );
}
