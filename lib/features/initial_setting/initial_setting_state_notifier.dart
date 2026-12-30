import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/provider/batch.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/features/initial_setting/initial_setting_state.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';

import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/yaz_flex_initial_setting_attribute.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:riverpod/riverpod.dart';

/// 初期設定の入力の状態。利用者の ID が変わった時は、入力を捨てて新しい利用者の接続で作り直す
final initialSettingStateNotifierProvider = StateNotifierProvider.autoDispose<InitialSettingStateNotifier, InitialSettingState>(
  (ref) {
    // FirebaseAuth の userChanges は同じ利用者のトークンの更新でも通知を出し、そのたびに databaseProvider が作り直される
    // (出典: firebase_auth 6.7.1 の FirebaseAuth.userChanges の文書コメント「signed-in, signed-out, different user & token refresh」)。
    // 接続を持つ Provider を watch すると通知のたびに入力が消えるため、ID だけを watch して接続は read で受け取る
    ref.watch(databaseProvider.select((database) => database.userIDOrNull));
    return InitialSettingStateNotifier(
      ref.read(endInitialSettingProvider),
      ref.read(batchFactoryProvider),
      ref.read(batchSetSettingProvider),
      ref.read(batchSetPillSheetModifiedHistoryProvider),
      ref.read(batchSetPillSheetGroupProvider),
      ref.watch(remoteConfigParameterProvider),
      ref.watch(registerReminderLocalNotificationRunnerProvider),
      ref.watch(fetchLatestPillSheetGroupProvider),
      ref.watch(setYazFlexInitialSettingAttributeProvider),
      now(),
    );
  },
);

/// FirebaseAuth が今ログインしている利用者の ID を返す関数を提供する。テストでは Firebase を呼ばない関数に差し替える
final firebaseCurrentUserIDProvider = Provider<String? Function()>(
  (ref) => () => FirebaseAuth.instance.currentUser?.uid,
);

/// ログインした利用者の通知が databaseProvider にまだ届いていないかを返す関数を提供する。
/// 届くと入力の状態が作り直されて HUD が消える。同じ利用者での再ログインや、通知が先に届いた時は作り直されないため、HUD を出すと消えなくなる。
/// ログインが終わった時点の currentUser は新しい利用者を指す (出典: firebase_auth_platform_interface 9.1.0 の MethodChannelFirebaseAuth.signInWithProvider は、戻る前に currentUser を書き換える)
final isWaitingForSignedInUserProvider = Provider<bool Function()>(
  (ref) => () => ref.read(firebaseCurrentUserIDProvider)() != ref.read(databaseProvider).userIDOrNull,
);

class InitialSettingStateNotifier extends StateNotifier<InitialSettingState> {
  final EndInitialSetting endInitialSetting;
  final BatchFactory batchFactory;
  final BatchSetSetting batchSetSetting;
  final BatchSetPillSheetModifiedHistory batchSetPillSheetModifiedHistory;
  final BatchSetPillSheetGroup batchSetPillSheetGroup;
  final RemoteConfigParameter remoteConfigParameter;
  final RegisterReminderLocalNotificationRunner registerReminderLocalNotificationRunner;

  /// 今日飲む番号を選ばずに登録した時に、保存済みの最新のピルシートグループを取得する
  final Future<PillSheetGroup?> Function() fetchLatestPillSheetGroup;

  /// 登録時に、ヤーズフレックス向けの導線を通ったかを Firebase Analytics と RevenueCat に載せる
  final Future<void> Function({required bool isYazFlex}) setYazFlexInitialSettingAttribute;

  InitialSettingStateNotifier(
    this.endInitialSetting,
    this.batchFactory,
    this.batchSetSetting,
    this.batchSetPillSheetModifiedHistory,
    this.batchSetPillSheetGroup,
    this.remoteConfigParameter,
    this.registerReminderLocalNotificationRunner,
    this.fetchLatestPillSheetGroup,
    this.setYazFlexInitialSettingAttribute,
    DateTime _now,
  ) : super(
          InitialSettingState(
            reminderTimes: [
              ReminderTime(hour: _now.hour, minute: 0),
              ReminderTime(hour: _now.hour + 1, minute: 0),
            ],
          ),
        );

  void selectedFirstPillSheetType(PillSheetType pillSheetType) {
    state = state.copyWith(
      pillSheetTypes: [pillSheetType, pillSheetType, pillSheetType],
    );
  }

  void addPillSheetType(PillSheetType pillSheetType) {
    state = state.copyWith(
      pillSheetTypes: [...state.pillSheetTypes, pillSheetType],
    );
  }

  void changePillSheetType(int index, PillSheetType pillSheetType) {
    final copied = [...state.pillSheetTypes];
    copied[index] = pillSheetType;
    state = state.copyWith(pillSheetTypes: copied);
  }

