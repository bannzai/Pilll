import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

/// 2020-09-01 に始まる 28 錠のピルシート 1 枚で、[lastTakenDate] まで服用し、[restDurations] の服用お休みを持つピルシートグループ
PillSheetGroup buildSinglePillSheetGroup({
  required DateTime lastTakenDate,
  required List<RestDuration> restDurations,
}) {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: lastTakenDate,
        createdAt: DateTime.parse('2020-09-01'),
        restDurations: restDurations,
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
}
