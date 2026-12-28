import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/revert_take_pill.dart';
import 'package:pilll/provider/take_pill.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/yaz_flex_initial_setting_attribute.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/utils/firebase.dart';
import 'package:riverpod/riverpod.dart';

/// シナリオが書き込んでよい Firebase のプロジェクト (dev)
const _developmentProjectID = 'pilll-dev';

/// 読み戻しの取得元。既定の取得元はサーバーに届かない時に端末のキャッシュを返し、DB に書けたことの確認にならない
const _serverGetOptions = GetOptions(source: Source.server);

/// 画面を操作せずに、アプリの書き込みのコードを利用者の操作の順に呼び、dev の Firebase から読み戻して確かめるシナリオ。
/// 実行は `make db-scenario`。実際の DB に書くため、PR ごとの CI では動かさない
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('匿名ログインから服用記録の取り消しまでの書き込みが、dev の Firestore から読み戻せる', () async {
    await _step('接続先が dev であることの確認', () async {
      await Firebase.initializeApp();
      expect(Firebase.app().options.projectId, _developmentProjectID, reason: 'dev 以外のプロジェクトには書き込まない');
      // Simulator に残っているログイン状態を使うと、最後の削除でそのユーザーを消してしまう
      // authStateChanges の最初の値は、iOS SDK がキーチェーンの読み込みを待って返す currentUser になる
      // 出典: https://github.com/firebase/firebase-ios-sdk/blob/12.19.3/FirebaseAuth/Sources/Swift/Auth/Auth.swift の currentUser と protectedDataInitialization
      expect(await FirebaseAuth.instance.authStateChanges().first, isNull, reason: 'ログイン済みの Simulator では実行しない');
    });
    Environment.flavor = Flavor.DEVELOP;
    // 実行中に日付が変わっても、初期設定と服用の記録が同じ日を今日として扱うようにする
    todayRepository = _FixedTodayService(now());
    await initializeFirebase(isDebugMode: kDebugMode);

    final container = ProviderContainer(
      overrides: [
        // DB に書かない処理だけを差し替える。ローカル通知の登録と、起動時の設定が要る RevenueCat への送信
        registerReminderLocalNotificationRunnerProvider.overrideWithValue(_NoopRegisterReminderLocalNotificationRunner()),
        setYazFlexInitialSettingAttributeProvider.overrideWithValue(({required bool isYazFlex}) async {}),
      ],
    );
    addTearDown(container.dispose);

    final uid = await _step('匿名ログイン', () async {
      // ログインの途中や後の段階で失敗しても、このシナリオが作ったユーザーを残さない
      addTearDown(() => _step('作ったユーザーの削除', _deleteScenarioUser));
      final firebaseUser = await container.read(firebaseSignInOrCurrentUserProvider.future);
      // dev に残ったデータを後から特定できるようにする
      debugPrint('[DB_SCENARIO] uid: ${firebaseUser.uid}');
      expect(firebaseUser.isAnonymous, isTrue);
      // databaseProvider はログイン状態の変化で作り直される。最初の通知を待ってから使う
      expect((await container.read(firebaseUserStateProvider.future))?.uid, firebaseUser.uid);
      expect(container.read(databaseProvider).userID, firebaseUser.uid);
      return firebaseUser.uid;
    });

    final createdUser = await _step('ユーザーの作成', () async {
      await container.read(fetchOrCreateUserProvider)(uid);
      final user = (await container.read(databaseProvider).userReference().get(_serverGetOptions)).data()!;
      expect(user.id, uid);
      expect(user.userIDWhenCreateUser, uid);
      expect(user.setting, isNull);
      expect(user.isTrial, isFalse);
      return user;
    });

    final createdPillSheetGroup = await _step('初期設定とピルシートの作成', () async {
      final store = container.read(initialSettingStateNotifierProvider.notifier);
      store.selectedFirstPillSheetType(PillSheetType.pillsheet_28_7);
      store.setTodayPillNumber(pageIndex: 0, pillNumberInPillSheet: 3);
      store.setReminderTime(index: 0, hour: 21, minute: 30);
      await store.register(user: createdUser);

      final user = (await container.read(databaseProvider).userReference().get(_serverGetOptions)).data()!;
      expect(user.setting?.pillSheetTypes, List.filled(3, PillSheetType.pillsheet_28_7));
      expect(user.setting?.reminderTimes.first, const ReminderTime(hour: 21, minute: 30));
      expect(user.isTrial, isTrue);
      expect(user.beginTrialDate, isNotNull);

      final pillSheetGroup = await _fetchPillSheetGroup(container: container);
      expect(pillSheetGroup.pillSheets.length, 3);
      expect(pillSheetGroup.activePillSheet?.groupIndex, 0);
      // 今日飲む番号に 3 番を選んだので、昨日の 2 番までが服用済みになる
      expect(pillSheetGroup.pillSheets.map((pillSheet) => pillSheet.lastTakenOrZeroPillNumber), [2, 0, 0]);
      await _expectHistoryActionTypes(container: container, actionTypes: [PillSheetModifiedActionType.createdPillSheet]);
      return pillSheetGroup;
    });

    final takenPillSheetGroup = await _step('服用の記録', () async {
      final takenDate = now();
      await container.read(takePillProvider)(
        takenDate: takenDate,
        pillSheetGroup: createdPillSheetGroup,
        activePillSheet: createdPillSheetGroup.activePillSheet!,
        isQuickRecord: false,
      );

      final pillSheetGroup = await _fetchPillSheetGroup(container: container);
      expect(pillSheetGroup.id, createdPillSheetGroup.id);
      expect(pillSheetGroup.pillSheets.map((pillSheet) => pillSheet.lastTakenOrZeroPillNumber), [3, 0, 0]);
      // Firestore の Timestamp への変換で落ちる端数を除いて比べる
      expect(pillSheetGroup.pillSheets.first.lastTakenDate?.millisecondsSinceEpoch, takenDate.millisecondsSinceEpoch);
      await _expectHistoryActionTypes(
        container: container,
        actionTypes: [PillSheetModifiedActionType.createdPillSheet, PillSheetModifiedActionType.takenPill],
      );
      return pillSheetGroup;
    });

    await _step('服用の記録の取り消し', () async {
      await container.read(revertTakePillProvider)(
        pillSheetGroup: takenPillSheetGroup,
        pageIndex: takenPillSheetGroup.activePillSheet!.groupIndex,
        targetRevertPillNumberIntoPillSheet: takenPillSheetGroup.activePillSheet!.lastTakenOrZeroPillNumber,
      );

      final pillSheetGroup = await _fetchPillSheetGroup(container: container);
      expect(pillSheetGroup.id, createdPillSheetGroup.id);
      expect(pillSheetGroup.pillSheets.map((pillSheet) => pillSheet.lastTakenOrZeroPillNumber), [2, 0, 0]);
      await _expectHistoryActionTypes(
        container: container,
        actionTypes: [
          PillSheetModifiedActionType.createdPillSheet,
          PillSheetModifiedActionType.takenPill,
          PillSheetModifiedActionType.revertTakenPill,
        ],
      );
    });
    // 実測は約 5 秒 (Devin の Simulator)。遅い回線の余裕を取りつつ、サーバーに届かない書き込みを待ち続けないための上限
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// シナリオの 1 段階を実行し、成否と所要時間をログに出す
Future<T> _step<T>(String name, Future<T> Function() body) async {
  final stopwatch = Stopwatch()..start();
  try {
    final result = await body();
    debugPrint('[DB_SCENARIO] OK $name (${stopwatch.elapsedMilliseconds}ms)');
    return result;
  } catch (_) {
    debugPrint('[DB_SCENARIO] NG $name (${stopwatch.elapsedMilliseconds}ms)');
    rethrow;
  }
}

/// 接続中のユーザーのピルシートグループを Firestore から読む。シナリオが作るのは 1 件だけで、1 件でなければ例外になる
Future<PillSheetGroup> _fetchPillSheetGroup({required ProviderContainer container}) async {
  return (await container.read(databaseProvider).pillSheetGroupsReference().get(_serverGetOptions)).docs.single.data();
}

/// 服用履歴に残った操作の種類を、順序を問わずに確かめる
Future<void> _expectHistoryActionTypes({
  required ProviderContainer container,
  required List<PillSheetModifiedActionType> actionTypes,
}) async {
  expect(
    (await container.read(databaseProvider).pillSheetModifiedHistoriesReference().get(_serverGetOptions))
        .docs
        .map((doc) => doc.data().enumActionType),
    unorderedEquals(actionTypes),
  );
}

/// このシナリオが作った匿名ユーザーを、アプリの退会と同じく Firebase Auth から消す。ログインの前に失敗していれば何もしない。
/// users/{uid} は dev の Firebase Extension (delete-user-data) が Auth の削除を受けて消す。
/// 下位の pill_sheet_groups と pill_sheet_modified_histories は、セキュリティルールがクライアントからの削除を許可していないため dev に残る
Future<void> _deleteScenarioUser() async {
  await FirebaseAuth.instance.currentUser?.delete();
  expect(FirebaseAuth.instance.currentUser, isNull);
}

/// 常に同じ時刻を返す [TodayService]
class _FixedTodayService extends TodayService {
  _FixedTodayService(this.fixedNow);

  /// [now] が返す時刻
  final DateTime fixedNow;

  @override
  DateTime now() => fixedNow;
}

/// 端末へのローカル通知の登録を行わない [RegisterReminderLocalNotificationRunner]
class _NoopRegisterReminderLocalNotificationRunner implements RegisterReminderLocalNotificationRunner {
  @override
  Future<void> call({
    required PillSheetGroup createdPillSheetGroup,
    required PillSheet activePillSheet,
    required bool premiumOrTrial,
    required Setting setting,
  }) async {}
}