  void removePillSheetType(index) {
    final copied = [...state.pillSheetTypes];
    copied.removeAt(index);
    state = state.copyWith(pillSheetTypes: copied);
  }

  void setReminderTime({
    required int index,
    required int hour,
    required int minute,
  }) {
    final copied = [...state.reminderTimes];
    if (index >= copied.length) {
      copied.add(ReminderTime(hour: hour, minute: minute));
    } else {
      copied[index] = ReminderTime(hour: hour, minute: minute);
    }
    state = state.copyWith(reminderTimes: copied);
  }

  /// 「ヤーズフレックスの方ですか？」に「はい」と答えた時の状態にする
  /// ピルシートは28錠タイプ固定で 5 枚。ヤーズフレックスの連続服用は最長 120 日 (28錠 × 4 枚 + 8 錠) なので、1 周期を 1 つのピルシートグループに収めるには 5 枚要る
  void selectYazFlex() {
    state = state.copyWith(
      isYazFlex: true,
      pillSheetTypes: List.filled(5, PillSheetType.pillsheet_28_0),
      todayPillNumber: null,
      yazFlexHasNotRestedYet: false,
      yazFlexLastTakenPillNumberBeforeRest: null,
      yazFlexIsResting: false,
      yazFlexRestDurationDays: 4,
      yazFlexBeginPillNumber: 1,
    );
  }

  /// 「ヤーズフレックスの方ですか？」に「いいえ」と答えた時の状態にする
  /// 一度「はい」を選んでから戻った場合は、ピルシートの種類の選択から始まる従来の導線と同じ状態に戻す
  /// 「いいえ」から戻って再度「いいえ」を選んだ場合は、選択済みのピルシートの種類と今日の番号を残す
  void selectNotYazFlex() {
    if (!state.isYazFlex) {
      return;
    }
    state = state.copyWith(
      isYazFlex: false,
      pillSheetTypes: [],
      todayPillNumber: null,
      yazFlexHasNotRestedYet: false,
      yazFlexLastTakenPillNumberBeforeRest: null,
      yazFlexIsResting: false,
      yazFlexRestDurationDays: 4,
      yazFlexBeginPillNumber: 1,
    );
  }

  /// ヤーズフレックス向けの導線で前回の休薬の入力をスキップする (true)・入力して進む (false)。スキップした時は選んだ休薬のピルと休薬中の入力を消す
  void setYazFlexHasNotRestedYet({required bool yazFlexHasNotRestedYet}) {
    state = state.copyWith(
      yazFlexHasNotRestedYet: yazFlexHasNotRestedYet,
      yazFlexLastTakenPillNumberBeforeRest: yazFlexHasNotRestedYet ? null : state.yazFlexLastTakenPillNumberBeforeRest,
      yazFlexIsResting: yazFlexHasNotRestedYet ? false : state.yazFlexIsResting,
    );
  }

  /// ヤーズフレックス向けの導線で「休薬中でまだ服用を再開していない」を切り替える
  /// 休薬中にすると、休薬のピルは今日飲む番号のピルの 1 つ前に決まるのでタップで選んだピルを消し、スキップも解除する
  void setYazFlexIsResting({required bool yazFlexIsResting}) {
    state = state.copyWith(
      yazFlexIsResting: yazFlexIsResting,
      yazFlexHasNotRestedYet: false,
      yazFlexLastTakenPillNumberBeforeRest: yazFlexIsResting ? null : state.yazFlexLastTakenPillNumberBeforeRest,
    );
  }

  /// ヤーズフレックス向けの導線で休薬に入る直前に飲んだピルをタップで選ぶ。今日飲む番号のピル以降は選べないので無視する
  /// 休薬中 (まだ再開していない) の時は休薬のピルが今日のピルの 1 つ前に決まるので無視する
  /// スキップした後に戻って選び直した時はスキップを解除し、プレビューに反映する
  void setYazFlexLastTakenPillNumberBeforeRest({required int pageIndex, required int pillNumberInPillSheet}) {
    if (state.yazFlexIsResting ||
        !state.yazFlexCanSelectAsLastTakenPillBeforeRest(pageIndex: pageIndex, pillNumberInPillSheet: pillNumberInPillSheet)) {
      return;
    }
    state = state.copyWith(
      yazFlexHasNotRestedYet: false,
      yazFlexLastTakenPillNumberBeforeRest: InitialSettingTodayPillNumber(pageIndex: pageIndex, pillNumberInPillSheet: pillNumberInPillSheet),
    );
  }

  /// ヤーズフレックス向けの導線で前回の休薬の日数を入力する
  void setYazFlexRestDurationDays({required int yazFlexRestDurationDays}) {
    state = state.copyWith(yazFlexRestDurationDays: yazFlexRestDurationDays);
  }

  /// ヤーズフレックス向けの導線で開始番号 (1枚目の1番は休薬明けから何日目か) を入力する
  void setYazFlexBeginPillNumber({required int yazFlexBeginPillNumber}) {
    state = state.copyWith(yazFlexBeginPillNumber: yazFlexBeginPillNumber);
  }

