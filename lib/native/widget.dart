import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:home_widget/home_widget.dart';
import 'package:pilll/native/channel.dart';

// NOTE: [SyncData:Widget]
Future<void> syncActivePillSheetValue({
  required PillSheetGroup? pillSheetGroup,
}) async {
  // 破棄は文書を消さず deletedAt を入れるだけで、次のシートを作るまで破棄したグループが渡ってくる
  if (pillSheetGroup?.deletedAt != null) {
    return syncActivePillSheetValue(pillSheetGroup: null);
  }

  try {
    final map = {
      // ネイティブ実装(ios/Widget/Entry.swift, android/PilllAppWidget.kt)は「この日時が今日と同日なら服用済みチェック」を表示する。
      // v2で部分服用(2回中1回)の時点でチェックが付かないよう、v2は服用完了したピルの日時を渡す
      'pillSheetLastTakenDate': switch (pillSheetGroup?.activePillSheet) {
        null => null,
        PillSheetV1 v1 => v1.lastTakenDate?.millisecondsSinceEpoch,
        PillSheetV2 v2 => v2.lastCompletedTakenDate?.millisecondsSinceEpoch,
      },
      'pillSheetTodayPillNumber': pillSheetGroup?.activePillSheet?.todayPillNumber,
      'pillSheetGroupTodayPillNumber': pillSheetGroup?.sequentialTodayPillNumber,
      'pillSheetEndDisplayPillNumber': pillSheetGroup?.displayNumberSetting?.endPillNumber,
      'pillSheetValueLastUpdateDateTime': DateTime.now().millisecondsSinceEpoch,
      // NOTE: 昔はSetting.pillSheetAppearanceModeがWidgetに同期されていたが、PillSheetGroupに移行したため、PillSheetGroupのものを使用する。気が向いたらkeyもリネームする
      'settingPillSheetAppearanceMode': pillSheetGroup?.pillSheetAppearanceMode.name,
      // NOTE: settingPillSheetAppearanceMode から移行中。強制アップデートが浸透してから削除する。 since: 2025-05-25
      'pillSheetGroupPillSheetAppearanceMode': pillSheetGroup?.pillSheetAppearanceMode.name,
      // ウィジェットの文言。日付が変わるとウィジェットはアプリを開かずに番号を進めるため、番号を入れた後の文ではなく、
      // ネイティブ側が {number} を進めた後の番号に置き換える書式を渡す。
      // 記録画面の formattedPillNumber ではなく withNumber を使うのは、幅の狭いウィジェットに収まる短い訳が多いため (例: ru は「№ 5」と「5-я таблетка」)
      'widgetPillNumberFormat': L.withNumber('{number}'),
      'widgetDayNumberFormat': L.withDay('{number}'),
      'widgetAlreadyTakenLabel': L.alreadyTaken,
      'widgetPillSheetNotFoundLabel': L.homeWidgetPillSheetNotFound,
      'widgetPremiumOnlyLabel': L.homeWidgetPremiumOnly,
    };
    for (final element in map.entries) {
      // null はキーの削除になる (iOS は home_widget 0.10.0 以降が NSNull を削除として扱う https://github.com/ABausG/home_widget/pull/450 。Android は plugin が null を削除として扱う)
      await HomeWidget.saveWidgetData(element.key, element.value);
    }
    await updateWidget();
  } catch (error) {
    debugPrint(error.toString());
  }
}

Future<void> syncUserStatus({required User? user}) async {
  try {
    await HomeWidget.saveWidgetData(
      'userIsPremiumOrTrial',
      user?.premiumOrTrial,
    );
    await updateWidget();
  } catch (error) {
    debugPrint(error.toString());
  }
}

Future<void> updateWidget() async {
  await HomeWidget.updateWidget(
    name: 'PilllAppWidget',
    androidName: 'PilllAppWidget',
    iOSName: 'com.mizuki.Ohashi.Pilll.widget',
    qualifiedAndroidName: 'com.mizuki.Ohashi.Pilll.PilllAppWidget',
  );

  // QuickRecordの際にWidgetがリロードされない。上述のHomeWidget.updateWidgetでも通常の服用記録からの更新はうまくいくため、
  // 何か難しい問題を孕んでいると予想。.swiftのコードをmethodChannelから呼び出せばリロードされるのでとりあえずそっちも呼ぶ
  if (Platform.isIOS) {
    await methodChannel.invokeMethod('reloadWidget');
  }
}