  /// 今日飲む番号を選ぶ。ヤーズフレックス向けの導線で選んだ休薬のピルが今日のピル以降になる時 (戻って今日の番号を変えた時) は、その選択を消す
  void setTodayPillNumber({
    required int pageIndex,
    required int pillNumberInPillSheet,
  }) {
    state = state.copyWith(
      todayPillNumber: InitialSettingTodayPillNumber(
        pageIndex: pageIndex,
        pillNumberInPillSheet: pillNumberInPillSheet,
      ),
    );
    final lastTakenPillNumberBeforeRest = state.yazFlexLastTakenPillNumberBeforeRest;
    if (lastTakenPillNumberBeforeRest != null &&
        !state.yazFlexCanSelectAsLastTakenPillBeforeRest(
          pageIndex: lastTakenPillNumberBeforeRest.pageIndex,
          pillNumberInPillSheet: lastTakenPillNumberBeforeRest.pillNumberInPillSheet,
        )) {
      state = state.copyWith(yazFlexLastTakenPillNumberBeforeRest: null);
    }
  }

  void unsetTodayPillNumber() {
    state = state.copyWith(todayPillNumber: null);
  }

  void setPillTakenCount(int pillTakenCount) {
    state = state.copyWith(pillTakenCount: pillTakenCount);
  }

  /// 初期設定の内容を保存し、トライアルを開始する。
  /// トライアルは 1 アカウント 1 回のため、[user] が既にトライアルを開始している時は開始しない。
  /// 服用の通知は、開始していない時はこれから始まるトライアルの内容で、開始済みの時は [user] の今の状態の内容で登録する。
  /// 今日飲む番号を選ばなかった時は、保存済みの最新のピルシートグループの通知を登録する。破棄済みのピルシートグループの通知は登録しない
  Future<void> register({required User user}) async {
    // 保存の待機中に前のページへ戻って答えを選び直せるため、保存する内容を作る前の値を属性に使う (待機の後に state を読むと、保存した内容と属性が食い違う)
    final registeringIsYazFlex = state.isYazFlex;
    final batch = batchFactory.batch();

    final builtPillSheetGroup = state.buildPillSheetGroup();
    PillSheetGroup? createdPillSheetGroup;
    if (builtPillSheetGroup != null) {
      createdPillSheetGroup = batchSetPillSheetGroup(batch, builtPillSheetGroup);

      final history = PillSheetModifiedHistoryServiceActionFactory.createCreatedPillSheetAction(
        beforePillSheetGroup: null,
        createdNewPillSheetGroup: createdPillSheetGroup,
      );
      batchSetPillSheetModifiedHistory(batch, history);
    }

    final setting = await state.buildSetting();
    batchSetSetting(batch, setting);

    await batch.commit();

    // 初期設定の完了のイベント (end_initial_setting) とトライアルの開始より前に載せ、以降のイベントと購入に属性が付くようにする
    await setYazFlexInitialSettingAttribute(isYazFlex: registeringIsYazFlex);

    final pillSheetGroup = createdPillSheetGroup ?? await fetchLatestPillSheetGroup();
    await registerReminderLocalNotificationRunner(
      pillSheetGroup: pillSheetGroup,
      activePillSheet: pillSheetGroup == null || pillSheetGroup.isDeactived ? null : pillSheetGroup.activePillSheet,
      premiumOrTrial: !user.trialIsAlreadyBegin || user.premiumOrTrial,
      setting: setting,
    );

    if (!user.trialIsAlreadyBegin) {
      await endInitialSetting(remoteConfigParameter);
    }
  }

  void showHUD() {
    state = state.copyWith(isLoading: true);
  }

  void hideHUD() {
    state = state.copyWith(isLoading: false);
  }
}

final registerReminderLocalNotificationRunnerProvider = Provider(
  (ref) => RegisterReminderLocalNotificationRunner(),
);

/// 予約済みの服用の通知を全て解除し、使用中のピルシートがあればその通知を登録する。MockができないのでWrapperを作る
class RegisterReminderLocalNotificationRunner {
  Future<void> call({
    required PillSheetGroup? pillSheetGroup,
    required PillSheet? activePillSheet,
    required bool premiumOrTrial,
    required Setting setting,
  }) async {
    // 通知 ID は時刻と番号から決まり上書きされないため、初期設定をやり直した時に前回登録した通知が残らないよう全て解除してから登録する
    await CancelReminderLocalNotification()();
    if (pillSheetGroup == null || activePillSheet == null) {
      return;
    }
    await RegisterReminderLocalNotification.run(
      pillSheetGroup: pillSheetGroup,
      activePillSheet: activePillSheet,
      premiumOrTrial: premiumOrTrial,
      setting: setting,
    );
  }
}
